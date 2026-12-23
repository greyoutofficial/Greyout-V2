import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:giphy_get/giphy_get.dart';
import '../../models/message_model.dart';
import '../../services/cloudinary_service.dart';
import '../../services/database_service.dart';
import '../../services/fcm_sender_service.dart';
import '../../services/logs_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../utils/local_file_reader.dart';
import '../../utils/sound_utils.dart';
import 'chat_asset_picker_sheets.dart';
import 'chat_bubble.dart';

bool _isAudioAsset(String path) => SoundUtils.isAudioPath(path);

class _G {
  _G._();
  static Color get bg => AppColors.background;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textTertiary => AppColors.textHint;
  static Color get activeGreen => const Color(0xFFA3E635);
  static Color get purple => AppColors.primary;
}

class GroupChatScreen extends StatefulWidget {
  final String groupName; // node key in Groups (e.g. "global chat")
  const GroupChatScreen({super.key, required this.groupName});
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _db = DatabaseService();

  late final DatabaseReference _groupMessagesRef;
  StreamSubscription<DatabaseEvent>? _newMessageSub;
  StreamSubscription<DatabaseEvent>? _removedMessageSub;

  final List<MessageModel> _messages = [];
  final Set<String> _loadedMessageIds = {};
  String? _newestMessageKey;
  MessageModel? _replyToMessage;
  String _anonymousName = 'Anonymous';
  String? _myUserId;
  String _groupName = '';
  bool _isLoading = true; 
  bool _isEmpty = true;

  final Map<String, int> _senderColorMap = {};
  int _nextColorIndex = 0;

  List<Map<String, String>> get _availableSounds => SoundUtils.allSounds;

  @override
  void initState() {
    super.initState();
    LogsService().startTracking('group_chat');
    _groupMessagesRef = FirebaseDatabase.instance.ref('Groups').child(widget.groupName).child('messages');
    NotificationService.activeChatSessionId = widget.groupName;
    _init();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _myUserId = user.uid;

    final userData = await _db.fetchUser(_myUserId!);
    if (userData != null && mounted) {
      setState(() => _anonymousName = userData.anonymousName ?? 'Anonymous');
    }

    // Fetch group info for display name
    try {
      final raw = await FirebaseDatabase.instance.ref('Groups').child(widget.groupName).get();
      if (raw.exists && raw.value != null) {
        final data = Map<dynamic, dynamic>.from(raw.value as Map);
        _groupName = (data['groupName'] as String?) ?? (data['groupId'] as String?) ?? widget.groupName;
      } else {
        _groupName = widget.groupName;
      }
    } catch (_) {
      _groupName = widget.groupName;
    }

    // Join the group (no-op if already member)
    await _db.joinGroup(widget.groupName, _myUserId!);

    await _loadExistingMessages();
    _listenForNewMessages();
  }

