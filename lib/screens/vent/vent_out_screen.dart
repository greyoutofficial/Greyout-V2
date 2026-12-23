import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../models/session_history_model.dart';
import '../../services/database_service.dart';
import '../../services/session_manager.dart';
import '../../services/fcm_sender_service.dart';
import '../../services/logs_service.dart';
import '../../services/presence_service.dart';
import '../../widgets/sdui_renderer.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../services/auth_service.dart';
import '../../widgets/neo_brutalist_leaf_icon.dart';

class _V {
  _V._();
  static Color get bg => AppColors.background;
  static Color get card => AppColors.card;
  static Color get borderSubtle => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textTertiary => AppColors.textHint;
  static Color get green => AppColors.success;
}

class VentOutScreen extends StatefulWidget {
  const VentOutScreen({super.key});
  @override
  State<VentOutScreen> createState() => _VentOutScreenState();
}

class _VentOutScreenState extends State<VentOutScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseService();
  final _sessionManager = SessionManager();
  final _fcmSender = FcmSenderService();
  final _fbDb = FirebaseDatabase.instance;

  late AnimationController _chatShakeController;
  late Animation<double> _chatShakeAnim;

  String? _myUserId;
  String _myAnonymousName = 'Anonymous User';
  String? _myGender;
  String? _selectedCategory;

  // Independent Preference filters
  String? _prefCollege;
  String? _prefBatchYear;
  String? _prefCurrentYear;

  bool _isBroadcasting = false;

  List<String> _colleges = [];
  final _batchYears = ['2020', '2021', '2022', '2023', '2024', '2025', '2026'];
  final _currentYears = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    '5th Year',
  ];

  bool _isLoadingUsers = false;
  bool _usersLoaded = false;
  bool _hasNavigatedAway = false;
  bool _stateReady = false;

  // Request-based flow state
  bool _isWaiting = false;
  String? _waitingForPeer;
  String? _currentRequestId;
  String? _currentReceiverId;
  Set<String> _sentRequestIds = {};
  Map<String, SessionModel> _existingSessionsByPeerId = {};
  StreamSubscription? _sessionSubscription;
  StreamSubscription? _sentRequestsSub;
  StreamSubscription? _receiverSessionSub;
  Timer? _requestStatusTimer;

  List<UserModel> _activeUsers = [];
  Set<String> _blockedUserIds = {};
  Timer? _refreshTimer;
  Timer? _fallbackTimer;
  final ScrollController _userListScrollCtrl = ScrollController();
  int _visibleCount = 8;

  int _activeTab = 0; // 0 = ventout, 1 = history
  List<SessionHistoryModel> _historySessions = [];
  bool _isLoadingHistory = false;

  final Map<String, bool> _peerOnlineStatus = {};
  final List<StreamSubscription> _statusSubscriptions = [];
  static List<SessionHistoryModel>? _cachedVentSessions;

  final _categories = [
    ('Stress & Anxiety', const Color(0xFFFF453A)), // Red
    ('RANT', const Color(0xFFFF8DA1)),             // Baby pink
    ('Academic Pressure', const Color(0xFF00E599)), // Green
    ('Just Want to Talk', const Color(0xFFFFD600)), // Yellow
    ('BT talk', const Color(0xFFE8FF00)),           // Neon Acid Lime
  ];

  @override
  void initState() {
    super.initState();
    _chatShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _chatShakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -6.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _chatShakeController,
      curve: Curves.easeInOut,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted && _activeTab == 0) {
          _triggerChatShake();
        }
      });
    });

    LogsService().startTracking('ventout');
    _userListScrollCtrl.addListener(_onUserListScroll);
    _loadColleges();
    _init();
  }

  void _triggerChatShake() {
    HapticFeedback.lightImpact();
    _chatShakeController.forward(from: 0.0);
  }

  Future<void> _loadColleges() async {
    try {
      final colleges = await AuthService().fetchColleges();
      if (mounted) setState(() => _colleges = colleges);
    } catch (_) {}
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _myUserId = user.uid;
    final userData = await _db.fetchUser(_myUserId!);
    if (userData != null && mounted) {
      setState(() {
        _myAnonymousName = userData.anonymousName ?? 'Anonymous User';
        _myGender = userData.gender;
      });
    }
    _listenSentRequests();
    _fetchHistory();
  }

  Future<void> _loadActiveUsers() async {
    if (_selectedCategory == null) {
      _showSnack('Please select a category first');
      return;
    }
    setState(() {
      _isLoadingUsers = true;
      _usersLoaded = false;
      _stateReady = false;
      _visibleCount = 8;
    });
    try {
      final users = await _db.fetchActiveUsers();
      final blockedSet = _myUserId != null
          ? await _db.getBlockedUsers(_myUserId!)
          : <String>{};
      if (mounted) {
        var filtered = _applyHardFilters(users);
        setState(() {
          _activeUsers = filtered;
          _blockedUserIds = blockedSet;
          _usersLoaded = true;
        });

        // Check which users already have sessions with me
        await _checkExistingSessions(filtered);

        if (mounted)
          setState(() {
            _stateReady = true;
            _isLoadingUsers = false;
          });

        // Flowchart: fetch activeUsers => filter => check count < 4 => broadcast
        if (filtered.length < 4) {
          _sendVentoutBroadcast();
        }

        _startAutoRefresh();
        if (filtered.isEmpty) _startFallbackTimer();
      }
    } catch (e) {
      if (mounted)
        setState(() {
          _isLoadingUsers = false;
          _usersLoaded = true;
          _stateReady = true;
        });
    }
  }

  /// Check which peers already have an existing VENTOUT session — uses 2 queries total
  Future<void> _checkExistingSessions(List<UserModel> users) async {
    if (_myUserId == null) return;
    final peerIds = users.map((u) => u.userId).whereType<String>().toSet();

    final sessionsRef = _fbDb.ref('Sessions');
    final results = <SessionModel>[];

    try {
      final querySnaps = await Future.wait([
        sessionsRef.orderByChild('sessionInitiatorId').equalTo(_myUserId).get(),
        sessionsRef.orderByChild('receiverId').equalTo(_myUserId).get(),
      ]);
      final seenSessionIds = <String>{};
      for (final snap in querySnaps) {
        if (snap.exists && snap.value != null) {
          final map = Map<dynamic, dynamic>.from(snap.value as Map);
          for (final e in map.entries) {
            try {
              final s = SessionModel.fromJson(
                Map<dynamic, dynamic>.from(e.value as Map),
              );
              if (s.sessionId != null &&
                  seenSessionIds.add(s.sessionId!) &&
                  s.isActive &&
                  s.sessionId!.startsWith('vent_')) {
                final isMember = (s.members != null && s.members!.contains(_myUserId)) ||
                    s.sessionInitiatorId == _myUserId ||
                    s.receiverId == _myUserId;
                if (isMember) {
                  results.add(s);
                }
              }
            } catch (_) {}
          }
        }
      }
    } catch (_) {}

    final sessionMap = <String, SessionModel>{};
    for (final s in results) {
      if (s.members != null) {
        for (final m in s.members!) {
          if (m != _myUserId && peerIds.contains(m)) {
            sessionMap[m] = s;
          }
        }
      }
      if (s.sessionInitiatorId != null && s.sessionInitiatorId != _myUserId && peerIds.contains(s.sessionInitiatorId)) {
        sessionMap[s.sessionInitiatorId!] = s;
      }
      if (s.receiverId != null && s.receiverId != _myUserId && peerIds.contains(s.receiverId)) {
        sessionMap[s.receiverId!] = s;
      }
    }

    if (mounted) setState(() => _existingSessionsByPeerId = sessionMap);
  }

  List<UserModel> _applyHardFilters(List<UserModel> users) {
    var list = users
        .where((u) => u.userId != _myUserId && u.anonymousName != null)
        .toList();
    if (_prefCollege != null && _prefCollege!.isNotEmpty) {
      list = list.where((u) => u.collegeName != _prefCollege).toList();
    }
    if (_prefBatchYear != null && _prefBatchYear!.isNotEmpty) {
      list = list.where((u) => u.batchYear != _prefBatchYear).toList();
    }
    if (_prefCurrentYear != null && _prefCurrentYear!.isNotEmpty) {
      list = list.where((u) => u.currentYear != _prefCurrentYear).toList();
    }
    return list;
  }

  /// Persistent Device-Level Cooldown Logic
  Future<void> _sendVentoutBroadcast() async {
    if (_isBroadcasting) return;

    final prefs = await SharedPreferences.getInstance();
    final lastTime = prefs.getInt('last_discovery_broadcast') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    // 10 minute cooldown check (600,000 ms)
    if (now - lastTime < 600000) {
      debugPrint('[VentOut] Broadcast suppressed: Cooldown active');
      return;
    }

    _isBroadcasting = true;
    try {
      await _fcmSender.sendBroadcastNotification(
        title: 'Activity in VentOut 💨',
        body: 'Hey, someone wants to talk! Join now and connect anonymously.',
        data: {'source': 'ventout', 'event': 'low_count'},
      );
      await prefs.setInt('last_discovery_broadcast', now);
      debugPrint('[VentOut] Broadcast sent successfully');
    } catch (e) {
      debugPrint('[VentOut] Broadcast failed: $e');
    } finally {
      _isBroadcasting = false;
    }
  }

  void _startFallbackTimer() {
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(const Duration(seconds: 20), () {
      if (!mounted || _hasNavigatedAway) return;
      if (_activeUsers.isEmpty) {
        _showSnack('Broadening search to more users...');
        _refreshActiveUsers();
      }
    });
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || _hasNavigatedAway || _isWaiting) {
        _refreshTimer?.cancel();
        return;
      }
      _refreshActiveUsers();
    });
  }

  Future<void> _refreshActiveUsers() async {
    if (_isWaiting) return;
    if (mounted)
      setState(() {
        _stateReady = false;
        _visibleCount = 8;
      });
    try {
      final users = await _db.fetchActiveUsers();
      if (mounted) {
        var filtered = _applyHardFilters(users);
        setState(() => _activeUsers = filtered);
        if (filtered.isNotEmpty) _fallbackTimer?.cancel();
        await _checkExistingSessions(filtered);
        if (mounted) setState(() => _stateReady = true);

        if (filtered.length < 4) {
          _sendVentoutBroadcast();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _stateReady = true);
    }
  }

  Future<void> _fetchHistory() async {
    if (_myUserId == null) return;

    // Instantly show cached chat history if available (0ms loading!)
    if (_cachedVentSessions != null && _cachedVentSessions!.isNotEmpty) {
      setState(() {
        _historySessions = List.from(_cachedVentSessions!);
        _isLoadingHistory = false;
      });
      _listenToPeerStatuses();
    } else {
      setState(() => _isLoadingHistory = true);
    }

    try {
      // Refresh blocked users for history coloring
      final blocked = await _db.getBlockedUsers(_myUserId!).timeout(
        const Duration(seconds: 3),
        onTimeout: () => _blockedUserIds,
      );
      if (mounted) setState(() => _blockedUserIds = blocked);

      final sessionsRef = _fbDb.ref('Sessions');
      final results = <SessionHistoryModel>[];
      final addedIds = <String>{};

      try {
        final querySnaps = await Future.wait([
          sessionsRef
              .orderByChild('sessionInitiatorId')
              .equalTo(_myUserId)
              .get()
              .timeout(const Duration(seconds: 8)),
          sessionsRef
              .orderByChild('receiverId')
              .equalTo(_myUserId)
              .get()
              .timeout(const Duration(seconds: 8)),
        ]);

        final merged = <String, Map<dynamic, dynamic>>{};
        for (final snapshot in querySnaps) {
          if (snapshot.exists && snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
            for (final entry in map.entries) {
              if (entry.value is Map) {
                merged[entry.key.toString()] =
                    Map<dynamic, dynamic>.from(entry.value as Map);
              }
            }
          }
        }

        if (merged.isNotEmpty) {
          for (final entry in merged.entries) {
            try {
              final sessionData = entry.value;
              final deletedFor = sessionData['deletedFor'];
              if (deletedFor is Map && deletedFor[_myUserId] == true) continue;
              final session = SessionModel.fromJson(sessionData);
              if (session.sessionId == null ||
                  !session.sessionId!.startsWith('vent_')) {
                continue;
              }
              final isMember = (session.members != null && session.members!.contains(_myUserId)) ||
                  session.sessionInitiatorId == _myUserId ||
                  session.receiverId == _myUserId;
              if (!isMember) continue;
              if (addedIds.contains(session.sessionId)) continue;
              addedIds.add(session.sessionId!);

              String peerName = 'Unknown';
              String? peerId;
              if (session.membersToCharacterMap != null) {
                for (final e in session.membersToCharacterMap!.entries) {
                  if (e.key != _myUserId) {
                    peerName = e.value;
                    peerId = e.key;
                    break;
                  }
                }
              }

              if (peerName == 'Unknown') {
                if (session.sessionInitiatorId == _myUserId) {
                  peerName = session.receiverAnonymousName ?? 'Peer';
                  peerId = session.receiverId;
                } else {
                  peerName = session.sessionInitiatorAnonymousName ?? 'Peer';
                  peerId = session.sessionInitiatorId;
                }
              }

              results.add(
                SessionHistoryModel(
                  sessionId: session.sessionId,
                  sessionName: session.category ?? 'VentOut',
                  timestamp: _formatTimestamp(session.sessionStartTime ?? session.stateTimestamp),
                  peerName: peerName,
                  receiverId: peerId,
                  sessionType: 'ventout',
                ),
              );
            } catch (_) {}
          }
        }
      } catch (_) {}

      results.sort((a, b) => (b.sessionId ?? '').compareTo(a.sessionId ?? ''));
      _cachedVentSessions = results;
      if (mounted) {
        setState(() {
          _historySessions = results;
        });
        _listenToPeerStatuses();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  void _listenToPeerStatuses() {
    for (var sub in _statusSubscriptions) sub.cancel();
    _statusSubscriptions.clear();

    final peerIds = _historySessions
        .map((s) => s.receiverId)
        .whereType<String>()
        .toSet();
    for (final id in peerIds) {
      final sub = _fbDb.ref('Users').child(id).onValue.listen(
        (event) {
          if (!mounted) return;
          bool online = false;
          if (event.snapshot.exists && event.snapshot.value is Map) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            final isActive = map['isActive'] == true;
            final lastSeen = map['lastSeen'] is int
                ? map['lastSeen'] as int
                : int.tryParse(map['lastSeen']?.toString() ?? '');
            online = PresenceService.isUserOnline(
              isActive: isActive,
              lastSeen: lastSeen,
            );
          }
          setState(() => _peerOnlineStatus[id] = online);
        },
        onError: (_) {},
      );
      _statusSubscriptions.add(sub);
    }
  }

  String _formatTimestamp(int? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      return DateFormat(
        'MMM dd, yyyy',
      ).format(DateTime.fromMillisecondsSinceEpoch(timestamp));
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<void> _handleConnect(UserModel peer) async {
    if (_myUserId == null || peer.userId == null) return;

    final banStatus = await _db.checkBanStatus(_myUserId!);
    if (banStatus.isBanned) {
      _showBanNotice(banStatus.formattedMessage);
      return;
    }

    setState(() {
      _isWaiting = true;
      _waitingForPeer = peer.anonymousName ?? 'Anonymous';
      _currentReceiverId = peer.userId;
    });
    _refreshTimer?.cancel();

    late final String requestId;
    try {
      requestId = await _sessionManager.sendConnectionRequest(
        senderId: _myUserId!,
        senderAnonymousName: _myAnonymousName,
        senderGender: _myGender ?? 'NA',
        receiverId: peer.userId!,
        receiverAnonymousName: peer.anonymousName!,
        category: _selectedCategory ?? 'General',
        fragmentType: 'VENTOUT',
      );
    } on ConnectionRequestBlockedException catch (error) {
      if (!mounted) return;
      setState(() {
        _isWaiting = false;
        _waitingForPeer = null;
        _currentReceiverId = null;
      });
      switch (error.reason) {
        case ConnectionRequestBlockReason.userBanned:
          _showBanNotice(error.customMessage ?? 'Your account is currently suspended.');
          break;
        case ConnectionRequestBlockReason.incomingRequestExists:
          _showSnack(
            'This user already sent you a request. Accept it from Notifications.',
          );
          break;
        case ConnectionRequestBlockReason.outgoingRequestExists:
          _showSnack('Request already pending. Reminder sent.');
          break;
        case ConnectionRequestBlockReason.sessionExists:
          _showSnack(
            'A session already exists with this user. Use Ping to reconnect.',
          );
          break;
      }
      return;
    }

    setState(() => _currentRequestId = requestId);

    if (mounted) {
      _showSnack('Connection request sent to ${peer.anonymousName}!');
    }

    // Listen for accepted session
    _listenForAcceptedSession(peer.userId!);
    // Fallback poll of request status
    _startPollingRequestStatus(peer.userId!, requestId);
  }

  void _startPollingRequestStatus(String receiverId, String requestId) {
    _requestStatusTimer?.cancel();
    _requestStatusTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted || _hasNavigatedAway) {
        _requestStatusTimer?.cancel();
        return;
      }
      try {
        final snap = await _fbDb
            .ref('ConnectionRequests')
            .child(requestId)
            .child('requestStatus')
            .get();
        if (!snap.exists || snap.value == null) return;
        final status = snap.value as String;

        if (status == 'accepted') {
          _requestStatusTimer?.cancel();
          final snap2 = await _fbDb
              .ref('ConnectionRequests')
              .child(requestId)
              .child('sessionId')
              .get();
          final sessionId = snap2.value as String?;
          if (sessionId != null && mounted) {
            _hasNavigatedAway = true;
            _sessionSubscription?.cancel();
            context.push('/chat/$sessionId');
          }
        } else if (status == 'rejected') {
          _requestStatusTimer?.cancel();
          if (mounted) {
            _showSnack('$_waitingForPeer declined your request');
            _cancelWaiting();
          }
        }
      } catch (_) {}
    });
  }

  Future<void> _pingPeer(SessionHistoryModel session) async {
    if (session.receiverId == null) return;
    await _fcmSender.sendCustomNotification(
      userId: session.receiverId!,
      title: 'Ping! 👋',
      body: '$_myAnonymousName wants to chat with you again!',
      data: {'type': 'ping', 'sessionId': session.sessionId},
    );
    _showSnack('Pinged ${session.peerName}!');
  }

  void _showBanNotice(String message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: NB.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEF4444), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                offset: const Offset(4, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.block_rounded, color: Color(0xFFEF4444), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'ACCOUNT SUSPENDED',
                      style: NB.heading(size: 16, color: const Color(0xFFEF4444), weight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: NB.body(size: 13.5, color: NB.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                'While suspended, you cannot initiate new conversations, post, or comment.',
                style: NB.caption(size: 12, color: NB.textSecondary),
              ),
              const SizedBox(height: 20),
              NBButton(
                label: 'I UNDERSTAND',
                bg: NB.warmCream,
                textColor: NB.deepBlack,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Watch sent requests to show pending status on user cards
  void _listenSentRequests() {
    if (_myUserId == null) return;
    _sentRequestsSub?.cancel();
    _sentRequestsSub = _sessionManager.watchSentRequests(_myUserId!).listen((
      requests,
    ) {
      if (!mounted) return;
      final pendingIds = <String>{};
      for (final r in requests) {
        if (r.requestStatus == 'pending' && r.receiverId != null) {
          pendingIds.add(r.receiverId!);
        }
      }
      setState(() => _sentRequestIds = pendingIds);
    }, onError: (_) {});
  }

  /// Listen for a session created after sending a request
  void _listenForAcceptedSession(String peerId) {
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    if (_myUserId == null) return;

    void handleSnapshot(DataSnapshot snapshot) {
      if (!mounted || _hasNavigatedAway) return;
      if (!snapshot.exists || snapshot.value == null) return;
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);

      for (final entry in map.entries) {
        try {
          final session = SessionModel.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
          if (session.sessionId == null ||
              !session.sessionId!.startsWith('vent_')) {
            continue;
          }
          if (!session.isActive) continue;
          final hasMe = (session.members != null && session.members!.contains(_myUserId)) ||
              session.sessionInitiatorId == _myUserId ||
              session.receiverId == _myUserId;
          final hasPeer = (session.members != null && session.members!.contains(peerId)) ||
              session.sessionInitiatorId == peerId ||
              session.receiverId == peerId;
          if (!hasMe || !hasPeer) continue;
          // Session found! Navigate to chat
          _hasNavigatedAway = true;
          _sessionSubscription?.cancel();
          _receiverSessionSub?.cancel();
          if (mounted) context.push('/chat/${session.sessionId}');
          return;
        } catch (_) {}
      }
    }

    _sessionSubscription = _fbDb
        .ref('Sessions')
        .orderByChild('sessionInitiatorId')
        .equalTo(_myUserId)
        .onValue
        .listen((event) => handleSnapshot(event.snapshot), onError: (_) {});

    _receiverSessionSub = _fbDb
        .ref('Sessions')
        .orderByChild('receiverId')
        .equalTo(_myUserId)
        .onValue
        .listen((event) => handleSnapshot(event.snapshot), onError: (_) {});
  }

  /// Cancel waiting state and go back to users list
  void _cancelWaiting() {
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _requestStatusTimer?.cancel();
    setState(() {
      _isWaiting = false;
      _waitingForPeer = null;
      _currentRequestId = null;
      _currentReceiverId = null;
    });
    _startAutoRefresh();
  }

  /// Ping a user who has an existing session with us
  Future<void> _pingUser(UserModel peer) async {
    if (peer.userId == null) return;
    final existing = _existingSessionsByPeerId[peer.userId];
    await _fcmSender.sendCustomNotification(
      userId: peer.userId!,
      title: 'Ping! 👋',
      body: '$_myAnonymousName wants to chat with you again!',
      data: {
        'type': 'ping',
        'sessionId': existing?.sessionId ?? '',
        'senderId': _myUserId,
      },
    );
    _showSnack('Pinged ${peer.anonymousName}!');
  }

  void _cancelSearch() {
    _refreshTimer?.cancel();
    _sessionSubscription?.cancel();
    setState(() {
      _usersLoaded = false;
      _isLoadingUsers = false;
      _activeUsers.clear();
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.dmSans(color: _V.textPrimary),
        ),
        backgroundColor: _V.card,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _chatShakeController.dispose();
    LogsService().stopTracking('ventout');
    for (var sub in _statusSubscriptions) sub.cancel();
    _refreshTimer?.cancel();
    _fallbackTimer?.cancel();
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _sentRequestsSub?.cancel();
    _requestStatusTimer?.cancel();
    _userListScrollCtrl.removeListener(_onUserListScroll);
    _userListScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: NB.bg,
      child: SafeArea(
        child: _usersLoaded ? _buildUsersListUI() : _buildMainUI(),
      ),
    );
  }

  Widget _buildMainUI() {
    return Column(
      children: [
        _buildHeader(),
        const SduiSlot(placement: 'vent_top'),
        _buildTabs(),
        Expanded(
          child: _activeTab == 0
              ? _buildVentOutContent()
              : _buildHistoryContent(),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('vent', style: NB.display(size: 28, color: NB.mintGreen)),
              Text(' out', style: NB.display(size: 28, color: NB.textPrimary)),
              const Spacer(),
              NBChip(
                label: 'anon · safe',
                bg: NB.mintGreen.withValues(alpha: 0.16),
                borderColor: NB.borderBlack,
                textColor: NB.textPrimary,
                icon: Icons.visibility_off_rounded,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'say it. someone will listen.',
            style: NB.caption(size: 12, color: NB.textSecondary, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: NB.card,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          children: [
            _tab(0, '💫', 'vent out'),
            Container(width: 2, height: double.infinity, color: NB.borderBlack),
            _tab(1, '💬', 'Chats'),
          ],
        ),
      ),
    );
  }

  Widget _tab(int index, String emoji, String label) {
    final active = _activeTab == index;
    Widget content = Container(
      color: active ? NB.deepBlack : Colors.transparent,
      alignment: Alignment.center,
        child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (index == 0)
            NeoBrutalistLeafIcon(
              size: 16,
              color: active ? NB.mintGreen : NB.textSecondary,
              outlineColor: NB.borderBlack,
              strokeWidth: 1.2,
            )
          else
            Text(emoji),
          const SizedBox(width: 6),
          Text(
            label,
            style: NB.heading(
              size: 13,
              color: active ? NB.mintGreen : NB.textSecondary,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (index == 1) {
      content = AnimatedBuilder(
        animation: _chatShakeAnim,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_chatShakeAnim.value, 0),
            child: child,
          );
        },
        child: content,
      );
    }

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          if (index == 0) {
            _triggerChatShake();
          }
          setState(() => _activeTab = index);
          if (index == 1) _fetchHistory();
        },
        child: content,
      ),
    );
  }

  Widget _buildVentOutContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          _buildHeroSection(),
          const SizedBox(height: 18),
          _buildQuoteNote(),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'HOW ARE YOU FEELING TODAY?',
                  style: NB.mono(
                    size: 12,
                    color: NB.textSecondary,
                    weight: FontWeight.w700,
                  ).copyWith(letterSpacing: 1.3),
                ),
                const SizedBox(width: 10),
                const SizedBox(
                  width: 20,
                  height: 18,
                  child: CustomPaint(painter: _YellowRaysPainter()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildMoodTile(
                    title: 'Share\nFreely',
                    bg: const Color(0xFFFFE600),
                    shadowColor: NB.borderBlack,
                    categoryValue: 'RANT',
                    iconPainter: const _ScribbleIconPainter(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMoodTile(
                    title: 'Talk to\nSomeone',
                    bg: const Color(0xFFD6B4FC),
                    shadowColor: NB.borderBlack,
                    categoryValue: 'Just Want to Talk',
                    iconPainter: const _ChatBubblesIconPainter(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMoodTile(
                    title: 'Feel\nLighter',
                    bg: const Color(0xFF9BF0C3),
                    shadowColor: NB.borderBlack,
                    categoryValue: 'Stress & Anxiety',
                    iconPainter: const _HeartRaysIconPainter(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildFindMatchButton(),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 1,
                    color: NB.textHint.withValues(alpha: 0.3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '“a problem shared is a load lighter.”',
                    style: NB.mono(
                      size: 10.5,
                      color: NB.textHint,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 1,
                    color: NB.textHint.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryContent() {
    if (_isLoadingHistory && _historySessions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: NB.mintGreen, strokeWidth: 2.5),
      );
    }
    if (_historySessions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchHistory,
        color: NB.mintGreen,
        backgroundColor: NB.card,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: _buildEmptyHistoryState(),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchHistory,
      color: NB.mintGreen,
      backgroundColor: NB.card,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: _historySessions.length,
        itemBuilder: (context, index) {
        final s = _historySessions[index];
        final online = _peerOnlineStatus[s.receiverId] ?? false;
        final isBlocked =
            s.receiverId != null && _blockedUserIds.contains(s.receiverId);
        final isAtrium = s.sessionId?.startsWith('heart_') == true;
        final accentBarColor = isBlocked
            ? AppColors.error
            : (isAtrium ? NB.atriumPink : NB.mintGreen);

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NBCard(
            padding: EdgeInsets.zero,
            borderColor: isBlocked ? AppColors.error : NB.borderBlack,
            shadow: NB.shadowSm,
            onTap: isBlocked ? null : () => context.push('/chat/${s.sessionId}'),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: accentBarColor,
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              NBGlanceAvatar(
                                initial: () {
                                  final clean = (s.peerName ?? '')
                                      .trim()
                                      .replaceFirst(RegExp(r'^@+'), '');
                                  return clean.isNotEmpty
                                      ? clean[0].toUpperCase()
                                      : 'A';
                                }(),
                                size: 42,
                                bg: isBlocked
                                    ? AppColors.error
                                    : (online ? null : NB.surfaceHigh),
                                gradient: (!isBlocked && online)
                                    ? LinearGradient(
                                        colors: isAtrium
                                            ? const [NB.electricPurple, NB.atriumPink]
                                            : const [NB.mintGreen, NB.electricPurple],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                textColor: isBlocked || online
                                    ? Colors.white
                                    : NB.textSecondary,
                                borderColor: (!isBlocked && online)
                                    ? NB.mintGreen
                                    : NB.borderBlack,
                                boxShadow: [
                                  BoxShadow(
                                    color: isBlocked
                                        ? AppColors.error
                                        : (online ? NB.mintGreen : NB.borderBlack),
                                    offset: const Offset(3, 3),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              if (!isBlocked && online)
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: NB.mintGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: NB.borderBlack,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.peerName ?? 'Anonymous',
                                  style: NB.heading(
                                    size: 15,
                                    color: isBlocked ? AppColors.error : NB.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (isBlocked) ...[
                                      Icon(Icons.block_rounded, size: 12, color: AppColors.error),
                                      const SizedBox(width: 4),
                                      Text('blocked', style: NB.caption(size: 12, color: AppColors.error)),
                                    ] else ...[
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: online ? NB.mintGreen : NB.textHint,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: NB.borderBlack, width: 1),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        online ? 'online now' : 'offline',
                                        style: NB.caption(
                                          size: 12,
                                          color: online ? NB.mintGreen : NB.textSecondary,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!isBlocked)
                            NBButton(
                              label: 'Ping →',
                              bg: NB.mintGreen,
                              textColor: NB.deepBlack,
                              height: 36,
                              width: 82,
                              shadow: NB.shadowSm,
                              onTap: () => _pingPeer(s),
                            ),
                          const SizedBox(width: 8),
                          NBPressable(
                            onTap: () => _confirmDeleteHistorySession(s),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: NB.cardDecoration(
                                bg: NB.hotPink.withValues(alpha: 0.14),
                                borderColor: NB.hotPink,
                                radius: NB.radiusSm,
                                boxShadow: NB.shadowSm,
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: NB.hotPink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

  void _confirmDeleteHistorySession(SessionHistoryModel session) {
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
                'Remove your chat with ${session.peerName ?? 'Anonymous'} from Vent Out history?',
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
                      final uid = _myUserId;
                      if (uid == null) return;
                      setState(() {
                        _historySessions.removeWhere((x) => x.sessionId == session.sessionId);
                        _cachedVentSessions?.removeWhere((x) => x.sessionId == session.sessionId);
                      });
                      try {
                        await _fbDb
                            .ref('Sessions/${session.sessionId}/deletedFor/$uid')
                            .set(true);
                      } catch (_) {}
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

  Widget _buildEmptyHistoryState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: NB.cardDecoration(
              bg: NB.mintGreen.withValues(alpha: 0.15),
              radius: NB.radiusMd,
              boxShadow: NB.shadowSm,
            ),
            child: const Center(
              child: Text('💨', style: TextStyle(fontSize: 38)),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'No conversations yet',
            style: NB.heading(size: 18, color: NB.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Start venting to connect with someone!',
            style: NB.caption(size: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Image.asset(
        'assets/images/vent_out_banner.png',
        width: double.infinity,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildQuoteNote() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Transform.rotate(
        angle: -0.022,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              painter: _TornPaperPainter(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                child: Text(
                  '“it\'s okay to not be okay,\nand it\'s more than okay to talk about it.”',
                  textAlign: TextAlign.center,
                  style: NB.mono(
                    size: 11.5,
                    color: NB.deepBlack,
                    weight: FontWeight.w600,
                  ).copyWith(height: 1.45),
                ),
              ),
            ),
            // Top-left yellow tape
            Positioned(
              left: -6,
              top: -6,
              child: Transform.rotate(
                angle: -0.22,
                child: Container(
                  width: 46,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE600),
                    border: Border.all(color: NB.deepBlack, width: 1.2),
                  ),
                ),
              ),
            ),
            // Bottom-right yellow tape
            Positioned(
              right: -6,
              bottom: -6,
              child: Transform.rotate(
                angle: -0.22,
                child: Container(
                  width: 46,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE600),
                    border: Border.all(color: NB.deepBlack, width: 1.2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodTile({
    required String title,
    required Color bg,
    required Color shadowColor,
    required String categoryValue,
    required CustomPainter iconPainter,
  }) {
    final isSelected = _selectedCategory == categoryValue;
    return NBPressable(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedCategory = categoryValue);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 122,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.white : NB.deepBlack,
            width: isSelected ? 3 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? bg.withValues(alpha: 0.7) : shadowColor,
              offset: const Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 42,
              height: 40,
              child: CustomPaint(painter: iconPainter),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: NB.heading(
                size: 13.5,
                color: NB.deepBlack,
                weight: FontWeight.w800,
              ).copyWith(height: 1.15),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFindMatchButton() {
    return NBPressable(
      onTap: _isLoadingUsers
          ? null
          : () {
              _selectedCategory ??= 'Just Want to Talk';
              _loadActiveUsers();
            },
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF141418),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.85),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.75),
              offset: const Offset(3, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoadingUsers)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
            else
              const Icon(Icons.search_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              _isLoadingUsers ? 'Searching...' : 'Find Someone →',
              style: NB.heading(
                size: 16,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersListUI() {
    if (_isWaiting) {
      return _buildWaitingUI();
    }
    return Column(
      children: [
        _buildHeader(),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              NBPressable(
                onTap: _cancelSearch,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: NB.cardDecoration(
                    bg: NB.card,
                    radius: NB.radiusSm,
                    boxShadow: NB.shadowSm,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.arrow_back_rounded, size: 15, color: NB.textPrimary),
                      const SizedBox(width: 4),
                      Text('Back', style: NB.label(size: 12, color: NB.textPrimary)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              NBChip(
                label: _selectedCategory ?? '',
                bg: NB.mintGreen.withValues(alpha: 0.2),
                borderColor: NB.borderBlack,
                textColor: NB.textPrimary,
              ),
              const Spacer(),
              NBChip(
                label: '${_activeUsers.length} online',
                bg: NB.acidYellow,
                borderColor: NB.borderBlack,
                textColor: NB.deepBlack,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(height: 1.5, color: NB.borderBlack),
        Expanded(
          child: _activeUsers.isEmpty
              ? _buildEmptyUsersState()
              : _buildUsersList(),
        ),
      ],
    );
  }

  Widget _buildWaitingUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: NBCard(
          bg: NB.mintGreen.withValues(alpha: 0.1),
          borderColor: NB.mintGreen,
          shadow: const [
            BoxShadow(color: NB.mintGreen, offset: Offset(5, 5), blurRadius: 0),
          ],
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⏳', style: TextStyle(fontSize: 52))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(begin: const Offset(0.95, 0.95), end: const Offset(1.08, 1.08), duration: 1.seconds),
              const SizedBox(height: 18),
              Text(
                'Waiting for ${_waitingForPeer ?? 'peer'}...',
                style: NB.heading(size: 20, color: NB.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'They\'ll get a notification and can accept right away. Hang tight.',
                textAlign: TextAlign.center,
                style: NB.body(size: 14, color: NB.textSecondary),
              ),
              const SizedBox(height: 16),
              const CircularProgressIndicator(strokeWidth: 2.5, color: NB.mintGreen),
              const SizedBox(height: 24),
              NBButton(
                label: 'Cancel Request',
                icon: Icons.close_rounded,
                bg: AppColors.error,
                textColor: Colors.white,
                width: double.infinity,
                height: 48,
                onTap: _cancelWaiting,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyUsersState() {
    final stillS = _fallbackTimer?.isActive == true;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: NB.cardDecoration(
                bg: NB.card,
                radius: NB.radiusMd,
                boxShadow: NB.shadowSm,
              ),
              child: Center(
                child: stillS
                    ? const CircularProgressIndicator(strokeWidth: 2.5, color: NB.mintGreen)
                    : const Text('💨', style: TextStyle(fontSize: 38)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              stillS ? 'Searching for people...' : 'No one\'s here right now',
              style: NB.heading(size: 18, color: NB.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              stillS
                  ? 'Looking for active users in $_selectedCategory'
                  : 'Try broadening your filters or refresh in a moment.',
              textAlign: TextAlign.center,
              style: NB.caption(size: 13),
            ),
            const SizedBox(height: 24),
            NBButton(
              label: 'Refresh',
              icon: Icons.refresh_rounded,
              bg: NB.mintGreen,
              textColor: NB.deepBlack,
              width: 160,
              height: 44,
              isLoading: _isLoadingUsers,
              onTap: () {
                setState(() => _isLoadingUsers = true);
                _refreshActiveUsers().then((_) {
                  if (mounted) setState(() => _isLoadingUsers = false);
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersList() {
    final count = _activeUsers.length < _visibleCount
        ? _activeUsers.length
        : _visibleCount;
    return ListView.builder(
      controller: _userListScrollCtrl,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      itemCount: count + (count < _activeUsers.length ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= count) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _V.textTertiary,
                ),
              ),
            ),
          );
        }
        return _buildUserCard(_activeUsers[index], index);
      },
    );
  }

  void _onUserListScroll() {
    if (_userListScrollCtrl.position.pixels >=
        _userListScrollCtrl.position.maxScrollExtent - 200) {
      if (_visibleCount < _activeUsers.length) {
        setState(
          () =>
              _visibleCount = (_visibleCount + 8).clamp(0, _activeUsers.length),
        );
      }
    }
  }

  Widget _buildUserCard(UserModel user, int index) {
    final initial = (user.anonymousName ?? 'A')[0].toUpperCase();
    final hasSession =
        user.userId != null &&
        _existingSessionsByPeerId.containsKey(user.userId);
    final hasPendingRequest =
        user.userId != null && _sentRequestIds.contains(user.userId);
    final isBlocked =
        user.userId != null && _blockedUserIds.contains(user.userId);

    Widget actionButton;
    if (!_stateReady) {
      actionButton = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: NB.mintGreen),
      );
    } else if (isBlocked) {
      actionButton = NBChip(
        label: 'Unblock',
        bg: AppColors.error.withValues(alpha: 0.14),
        borderColor: AppColors.error,
        textColor: AppColors.error,
        icon: Icons.block_rounded,
        onTap: () async {
          if (user.userId == null || _myUserId == null) return;
          await _db.unblockUser(_myUserId!, user.userId!);
          setState(() => _blockedUserIds.remove(user.userId));
          _showSnack('Unblocked ${user.anonymousName}');
        },
      );
    } else if (hasSession) {
      actionButton = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NBButton(
            label: 'Ping →',
            bg: NB.acidYellow,
            textColor: NB.deepBlack,
            height: 36,
            width: 82,
            shadow: NB.shadowSm,
            onTap: _isWaiting ? null : () => _pingUser(user),
          ),
          const SizedBox(width: 6),
          _buildBlockButton(user),
        ],
      );
    } else if (hasPendingRequest) {
      actionButton = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NBChip(
            label: 'Pending',
            bg: NB.cardSecondary,
            borderColor: NB.borderSubtle,
            textColor: NB.textHint,
            icon: Icons.hourglass_empty_rounded,
          ),
          const SizedBox(width: 6),
          _buildBlockButton(user),
        ],
      );
    } else {
      actionButton = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NBButton(
            label: 'Connect →',
            bg: NB.mintGreen,
            textColor: NB.deepBlack,
            height: 36,
            width: 100,
            shadow: NB.shadowSm,
            onTap: _isWaiting ? null : () => _handleConnect(user),
          ),
          const SizedBox(width: 6),
          _buildBlockButton(user),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NBCard(
        padding: const EdgeInsets.all(14),
        borderColor: isBlocked ? AppColors.error : NB.borderBlack,
        shadow: isBlocked
            ? NB.shadowSm
            : [
                BoxShadow(
                  color: NB.mintGreen.withValues(alpha: 0.35),
                  offset: const Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: NB.mintGreen,
                shape: BoxShape.circle,
                border: Border.all(color: NB.borderBlack, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: NB.heading(size: 18, color: NB.deepBlack, weight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.anonymousName ?? 'Anonymous',
                    style: NB.heading(
                      size: 15,
                      color: isBlocked ? AppColors.error : NB.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Builder(
                    builder: (_) {
                      final isOnline = PresenceService.isUserOnline(
                        isActive: user.isActive,
                        lastSeen: user.lastSeen,
                      );
                      final statusColor = isBlocked
                          ? AppColors.error
                          : (isOnline ? NB.mintGreen : NB.textSecondary);
                      final statusText = isBlocked
                          ? 'blocked'
                          : (isOnline ? 'online now' : 'offline');
                      return Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusText,
                            style: NB.caption(
                              size: 11,
                              color: statusColor,
                              weight: FontWeight.w700,
                            ),
                          ),
                          if (!isBlocked && user.collegeName?.isNotEmpty == true) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                user.collegeName!,
                                style: NB.caption(size: 11),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            actionButton,
          ],
        ),
      ),
    ).animate().fadeIn(
      delay: Duration(milliseconds: 50 * index),
      duration: 240.ms,
    );
  }

  Widget _buildBlockButton(UserModel user) {
    return GestureDetector(
      onTap: () async {
        if (user.userId == null || _myUserId == null) return;
        await _db.blockUser(_myUserId!, user.userId!);
        setState(() => _blockedUserIds.add(user.userId!));
        _showSnack('Blocked ${user.anonymousName}');
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          color: AppColors.error.withOpacity(0.08),
        ),
        child: Icon(
          Icons.block_rounded,
          size: 16,
          color: AppColors.error.withOpacity(0.6),
        ),
      ),
    );
  }
}

class _YellowRaysPainter extends CustomPainter {
  const _YellowRaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFE600)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.15, size.height * 0.35),
      Offset(size.width * 0.55, size.height * 0.05),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.58),
      Offset(size.width * 0.9, size.height * 0.42),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.22, size.height * 0.82),
      Offset(size.width * 0.72, size.height * 0.92),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TornPaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(4, 0);
    // Top edge
    path.lineTo(size.width - 4, 0);
    // Torn right edge
    const steps = 6;
    final stepH = size.height / steps;
    for (int i = 0; i < steps; i++) {
      final xOff = (i % 2 == 0) ? size.width - 6 : size.width;
      path.lineTo(xOff, (i + 0.5) * stepH);
    }
    path.lineTo(size.width - 4, size.height);
    // Bottom edge
    path.lineTo(4, size.height);
    // Torn left edge
    for (int i = steps - 1; i >= 0; i--) {
      final xOff = (i % 2 == 0) ? 0.0 : 6.0;
      path.lineTo(xOff, (i + 0.5) * stepH);
    }
    path.close();

    canvas.drawPath(
      path.shift(const Offset(3, 4)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawPath(path, Paint()..color = const Color(0xFFF3ECE0));
    canvas.drawPath(
      path,
      Paint()
        ..color = NB.deepBlack
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScribbleIconPainter extends CustomPainter {
  const _ScribbleIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NB.deepBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawOval(Rect.fromCenter(center: Offset(cx - 2, cy - 2), width: 28, height: 22), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(cx + 3, cy + 1), width: 24, height: 26), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy + 2), width: 20, height: 18), paint);
    final squiggle = Path()
      ..moveTo(cx - 10, cy + 8)
      ..cubicTo(cx - 4, cy - 10, cx + 6, cy + 12, cx + 12, cy - 6);
    canvas.drawPath(squiggle, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChatBubblesIconPainter extends CustomPainter {
  const _ChatBubblesIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NB.deepBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bubble = Path()
      ..addOval(Rect.fromLTWH(2, 8, 28, 20));
    canvas.drawPath(bubble, paint);
    // 3 dots inside
    final dot = Paint()..color = NB.deepBlack;
    canvas.drawCircle(const Offset(11, 18), 1.6, dot);
    canvas.drawCircle(const Offset(16, 18), 1.6, dot);
    canvas.drawCircle(const Offset(21, 18), 1.6, dot);
    // Back bubble arc
    canvas.drawArc(const Rect.fromLTWH(16, 14, 22, 16), -0.6, 2.5, false, paint);
    // 3 small rays top-right
    canvas.drawLine(const Offset(32, 8), const Offset(36, 4), paint);
    canvas.drawLine(const Offset(35, 13), const Offset(40, 12), paint);
    canvas.drawLine(const Offset(28, 6), const Offset(29, 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeartRaysIconPainter extends CustomPainter {
  const _HeartRaysIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NB.deepBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final heart = Path()
      ..moveTo(18, 33)
      ..cubicTo(6, 25, 4, 13, 11, 10)
      ..cubicTo(15, 8, 18, 12, 18, 15)
      ..cubicTo(19, 10, 23, 7, 27, 10)
      ..cubicTo(33, 14, 29, 25, 18, 33);
    canvas.drawPath(heart, paint);

    // 3 rays on right
    canvas.drawLine(const Offset(32, 10), const Offset(36, 6), paint);
    canvas.drawLine(const Offset(34, 16), const Offset(39, 16), paint);
    canvas.drawLine(const Offset(32, 22), const Offset(36, 25), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

