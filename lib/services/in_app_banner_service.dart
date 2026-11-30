import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/message_model.dart';
import '../models/session_model.dart';
import '../theme/nb_design_system.dart';
import '../utils/sound_utils.dart';
import 'guest_helper.dart';
import 'notification_service.dart';

class InAppBannerData {
  final String id;
  final String sessionId;
  final String route;
  final String senderName;
  final String messagePreview;
  final String sourceLabel; // 'ATRIUM' | 'VENT' | 'CHAT' | 'ADMIN'
  final Color accentColor;
  final int timestamp;

  const InAppBannerData({
    required this.id,
    required this.sessionId,
    required this.route,
    required this.senderName,
    required this.messagePreview,
    required this.sourceLabel,
    required this.accentColor,
    required this.timestamp,
  });
}

/// Listens in real time to incoming Vent & Atrium chat messages for the
/// signed-in user and drives the global in-app notification banner.
class InAppBannerService {
  static final InAppBannerService _instance = InAppBannerService._();
  factory InAppBannerService() => _instance;
  InAppBannerService._();

  final ValueNotifier<InAppBannerData?> currentBanner = ValueNotifier(null);

  final FirebaseDatabase _db = FirebaseDatabase.instance;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DatabaseEvent>? _blockedSub;
  StreamSubscription<DatabaseEvent>? _initAddedSub;
  StreamSubscription<DatabaseEvent>? _initChangedSub;
  StreamSubscription<DatabaseEvent>? _recvAddedSub;
  StreamSubscription<DatabaseEvent>? _recvChangedSub;

  final Map<String, StreamSubscription<DatabaseEvent>> _messageSubs = {};
  final Set<String> _blockedUserIds = {};
  final Set<String> _shownMessageKeys = {};
  final Map<String, _RecentFcmKey> _recentBannerBySession = {};

  String? _listeningUid;
  int _listenStartTime = 0;
  Timer? _dismissTimer;

