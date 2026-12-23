import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:giphy_get/giphy_get.dart';
import '../../models/message_model.dart';
import '../../models/session_model.dart';
import '../../services/cloudinary_service.dart';
import '../../services/database_service.dart';
import '../../services/logs_service.dart';
import '../../services/fcm_sender_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../utils/local_file_reader.dart';
import '../../utils/sound_utils.dart';
import 'chat_asset_picker_sheets.dart';
import 'chat_bubble.dart';
import '../../services/notification_service.dart';
import '../../widgets/post_conversation_rating_sheet.dart';

bool _isAudioAsset(String path) => SoundUtils.isAudioPath(path);

class _D {
  _D._();
  static Color get bg => AppColors.background;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textTertiary => AppColors.textHint;
  static Color get purple => AppColors.primary;
  static Color get green => AppColors.success;
  static Color get error => AppColors.error;
}

class DatingChatScreen extends StatefulWidget {
  final String sessionId;
  const DatingChatScreen({super.key, required this.sessionId});
  @override
  State<DatingChatScreen> createState() => _DatingChatScreenState();
}

class _DatingChatScreenState extends State<DatingChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _fbDb = FirebaseDatabase.instance;

  late DatabaseReference _messagesRef;
  late DatabaseReference _sessionRef;

  String? _myUserId;
  String? _peerUserId;
  String _myAnonymousName = 'Anonymous';
  String _partnerName = 'Anonymous';
  bool _peerIsOnline = false;
  bool _isConnected = true;
  bool _sessionEnded = false;
  bool _isLoading = true;
  bool _isBlocked = false;
  final List<MessageModel> _messages = [];
  final Set<String> _loadedMessageIds = {};
  MessageModel? _replyToMessage;

  List<Map<String, String>> get _availableSounds => SoundUtils.allSounds;

  StreamSubscription? _newMessageSub;
  StreamSubscription? _removedMessageSub;
  StreamSubscription? _peerStatusSub;
  StreamSubscription? _sessionSub;
  StreamSubscription? _connectivitySub;

  @override
  void initState() {
    super.initState();
    LogsService().startTracking('dating_chat');
    _myUserId = FirebaseAuth.instance.currentUser?.uid;
    _messagesRef = _fbDb.ref('Sessions').child(widget.sessionId).child('messages');
    _sessionRef = _fbDb.ref('Sessions').child(widget.sessionId);
    NotificationService.activeChatSessionId = widget.sessionId;
    _startConnectivityMonitor();
    _initChat();
  }

  void _startConnectivityMonitor() {
    _connectivitySub?.cancel();
    _connectivitySub = _fbDb.ref('.info/connected').onValue.listen((event) {
      final connected = event.snapshot.value == true;
      final wasConnected = _isConnected;
      if (mounted) {
        setState(() => _isConnected = connected);
      } else {
        _isConnected = connected;
      }
      if (connected && !wasConnected) {
        _fetchSessionDetails();
      }
    }, onError: (_) {});
  }

  Future<void> _initChat() async {
    await _fetchSessionDetails();
    _listenToSessionUpdates();
    await _loadInitialMessages();
    if (mounted) setState(() => _isLoading = false);
  }

  void _listenToSessionUpdates() {
    _sessionSub?.cancel();
    _sessionSub = _sessionRef.onValue.listen((event) {
      if (!mounted) return;
      if (!event.snapshot.exists || event.snapshot.value == null) {
        setState(() => _sessionEnded = true);
        return;
      }
      try {
        final session = SessionModel.fromJson(
          Map<dynamic, dynamic>.from(event.snapshot.value as Map),
        );
        setState(() {
          _sessionEnded = !session.isActive;
          if (_myUserId != null) {
            _peerUserId ??= session.getPeerId(_myUserId!);
            _partnerName = session.getPeerName(_myUserId!) ?? _partnerName;
          }
        });
      } catch (_) {}
    }, onError: (_) {});
  }

  Future<void> _fetchSessionDetails() async {
    try {
      final snapshot = await _sessionRef.get();
      if (!snapshot.exists || snapshot.value == null) return;

      final session = SessionModel.fromJson(Map<dynamic, dynamic>.from(snapshot.value as Map));
      
      if (mounted) {
        setState(() {
          _peerUserId = session.getPeerId(_myUserId!);
          _partnerName = session.getPeerName(_myUserId!) ?? 'Anonymous';
          _myAnonymousName = session.getMyName(_myUserId!) ?? 'Anonymous';
        });
      }

      if (_peerUserId != null) {
        _peerStatusSub = _fbDb.ref('Users').child(_peerUserId!).child('isActive').onValue.listen((event) {
          if (!mounted) return;
          setState(() => _peerIsOnline = event.snapshot.value == true);
        }, onError: (_) {});

        // Check block status
        final db = DatabaseService();
        final blockedByMe = await db.isUserBlocked(_myUserId!, _peerUserId!);
        final blockedThem = await db.isUserBlocked(_peerUserId!, _myUserId!);
        if (mounted) setState(() => _isBlocked = blockedByMe || blockedThem);
      }
    } catch (e) {
    }
  }

  Future<void> _loadInitialMessages() async {
    try {
      final snapshot = await _messagesRef.orderByChild('time').limitToLast(50).get();
      if (snapshot.exists && snapshot.value != null) {
        final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
        final loaded = <MessageModel>[];
        for (final entry in map.entries) {
          try {
            final msg = MessageModel.fromJson(Map<dynamic, dynamic>.from(entry.value as Map));
            msg.messageId = entry.key.toString();
            _loadedMessageIds.add(msg.messageId!);
            loaded.add(msg);
          } catch (_) {}
        }
        loaded.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
        if (mounted) setState(() => _messages.addAll(loaded));
        _scrollToBottom();
      }
    } catch (_) {}
    _listenForNewMessages();
  }

  void _listenForNewMessages() {
    _newMessageSub = _messagesRef.orderByChild('time').onChildAdded.listen((event) {
      final key = event.snapshot.key;
      if (key == null || _loadedMessageIds.contains(key)) return;
      final data = event.snapshot.value;
      if (data == null) return;

      final message = MessageModel.fromJson(Map<dynamic, dynamic>.from(data as Map));
      message.messageId = key;

      if (mounted) {
        setState(() {
          _loadedMessageIds.add(key);
          _messages.add(message);
          _messages.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
        });
        _scrollToBottom();
      }
    }, onError: (_) {});

    _removedMessageSub = _messagesRef.onChildRemoved.listen((event) {
      final key = event.snapshot.key;
      if (key == null || !mounted) return;
      setState(() {
        _loadedMessageIds.remove(key);
        _messages.removeWhere((m) => m.messageId == key);
      });
    }, onError: (_) {});
  }

  void _showReportUserDialog() {
    final reasons = [
      'Spam',
      'Harassment or Bullying',
      'Fake Profile',
      'Impersonation',
      'Hate Speech',
      'Explicit/Sexual Content',
      'Self-Harm/Suicide',
      'Other',
    ];
    String? selectedReason;
    final otherCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Report User', style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: _D.textPrimary)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Why are you reporting $_partnerName?', style: GoogleFonts.dmSans(fontSize: 13, color: _D.textSecondary)),
                const SizedBox(height: 12),
                ...reasons.map((r) => RadioListTile<String>(
                  title: Text(r, style: GoogleFonts.dmSans(fontSize: 14, color: _D.textPrimary)),
                  value: r,
                  groupValue: selectedReason,
                  onChanged: (v) => setDialogState(() => selectedReason = v),
                  activeColor: _D.error,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                )),
                if (selectedReason == 'Other') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: otherCtrl,
                    maxLines: 3,
                    maxLength: 300,
                    style: GoogleFonts.dmSans(fontSize: 14, color: _D.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Describe the issue...',
                      hintStyle: GoogleFonts.dmSans(color: _D.textTertiary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: GoogleFonts.dmSans(color: _D.textSecondary)),
            ),
            TextButton(
              onPressed: () async {
                if (selectedReason == null) return;
                final reason = selectedReason == 'Other'
                    ? otherCtrl.text.trim()
                    : selectedReason!;
                if (reason.isEmpty) return;
                Navigator.pop(ctx);
                final db = DatabaseService();
                await db.submitUserReport(
                  reportedBy: _myUserId ?? '',
                  reportedUserId: _peerUserId ?? '',
                  reason: reason,
                  sessionId: widget.sessionId,
                  chatSessionId: widget.sessionId,
                  reportedUserName: _partnerName,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('User reported. Thank you.', style: GoogleFonts.dmSans(color: Colors.white)),
                      backgroundColor: AppColors.primary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    ),
                  );
                }
              },
              child: Text('Submit', style: GoogleFonts.dmSans(color: _D.error, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _showSoundPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _D.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SoundPickerSheet(
        sounds: _availableSounds,
        textPrimary: _D.textPrimary,
        rowColor: _D.textTertiary.withValues(alpha: 0.1),
        iconColor: _D.green,
        onSend: (sound) => _sendMessage(explicitContent: sound),
      ),
    );
  }

  Future<void> _showGiphyPicker() async {
    final gif = await GiphyGet.getGif(
      context: context,
      apiKey: 'XO1aEIyPVsQ3isZE9uyvlpB7pbNALcAC',
      lang: GiphyLanguage.english,
      randomID: _myUserId ?? 'amygz_user',
      tabColor: _D.purple,
    );
    final gifUrl = gif?.images?.original?.url ??
        gif?.images?.downsized?.url ??
        gif?.images?.fixedHeight?.url;
    if (gifUrl != null) {
      _sendMessage(explicitContent: gifUrl);
    }
  }

  /// Handles rich content inserted via soft keyboards (e.g., Gboard GIFs & stickers)
  Future<void> _handleKeyboardContentInserted(KeyboardInsertedContent content) async {
    // 1. Direct HTTPS Web URLs (e.g., Tenor / Giphy web links passed by IME)
    if (content.uri.startsWith('https://')) {
      await _sendMessage(explicitContent: content.uri);
      return;
    }

    // 2. Direct byte payload provided by Flutter Engine Android InputContentInfo
    Uint8List? bytes = content.data;

    // 3. Fallback for file:// URIs
    if (bytes == null && content.uri.startsWith('file://')) {
      bytes = await readLocalFileBytes(content.uri);
    }

    if (bytes != null && bytes.isNotEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Text(
                  'Sending GIF from keyboard...',
                  style: GoogleFonts.dmSans(color: Colors.white),
                ),
              ],
            ),
            backgroundColor: NB.surfaceContainer,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      String ext = 'gif';
      final mime = content.mimeType.toLowerCase();
      if (mime.contains('png')) {
        ext = 'png';
      } else if (mime.contains('jpeg') || mime.contains('jpg')) {
        ext = 'jpg';
      } else if (mime.contains('webp')) {
        ext = 'webp';
      }

      final filename = 'gboard_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final uploadedUrl = await CloudinaryService().uploadImageBytes(bytes, filename);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }

      if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
        await _sendMessage(explicitContent: uploadedUrl);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to send GIF. Please try again.', style: GoogleFonts.dmSans(color: Colors.white)),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _sendMessage({String? explicitContent}) async {
    final text = (explicitContent ?? _messageController.text.trim());
    if (text.isEmpty) return;
    if (text.length > 2000) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Message is too long (max 2000 characters).'),
          behavior: SnackBarBehavior.floating,
        ));
      }
      return;
    }
    if (_isBlocked) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('You cannot send messages to a blocked user', style: GoogleFonts.dmSans(color: _D.textPrimary)),
          backgroundColor: _D.bg,
          behavior: SnackBarBehavior.floating,
        ));
      }
      return;
    }
    
    final msgKey = _messagesRef.push().key;
    if (msgKey == null) return;
    
    final replied = _replyToMessage;
    final msg = MessageModel(
      messageId: msgKey,
      messageString: text,
      senderId: _myAnonymousName,
      receiverId: _partnerName,
      sessionId: widget.sessionId,
      time: DateTime.now().millisecondsSinceEpoch,
      replyToSender: replied?.senderId,
      replyToContent: replied?.messageString,
    );
    
    // Optimistic UI: display immediately
    setState(() {
      _messages.add(msg);
      _loadedMessageIds.add(msgKey);
      _replyToMessage = null;
    });
    _messageController.clear();
    _scrollToBottom();
    
    // Asynchronous network sync
    _messagesRef.child(msgKey).set(msg.toJson()).catchError((e) {
      debugPrint('Failed to send message: $e');
    });
    
    if (_peerUserId != null && _myUserId != null && !_isBlocked) {
      final isGif = text.startsWith('http') && (text.contains('giphy.com') || text.endsWith('.gif'));
      FcmSenderService().sendMessageNotification(
        senderId: _myUserId!,
        senderName: _myAnonymousName,
        receiverId: _peerUserId!,
        sessionId: widget.sessionId,
        messageBody: isGif ? 'Sent a GIF' : text,
      );
    }
  }

  @override
  void dispose() {
    LogsService().stopTracking('dating_chat');
    NotificationService.activeChatSessionId = null;
    _connectivitySub?.cancel();
    _sessionSub?.cancel();
    _newMessageSub?.cancel();
    _removedMessageSub?.cancel();
    _peerStatusSub?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            if (!_isConnected)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: Colors.amber,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 14, color: Colors.black),
                    const SizedBox(width: 6),
                    Text(
                      'CONNECTION LOST · RECONNECTING...',
                      style: NB.mono(
                        size: 10,
                        color: Colors.black,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              )
            else if (_sessionEnded)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: NB.surfaceHigh,
                child: Text(
                  'THIS SESSION HAS ENDED',
                  textAlign: TextAlign.center,
                  style: NB.mono(
                    size: 10,
                    color: NB.textSecondary,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            _buildHeader(),
            if (_isBlocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  border: const Border(bottom: BorderSide(color: NB.borderBlack, width: 1.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.block_rounded, size: 16, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You cannot message this user',
                        style: NB.label(size: 13, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: NB.electricPurple))
                  : _messages.isEmpty
                      ? Center(child: Text('Say hello! 👋', style: NB.heading(size: 18, color: NB.textSecondary)))
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final msg = _messages[index];
                            final isMine = msg.senderId == _myAnonymousName;
                            return ChatBubble(
                              message: msg,
                              isMine: isMine,
                              username: isMine ? null : _partnerName,
                              colorIndex: isMine ? 0 : 1,
                              onLongPress: () => _showMessageActions(msg, isMine),
                            );
                          },
                        ),
            ),
            if (!_isBlocked) ...[
              if (_replyToMessage != null) _buildReplyBar(),
              _buildInputArea(),
            ],
          ],
        ),
      ),
    );
  }

  void _showMessageActions(MessageModel msg, bool isMine) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(16),
        decoration: NB.cardDecoration(
          bg: NB.card,
          borderColor: NB.borderBlack,
          borderWidth: 2,
          boxShadow: NB.shadowLg,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: NB.cardDecoration(
                    bg: NB.electricPurple.withValues(alpha: 0.18),
                    borderColor: NB.electricPurple,
                    radius: NB.radiusSm,
                  ),
                  child: const Icon(Icons.reply_rounded, color: NB.electricPurple, size: 18),
                ),
                title: Text('Reply to Message', style: NB.heading(size: 15, color: NB.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _replyToMessage = msg);
                },
              ),
              if (isMine && msg.messageId != null)
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: NB.cardDecoration(
                      bg: NB.hotPink.withValues(alpha: 0.16),
                      borderColor: NB.hotPink,
                      radius: NB.radiusSm,
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: NB.hotPink, size: 18),
                  ),
                  title: Text('Delete Message', style: NB.heading(size: 15, color: NB.hotPink)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _deleteMessage(msg);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteMessage(MessageModel msg) async {
    final msgId = msg.messageId;
    if (msgId == null || msgId.isEmpty) return;
    setState(() {
      _messages.removeWhere((m) => m.messageId == msgId);
      _loadedMessageIds.remove(msgId);
    });
    try {
      await _messagesRef.child(msgId).remove();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete message: $e')),
        );
      }
    }
  }

  void _confirmDeleteChat() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: NB.cardDecoration(
            bg: NB.card,
            borderColor: NB.hotPink,
            borderWidth: 2,
            boxShadow: NB.shadowLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: NB.cardDecoration(
                      bg: NB.hotPink.withValues(alpha: 0.16),
                      borderColor: NB.hotPink,
                      radius: NB.radiusSm,
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: NB.hotPink, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Delete Chat?', style: NB.heading(size: 18, color: NB.textPrimary)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'This will remove your conversation with $_partnerName from your chat history.',
                style: NB.caption(size: 13, color: NB.textSecondary),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('Cancel', style: NB.label(color: NB.textSecondary)),
                  ),
                  const SizedBox(width: 8),
                  NBButton(
                    label: 'Delete',
                    bg: NB.hotPink,
                    textColor: Colors.white,
                    height: 38,
                    width: 96,
                    shadow: NB.shadowSm,
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _deleteChat();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteChat() async {
    final uid = _myUserId;
    if (uid == null) return;
    try {
      await _fbDb
          .ref('Sessions/${widget.sessionId}/deletedFor/$uid')
          .set(true);
      if (mounted) _handleLeaveChat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete chat: $e')),
        );
      }
    }
  }

  void _handleLeaveChat() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _showRatingSheet() {
    if (_peerUserId != null &&
        _peerUserId != _myUserId &&
        _peerUserId!.isNotEmpty) {
      PostConversationRatingSheet.show(
        context,
        sessionId: widget.sessionId,
        peerUserId: _peerUserId!,
        peerAnonymousName: _partnerName,
      );
    }
  }

  Widget _buildHeader() {
    final cleanPartner = _partnerName.trim().replaceFirst(RegExp(r'^@+'), '');
    final initial = cleanPartner.isNotEmpty ? cleanPartner[0].toUpperCase() : 'A';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              NBPressable(
                onTap: _handleLeaveChat,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: NB.cardDecoration(
                    bg: NB.card,
                    radius: NB.radiusSm,
                    boxShadow: NB.shadowSm,
                  ),
                  child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  shape: BoxShape.circle,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(initial, style: NB.heading(size: 16, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_partnerName, style: NB.heading(size: 17, color: NB.textPrimary)),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _peerIsOnline ? NB.mintGreen : NB.textHint,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _peerIsOnline ? 'online' : 'offline',
                          style: NB.caption(
                            size: 11,
                            color: _peerIsOnline ? NB.mintGreen : NB.textSecondary,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: NB.cardDecoration(
                    bg: NB.card,
                    radius: NB.radiusSm,
                    boxShadow: NB.shadowSm,
                  ),
                  child: Icon(Icons.more_horiz_rounded, size: 18, color: NB.textPrimary),
                ),
                padding: EdgeInsets.zero,
                onSelected: (value) {
                  if (value == 'report') _showReportUserDialog();
                  if (value == 'rate') _showRatingSheet();
                  if (value == 'delete_chat') _confirmDeleteChat();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rate',
                    child: Row(children: [
                      const Icon(Icons.star_outline_rounded, size: 18, color: NB.acidLime),
                      const SizedBox(width: 8),
                      Text('Rate Experience', style: NB.label(color: NB.textPrimary)),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'report',
                    child: Row(children: [
                      Icon(Icons.flag_outlined, size: 18, color: AppColors.error),
                      const SizedBox(width: 8),
                      Text('Report User', style: NB.label(color: AppColors.error)),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'delete_chat',
                    child: Row(children: [
                      const Icon(Icons.delete_outline_rounded, size: 18, color: NB.hotPink),
                      const SizedBox(width: 8),
                      Text('Delete Chat', style: NB.label(color: NB.hotPink)),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(height: 1.5, color: NB.borderBlack),
      ],
    );
  }

  Widget _buildReplyBar() {
    final replied = _replyToMessage!;
    final replyContent = replied.messageString ?? '';
    final isAsset = replyContent.startsWith('assets/');
    final isRemoteImage = replyContent.startsWith('http');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: _D.purple,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  replied.senderId ?? 'Reply',
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _D.purple,
                  ),
                ),
                const SizedBox(height: 2),
                if (isAsset && !_isAudioAsset(replyContent))
                  Row(
                    children: [
                      SizedBox(
                        width: 24, height: 24,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(replyContent, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('Image', style: GoogleFonts.dmSans(fontSize: 12, color: _D.textTertiary)),
                    ],
                  )
                else if (isAsset && _isAudioAsset(replyContent))
                  Text('🎵 Audio', style: GoogleFonts.dmSans(fontSize: 12, color: _D.textTertiary))
                else if (!isRemoteImage)
                  Text(replyContent, style: GoogleFonts.dmSans(fontSize: 12, color: _D.textTertiary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: _D.textTertiary),
            onPressed: () => setState(() => _replyToMessage = null),
            constraints: const BoxConstraints(minWidth: 32),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 14),
      decoration: BoxDecoration(
        color: NB.card,
        border: const Border(top: BorderSide(color: NB.borderBlack, width: 2.5)),
      ),
      child: Row(
        children: [
          IconButton(icon: Icon(Icons.music_note_outlined, color: NB.textPrimary, size: 20), onPressed: _showSoundPicker, constraints: const BoxConstraints(minWidth: 34)),
          IconButton(icon: Icon(Icons.gif_box_outlined, color: NB.textPrimary, size: 20), onPressed: _showGiphyPicker, constraints: const BoxConstraints(minWidth: 34)),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: NB.bg,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
              ),
              child: TextField(
                controller: _messageController,
                style: NB.body(size: 14, color: NB.textPrimary),
                contentInsertionConfiguration: ContentInsertionConfiguration(
                  allowedMimeTypes: const <String>[
                    'image/gif',
                    'image/png',
                    'image/jpeg',
                    'image/webp',
                  ],
                  onContentInserted: _handleKeyboardContentInserted,
                ),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: NB.body(size: 14, color: NB.textHint),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          NBPressable(
            onTap: () => _sendMessage(),
            child: Container(
              width: 46,
              height: 46,
              decoration: NB.cardDecoration(
                bg: NB.electricPurple,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