  Future<void> _loadExistingMessages() async {
    try {
      final snapshot = await _groupMessagesRef.orderByChild('time').limitToLast(150).get();

      if (!snapshot.exists || snapshot.value == null) {
        if (mounted) setState(() { _isEmpty = true; _isLoading = false; });
        return;
      }

      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final loaded = <MessageModel>[];
      String? lastKey;

      for (final entry in map.entries) {
        lastKey = entry.key.toString();
        try {
          final message = MessageModel.fromJson(Map<dynamic, dynamic>.from(entry.value as Map));
          message.messageId = entry.key.toString();
          _loadedMessageIds.add(message.messageId!);
          loaded.add(message);
        } catch (_) {}
      }

      loaded.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
      _newestMessageKey = lastKey;

      if (mounted) {
        setState(() {
          _messages.addAll(loaded);
          _isEmpty = _messages.isEmpty;
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _listenForNewMessages() {
    Query query = _newestMessageKey != null 
        ? _groupMessagesRef.orderByKey().startAfter(_newestMessageKey!)
        : _groupMessagesRef.orderByKey();

    _newMessageSub = query.onChildAdded.listen((event) {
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
          _newestMessageKey = key;
          _isEmpty = false;
        });
        _scrollToBottom();
      }
    });

    _removedMessageSub = _groupMessagesRef.onChildRemoved.listen((event) {
      final key = event.snapshot.key;
      if (key == null || !mounted) return;
      setState(() {
        _loadedMessageIds.remove(key);
        _messages.removeWhere((m) => m.messageId == key);
        _isEmpty = _messages.isEmpty;
      });
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _showSoundPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _G.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SoundPickerSheet(
        sounds: _availableSounds,
        textPrimary: _G.textPrimary,
        rowColor: _G.textTertiary.withValues(alpha: 0.1),
        iconColor: _G.activeGreen,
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
      tabColor: _G.purple,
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
      _sendMessage(explicitContent: content.uri);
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
        _sendMessage(explicitContent: uploadedUrl);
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

  void _sendMessage({String? explicitContent}) {
    final content = explicitContent ?? _controller.text.trim();
    if (content.isEmpty) return;
    final messageId = _groupMessagesRef.push().key;
    if (messageId == null) return;

    final replied = _replyToMessage;
    final message = MessageModel(
      messageId: messageId,
      messageString: content,
      senderId: _anonymousName,
      receiverId: 'all',
      sessionId: widget.groupName,
      time: DateTime.now().millisecondsSinceEpoch,
      replyToSender: replied?.senderId,
      replyToContent: replied?.messageString,
    );

    // Optimistic UI: display message and clear input immediately
    setState(() {
      _messages.add(message);
      _loadedMessageIds.add(messageId);
      _replyToMessage = null;
    });
    _controller.clear();
    _scrollToBottom();

    _groupMessagesRef.child(messageId).set(message.toJson()).catchError((e) {
      debugPrint('Failed to send group message: $e');
    });

    // Send FCM push notification to all group members except self
    if (_myUserId != null) {
      final isGif = content.startsWith('http') && (content.contains('giphy.com') || content.endsWith('.gif'));
      FcmSenderService().sendGroupNotification(
        groupId: widget.groupName,
        title: '$_groupName: $_anonymousName',
        body: isGif ? 'Sent a GIF' : content,
        excludeUserIds: [_myUserId!],
      );
    }
  }

  int _getColorIndex(String? senderId) {
    if (senderId == null) return 0;
    if (!_senderColorMap.containsKey(senderId)) {
      _senderColorMap[senderId] = _nextColorIndex;
      _nextColorIndex = (_nextColorIndex + 1) % 8;
    }
    return _senderColorMap[senderId]!;
  }

  @override
  void dispose() {
    LogsService().stopTracking('group_chat');
    NotificationService.activeChatSessionId = null;
    _newMessageSub?.cancel();
    _removedMessageSub?.cancel();
    _controller.dispose();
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
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: NB.cobaltBlue))
                  : _isEmpty
                      ? _buildEmptyState()
                      : _buildChatList(),
            ),
            if (_replyToMessage != null) _buildReplyBar(),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              NBPressable(
                onTap: () => Navigator.pop(context),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _groupName,
                      style: NB.heading(size: 18, color: NB.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'anonymous college space',
                      style: NB.caption(size: 11, color: NB.cobaltBlue, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              NBPressable(
                onTap: () => context.push('/group-info/${widget.groupName}'),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: NB.cardDecoration(
                    bg: NB.cobaltBlue.withValues(alpha: 0.12),
                    radius: NB.radiusSm,
                    boxShadow: NB.shadowSm,
                  ),
                  child: const Icon(Icons.info_outline_rounded, size: 19, color: NB.cobaltBlue),
                ),
              ),
            ],
          ),
        ),
        Container(height: 1.5, color: NB.borderBlack),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: NB.cardDecoration(
              bg: NB.cobaltBlue.withValues(alpha: 0.12),
              radius: NB.radiusMd,
              boxShadow: NB.shadowSm,
            ),
            child: const Center(child: Text('💬', style: TextStyle(fontSize: 38))),
          ),
          const SizedBox(height: 16),
          Text('No messages yet', style: NB.heading(size: 18, color: NB.textPrimary)),
          const SizedBox(height: 4),
          Text('Be the first to drop a message!', style: NB.caption(size: 13)),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final isMine = msg.senderId == _anonymousName;
        return ChatBubble(
          message: msg,
          isMine: isMine,
          username: isMine ? null : msg.senderId,
          colorIndex: _getColorIndex(msg.senderId),
          onLongPress: () => _showGroupMessageActions(msg, isMine),
        );
      },
    );
  }

  void _showGroupMessageActions(MessageModel msg, bool isMine) {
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
                    final msgId = msg.messageId!;
                    setState(() => _messages.removeWhere((m) => m.messageId == msgId));
                    try {
                      await _groupMessagesRef.child(msgId).remove();
                    } catch (_) {}
                  },
                ),
            ],
          ),
        ),
      ),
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
            width: 3, height: 36,
            decoration: BoxDecoration(color: _G.purple, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  replied.senderId ?? 'Reply',
                  style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w700, color: _G.purple),
                ),
                const SizedBox(height: 2),
                if (isAsset && !_isAudioAsset(replyContent))
                  Row(
                    children: [
                      SizedBox(width: 24, height: 24, child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.asset(replyContent, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                      )),
                      const SizedBox(width: 6),
                      Text('Image', style: GoogleFonts.dmSans(fontSize: 12, color: _G.textTertiary)),
                    ],
                  )
                else if (isAsset && _isAudioAsset(replyContent))
                  Text('🎵 Audio', style: GoogleFonts.dmSans(fontSize: 12, color: _G.textTertiary))
                else if (!isRemoteImage)
                  Text(replyContent, style: GoogleFonts.dmSans(fontSize: 12, color: _G.textTertiary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: _G.textTertiary),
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
                controller: _controller,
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
                  hintText: 'say something...',
                  hintStyle: NB.body(size: 13, color: NB.textHint),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          NBPressable(
            onTap: _sendMessage,
            child: Container(
              width: 46,
              height: 46,
              decoration: NB.cardDecoration(
                bg: NB.cobaltBlue,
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