  void startListening() {
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) {
        stopListening();
        return;
      }
      final isGuest = await GuestHelper.isGuest();
      if (isGuest) {
        stopListening();
        return;
      }
      if (_listeningUid == user.uid) return;
      _attachForUser(user.uid);
    });

    final current = FirebaseAuth.instance.currentUser;
    if (current != null) {
      GuestHelper.isGuest().then((isGuest) {
        if (!isGuest && _listeningUid != current.uid) {
          _attachForUser(current.uid);
        }
      });
    }
  }

  void _attachForUser(String uid) {
    _detachSessionListeners();
    _listeningUid = uid;
    _listenStartTime = DateTime.now().millisecondsSinceEpoch;

    _blockedSub = _db
        .ref('Users')
        .child(uid)
        .child('blockedUsers')
        .onValue
        .listen((event) {
      _blockedUserIds.clear();
      if (event.snapshot.exists && event.snapshot.value is Map) {
        final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        for (final entry in map.entries) {
          if (entry.value == true) {
            _blockedUserIds.add(entry.key.toString());
          }
        }
      }
    }, onError: (_) {});

    final initQuery =
        _db.ref('Sessions').orderByChild('sessionInitiatorId').equalTo(uid);
    final recvQuery =
        _db.ref('Sessions').orderByChild('receiverId').equalTo(uid);

    void onQueryError(Object err) {
      debugPrint('[InAppBanner] Sessions query warning ($err), falling back');
      _attachFallbackSessionsListener(uid);
    }

    _initAddedSub = initQuery.onChildAdded.listen(
      (e) => _handleSessionEvent(e, uid),
      onError: onQueryError,
    );
    _initChangedSub = initQuery.onChildChanged.listen(
      (e) => _handleSessionEvent(e, uid),
      onError: onQueryError,
    );
    _recvAddedSub = recvQuery.onChildAdded.listen(
      (e) => _handleSessionEvent(e, uid),
      onError: onQueryError,
    );
    _recvChangedSub = recvQuery.onChildChanged.listen(
      (e) => _handleSessionEvent(e, uid),
      onError: onQueryError,
    );
  }

  StreamSubscription<DatabaseEvent>? _fallbackSessionsSub;

  void _attachFallbackSessionsListener(String uid) {
    if (_fallbackSessionsSub != null) return;
    _fallbackSessionsSub = _db.ref('Sessions').onChildAdded.listen(
      (e) => _handleSessionEvent(e, uid),
      onError: (_) {},
    );
  }

  void _handleSessionEvent(DatabaseEvent event, String myUid) {
    if (!event.snapshot.exists || event.snapshot.value is! Map) return;
    try {
      final raw = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
      final session = SessionModel.fromJson(raw);
      final sessionId = session.sessionId ?? event.snapshot.key;
      if (sessionId == null || sessionId.isEmpty) return;

      // Ensure this session actually belongs to the signed-in user
      final isParticipant = session.sessionInitiatorId == myUid ||
          session.receiverId == myUid ||
          (session.members?.contains(myUid) ?? false);
      if (!isParticipant) return;

      // Only monitor Vent & Atrium 1-on-1 chats
      if (!sessionId.startsWith('vent_') && !sessionId.startsWith('heart_')) {
        return;
      }

      if (!session.isActive || session.sessionState == 'ended') {
        _messageSubs.remove(sessionId)?.cancel();
        return;
      }

      if (_messageSubs.containsKey(sessionId)) return;

      final messagesRef = _db
          .ref('Sessions')
          .child(sessionId)
          .child('messages')
          .orderByChild('time')
          .startAt(_listenStartTime);

      _messageSubs[sessionId] = messagesRef.onChildAdded.listen((msgEvent) {
        _handleIncomingMessage(msgEvent, session, sessionId, myUid);
      }, onError: (_) {});
    } catch (_) {}
  }

  void _handleIncomingMessage(
    DatabaseEvent event,
    SessionModel session,
    String sessionId,
    String myUid,
  ) {
    final msgKey = event.snapshot.key;
    final val = event.snapshot.value;
    if (msgKey == null || val is! Map) return;

    // Suppress if user is currently viewing this exact chat
    if (NotificationService.activeChatSessionId == sessionId) return;

    final msg = MessageModel.fromJson(Map<dynamic, dynamic>.from(val));
    final msgTime = msg.time ?? 0;
    if (msgTime > 0 && msgTime < _listenStartTime - 2000) return;

    // Determine my anonymous name & peer details
    final myAnonName = session.getMyName(myUid);
    final peerId = session.getPeerId(myUid);
    final peerName = session.getPeerName(myUid) ?? 'Anonymous';

    // Ignore messages sent by me (DatingChatScreen stores anonymousName in senderId)
    final rawSender = (msg.senderId ?? '').trim();
    if (rawSender.isEmpty) return;
    if (rawSender == myUid) return;
    if (myAnonName != null &&
        myAnonName.trim().isNotEmpty &&
        rawSender == myAnonName.trim()) {
      return;
    }

    if (peerId != null && _blockedUserIds.contains(peerId)) return;

    final dedupKey = '$sessionId::$msgKey';
    if (_shownMessageKeys.contains(dedupKey)) return;
    _rememberKey(dedupKey);

    final preview = formatMessagePreview(msg.messageString ?? '');
    final displaySender =
        peerName.trim().isNotEmpty ? peerName.trim() : rawSender;

    _showBanner(
      InAppBannerData(
        id: dedupKey,
        sessionId: sessionId,
        route: '/chat/$sessionId',
        senderName: displaySender,
        messagePreview: preview,
        sourceLabel: _sourceLabelFor(sessionId),
        accentColor: _accentFor(sessionId),
        timestamp: msgTime > 0 ? msgTime : DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  /// Called by [NotificationService] when a broadcast / system notification arrives.
  void showNotificationBanner({
    required String id,
    required String title,
    required String body,
    String sourceLabel = 'ADMIN',
    Color? accentColor,
    String route = '/notifications',
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _showBanner(
      InAppBannerData(
        id: id,
        sessionId: 'notif::$id',
        route: route,
        senderName: title.trim().isNotEmpty ? title.trim() : 'Amygz',
        messagePreview: body.trim().isNotEmpty ? body.trim() : 'New notification',
        sourceLabel: sourceLabel,
        accentColor: accentColor ?? NB.acidLime,
        timestamp: now,
      ),
    );
  }

  /// Called by [NotificationService] when an FCM foreground message arrives,
  /// deduplicated against the RTDB listener.
  void showFromFcm({
    required String sessionId,
    required String senderName,
    required String messageBody,
  }) {
    if (NotificationService.activeChatSessionId == sessionId) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final preview = formatMessagePreview(messageBody);
    final recent = _recentBannerBySession[sessionId];
    if (recent != null &&
        recent.preview == preview &&
        (now - recent.timestamp).abs() < 6000) {
      return;
    }

    _showBanner(
      InAppBannerData(
        id: 'fcm::$sessionId::$now',
        sessionId: sessionId,
        route: '/chat/$sessionId',
        senderName: senderName.trim().isNotEmpty ? senderName.trim() : 'Buddy',
        messagePreview: preview,
        sourceLabel: _sourceLabelFor(sessionId),
        accentColor: _accentFor(sessionId),
        timestamp: now,
      ),
    );
  }

  void _showBanner(InAppBannerData banner) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final recent = _recentBannerBySession[banner.sessionId];
    if (recent != null &&
        recent.preview == banner.messagePreview &&
        (now - recent.timestamp).abs() < 4000) {
      return;
    }
    _recentBannerBySession[banner.sessionId] =
        _RecentFcmKey(banner.messagePreview, now);

    _dismissTimer?.cancel();
    currentBanner.value = banner;
    HapticFeedback.lightImpact();

    _dismissTimer = Timer(const Duration(milliseconds: 4500), () {
      if (currentBanner.value?.id == banner.id) {
        currentBanner.value = null;
      }
    });
  }

  void dismiss() {
    _dismissTimer?.cancel();
    currentBanner.value = null;
  }

  void _rememberKey(String key) {
    if (_shownMessageKeys.length >= 250) {
      _shownMessageKeys.clear();
    }
    _shownMessageKeys.add(key);
  }

  void _detachSessionListeners() {
    _blockedSub?.cancel();
    _blockedSub = null;
    _initAddedSub?.cancel();
    _initAddedSub = null;
    _initChangedSub?.cancel();
    _initChangedSub = null;
    _recvAddedSub?.cancel();
    _recvAddedSub = null;
    _recvChangedSub?.cancel();
    _recvChangedSub = null;
    _fallbackSessionsSub?.cancel();
    _fallbackSessionsSub = null;
    for (final sub in _messageSubs.values) {
      sub.cancel();
    }
    _messageSubs.clear();
    _blockedUserIds.clear();
    _listeningUid = null;
  }

  void stopListening() {
    _detachSessionListeners();
    dismiss();
  }

  static String _sourceLabelFor(String sessionId) {
    if (sessionId.startsWith('heart_')) return 'ATRIUM';
    if (sessionId.startsWith('vent_')) return 'VENT';
    return 'CHAT';
  }

  static Color _accentFor(String sessionId) {
    if (sessionId.startsWith('heart_')) return NB.hotPink;
    if (sessionId.startsWith('vent_')) return NB.mintGreen;
    return NB.electricPurple;
  }

  static String formatMessagePreview(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Sent a message';
    final lower = text.toLowerCase();
    if (SoundUtils.isAudioPath(text)) {
      return '🎵 Sent a voice/sound clip';
    }
    if (text.startsWith('http') &&
        (lower.contains('.gif') ||
            lower.contains('giphy.com') ||
            lower.contains('tenor.com'))) {
      return '🎞️ Sent a GIF';
    }
    if (text.startsWith('http') &&
        (lower.contains('cloudinary.com') ||
            lower.contains('.png') ||
            lower.contains('.jpg') ||
            lower.contains('.jpeg') ||
            lower.contains('.webp'))) {
      return '📷 Sent an image';
    }
    if (text.startsWith('[POST_SHARE]')) {
      return '📌 Shared a post';
    }
    if (text.startsWith('assets/')) {
      return '✨ Sent a sticker';
    }
    return text;
  }
}

class _RecentFcmKey {
  final String preview;
  final int timestamp;
  const _RecentFcmKey(this.preview, this.timestamp);
}
