import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase_options.dart';
import '../models/notification_model.dart';
import '../router.dart';
import 'in_app_banner_service.dart';

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// NOTIFICATION SERVICE
//
// This service handles:
//  1. FCM token management â€” saves token to RTDB for push notifications
//  2. Push notification receiving â€” foreground, background, terminated
//  3. Local notification display â€” shows notifications in system tray
//  4. Notification storage in Firebase RTDB â€” for in-app notification list
//
// Push notifications are SENT by the notification_server (Railway/Render).
// This service only RECEIVES them on the client side.
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  /// Tracks the chat session the user is currently viewing.
  /// When non-null, notifications for this sessionId are suppressed.
  static String? activeChatSessionId;

  final FirebaseDatabase _db = FirebaseDatabase.instance;

  // Global navigator key for deep-link navigation from notifications
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  // Flutter Local Notifications plugin instance
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DatabaseEvent>? _rtdbNotifSub;
  StreamSubscription<DatabaseEvent>? _rtdbUserNotifSub;
  StreamSubscription<DatabaseEvent>? _fallbackRtdbNotifSub;
  StreamSubscription<DatabaseEvent>? _globalNotifSub;
  StreamSubscription<DatabaseEvent>? _connectReqNotifSub;
  final Set<String> _shownNotifIds = {};
  final Set<String> _nestedNotifIds = {};
  final Map<String, int> _recentNotifSignatures = {};
  int _rtdbListenStartTime = 0;
  bool _channelsEnsured = false;
  String? _activeListenerUid;

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // INITIALIZATION
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Call from main.dart after Firebase.initializeApp()
  Future<void> init() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    // Initialize local notifications plugin
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTapped,
    );

    // Create notification channel for Android
    const androidChannel = AndroidNotificationChannel(
      'amygz_channel_v2',
      'Amygz Notifications',
      description: 'Notifications from Amygz',
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // â”€â”€ FCM Setup â”€â”€
    final messaging = FirebaseMessaging.instance;

    // Request permission (iOS/Android 13+)
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    // Explicit Android 13+ notification permission
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    // Get and save FCM token
    final token = await messaging.getToken();
    if (token != null) {
      await _saveFcmToken(token);
    }

    // Listen for token refresh
    messaging.onTokenRefresh.listen(_saveFcmToken);

    // Subscribe to global 'all' topic for admin broadcasts
    messaging.subscribeToTopic('all').catchError((_) {});

    // Allow foreground notifications to display as popups on Android
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true, badge: true, sound: true,
    );

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification tap when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Handle notification tap when app was terminated (cold start)
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    _startRtdbNotificationListener();
  }

  void _startRtdbNotificationListener() {
    _ensureAndroidChannels();
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        _cancelRtdbListeners();
        return;
      }
      syncFcmToken();
      _attachRtdbNotificationsForUser(user.uid);
    });

    final current = FirebaseAuth.instance.currentUser;
    if (current != null) {
      syncFcmToken();
      _attachRtdbNotificationsForUser(current.uid);
    }
  }

  Future<void> _ensureAndroidChannels() async {
    if (_channelsEnsured) return;
    _channelsEnsured = true;
    try {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return;

      const channels = [
        AndroidNotificationChannel(
          'amygz_channel_v2',
          'Amygz Notifications',
          description: 'Notifications from Amygz',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
        AndroidNotificationChannel(
          'amygz_channel',
          'Amygz General Notifications',
          description: 'General push notifications from Amygz',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      ];
      for (final ch in channels) {
        await androidPlugin.createNotificationChannel(ch);
      }
    } catch (_) {}
  }

  void _cancelRtdbListeners() {
    _activeListenerUid = null;
    _rtdbNotifSub?.cancel();
    _rtdbNotifSub = null;
    _rtdbUserNotifSub?.cancel();
    _rtdbUserNotifSub = null;
    _fallbackRtdbNotifSub?.cancel();
    _fallbackRtdbNotifSub = null;
    _globalNotifSub?.cancel();
    _globalNotifSub = null;
    _connectReqNotifSub?.cancel();
    _connectReqNotifSub = null;
  }

  Future<void> syncFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await saveFcmToken(token);
      }
    } catch (_) {
      // Ignore FCM token sync failures.
    }
  }

  Future<void> _attachRtdbNotificationsForUser(String uid) async {
    if (_activeListenerUid == uid && _rtdbNotifSub != null) return;
    _cancelRtdbListeners();
    _activeListenerUid = uid;
    _rtdbListenStartTime = DateTime.now().millisecondsSinceEpoch;
    _shownNotifIds.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('shown_notif_ids_$uid') ?? const [];
      _shownNotifIds.addAll(saved);
    } catch (_) {}

    if (_activeListenerUid != uid ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }

    // 1. Flat Notifications node queried by intendedFor (with fallback on unindexed DB rules).
    _rtdbNotifSub = _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(uid)
        .onChildAdded
        .listen(
      (event) {
        final key = event.snapshot.key;
        final val = event.snapshot.value;
        if (key == null || val is! Map) return;
        _handleRtdbNotificationEntry(uid, key, val);
      },
      onError: (err) {
        debugPrint('[NotifService] Indexed Notifications query warning: $err');
        _attachFallbackFlatNotifications(uid);
      },
    );

    // 2. Per-user nested Notifications/$uid (used for connect requests/rejections).
    _rtdbUserNotifSub = _db.ref('Notifications').child(uid).onChildAdded.listen(
      (event) {
        final key = event.snapshot.key;
        final val = event.snapshot.value;
        if (key == null || val is! Map) return;
        _nestedNotifIds.add(key);
        _handleRtdbNotificationEntry(uid, key, val);
      },
      onError: (_) {},
    );

    // 3. GlobalNotifications broadcasts (covers clock/batch edge cases).
    _globalNotifSub = _db
        .ref('GlobalNotifications')
        .limitToLast(10)
        .onChildAdded
        .listen(
      (event) {
        final key = event.snapshot.key;
        final val = event.snapshot.value;
        if (key == null || val is! Map) return;
        final map = Map<dynamic, dynamic>.from(val);
        final rawTs = map['timestamp'];
        int tsMs = 0;
        if (rawTs is num) {
          tsMs = rawTs.toInt();
        } else if (rawTs is String) {
          tsMs = DateTime.tryParse(rawTs)?.millisecondsSinceEpoch ?? 0;
        }
        _handleRtdbNotificationEntry(uid, 'global::$key', {
          'notificationId': 'global::$key',
          'type': 'broadcast',
          'title': map['title'] ?? 'Amygz',
          'body': map['body'] ?? '',
          'intendedFor': uid,
          'timestamp': tsMs,
          'isRead': false,
        });
      },
      onError: (_) {},
    );

    // 4. ConnectionRequests addressed to this user (guaranteed real-time alert).
    _connectReqNotifSub = _db
        .ref('ConnectionRequests')
        .orderByChild('receiverId')
        .equalTo(uid)
        .onChildAdded
        .listen(
      (event) {
        final key = event.snapshot.key;
        final val = event.snapshot.value;
        if (key == null || val is! Map) return;
        final map = Map<dynamic, dynamic>.from(val);
        if ((map['requestStatus']?.toString() ?? 'pending') != 'pending') return;
        final senderName =
            map['senderAnonymousName']?.toString() ?? 'Someone';
        _handleRtdbNotificationEntry(uid, 'req::$key', {
          'notificationId': 'req::$key',
          'type': 'connect_request',
          'title': 'New Connect Request',
          'body': '$senderName wants to connect with you!',
          'intendedFor': uid,
          'senderId': map['senderId'],
          'senderName': senderName,
          'requestId': key,
          'timestamp': map['timestamp'] ?? 0,
          'isRead': false,
        });
      },
      onError: (_) {},
    );
  }

  void _attachFallbackFlatNotifications(String uid) {
    if (_fallbackRtdbNotifSub != null) return;
    _fallbackRtdbNotifSub = _db
        .ref('Notifications')
        .limitToLast(60)
        .onChildAdded
        .listen((event) {
      final key = event.snapshot.key;
      final val = event.snapshot.value;
      if (key == null || val is! Map) return;
      final map = Map<dynamic, dynamic>.from(val);
      if (map['intendedFor']?.toString() != uid) return;
      _handleRtdbNotificationEntry(uid, key, map);
    }, onError: (_) {});
  }

  void _handleRtdbNotificationEntry(
    String uid,
    String key,
    Map<dynamic, dynamic> rawVal,
  ) {
    if (_shownNotifIds.contains(key)) return;

    try {
      final notif = NotificationModel.fromJson(
        Map<dynamic, dynamic>.from(rawVal),
      );
      notif.notificationId ??= key;

      // Allow up to 3 minutes of clock skew / reconnect lag before skipping old history.
      if (notif.timestamp > 0 && notif.timestamp < _rtdbListenStartTime - 180000) {
        _rememberRtdbNotif(uid, key, '', 0, persistOnly: true);
        return;
      }

      if (notif.sessionId != null && notif.sessionId == activeChatSessionId) {
        return;
      }

      // Deduplicate across FCM, flat Notifications, nested Notifications, GlobalNotifications & ConnectionRequests.
      final normTitle = notif.title.trim().toLowerCase();
      final normBody = notif.body.trim().toLowerCase();
      final sig = (notif.type == 'connect_request' && notif.requestId != null)
          ? 'req::${notif.requestId}'
          : '$normTitle::$normBody';
      final now = DateTime.now().millisecondsSinceEpoch;
      final lastSigTime = _recentNotifSignatures[sig];
      if (lastSigTime != null && (now - lastSigTime).abs() < 15000) {
        _rememberRtdbNotif(uid, key, sig, now, persistOnly: true);
        return;
      }
      _rememberRtdbNotif(uid, key, sig, now);

      _showLocalPayloadNotification(
        title: notif.title.isNotEmpty ? notif.title : 'Amygz',
        body: notif.body,
        data: {
          'type': notif.type,
          if (notif.sessionId != null) 'sessionId': notif.sessionId!,
          if (notif.requestId != null) 'requestId': notif.requestId!,
        },
      );

      if (notif.type != 'message') {
        InAppBannerService().showNotificationBanner(
          id: key,
          title: notif.title.isNotEmpty ? notif.title : 'Amygz',
          body: notif.body,
          sourceLabel: notif.type == 'broadcast'
              ? 'ADMIN'
              : (notif.type == 'connect_request' ? 'CONNECT' : 'ALERT'),
        );
      }
    } catch (_) {
      // Ignore malformed notification entries.
    }
  }

  void _rememberRtdbNotif(
    String uid,
    String id,
    String sig,
    int now, {
    bool persistOnly = false,
  }) {
    if (_shownNotifIds.length >= 250) {
      final keep = _shownNotifIds.skip(100).toList();
      _shownNotifIds
        ..clear()
        ..addAll(keep);
    }
    _shownNotifIds.add(id);

    if (!persistOnly && sig.isNotEmpty) {
      if (_recentNotifSignatures.length >= 100) {
        _recentNotifSignatures.clear();
      }
      _recentNotifSignatures[sig] = now;
    }

    SharedPreferences.getInstance().then((prefs) {
      prefs.setStringList('shown_notif_ids_$uid', _shownNotifIds.toList());
    }).catchError((_) {});
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // FCM TOKEN MANAGEMENT
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Save FCM token to user's Firebase node
  Future<void> saveFcmToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.ref('Users').child(uid).child('fcmToken').set(token);
    } catch (_) {
      // Ignore FCM token write failures.
    }
  }

  /// Internal token saver called by FCM listener
  Future<void> _saveFcmToken(String token) async {
    await saveFcmToken(token);
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // PUSH NOTIFICATION HANDLERS
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Handle foreground notification â€” show popup unless user is viewing that chat
  void _handleForegroundMessage(RemoteMessage message) {
    // Always save to RTDB for the in-app notification list
    _saveNotificationFromFcm(message);

    // Suppress popup if user is currently in this chat session
    final msgSessionId = message.data['sessionId']?.toString();
    if (msgSessionId != null && msgSessionId == activeChatSessionId) {
      return;
    }

    if (msgSessionId != null && msgSessionId.isNotEmpty) {
      final senderName = message.data['senderName']?.toString() ??
          message.notification?.title ??
          'Buddy';
      final messageBody = message.notification?.body ??
          message.data['messageBody']?.toString() ??
          'Sent a message';
      InAppBannerService().showFromFcm(
        sessionId: msgSessionId,
        senderName: senderName,
        messageBody: messageBody,
      );
    } else if (message.notification != null) {
      final title = message.notification?.title ?? 'Amygz';
      final body = message.notification?.body ?? '';
      InAppBannerService().showNotificationBanner(
        id: 'fcm_notif_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        body: body,
        sourceLabel: message.data['type'] == 'broadcast' ? 'ADMIN' : 'ALERT',
      );
    }

    final title = message.notification?.title ?? 'Amygz';
    final body = message.notification?.body ?? '';
    final sig = '$title::$body';
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastSigTime = _recentNotifSignatures[sig];
    if (lastSigTime != null && (now - lastSigTime).abs() < 8000) {
      return;
    }
    _recentNotifSignatures[sig] = now;

    _showLocalNotification(message);
  }

  /// Show a local notification popup from FCM
  void _showLocalNotification(RemoteMessage message) {
    final title = message.notification?.title ?? 'Amygz';
    final body = message.notification?.body ?? '';
    _showLocalPayloadNotification(
      title: title,
      body: body,
      data: message.data,
    );
  }

  /// Show a local notification popup on the phone
  void _showLocalPayloadNotification({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) {
    if (title.isEmpty && body.isEmpty) return;

    final payload = jsonEncode(data);
    _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'amygz_channel_v2',
          'Amygz Notifications',
          channelDescription: 'Notifications from Amygz',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: payload,
    );
  }

  /// Handle notification tap (background/terminated)
  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;
    final type = data['type'] ?? '';
    final sessionId = data['sessionId'];

    switch (type) {
      case 'message':
      case 'session_start':
        if (sessionId != null) {
          appRouter.push('/chat/$sessionId');
        }
        break;
      case 'connect_request':
      case 'connect_accepted':
        appRouter.push('/notifications');
        break;
      case 'verification_approved':
      case 'verification_rejected':
      case 'level_up':
        appRouter.push('/notifications');
        break;
      default:
        appRouter.push('/notifications');
    }
  }

  /// Handle local notification tap (when user taps on a foreground notification)
  void _onLocalNotificationTapped(NotificationResponse response) {
    if (response.payload == null) return;
    try {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      final type = data['type'] ?? '';
      final sessionId = data['sessionId'];

      switch (type) {
        case 'message':
          if (sessionId != null) {
            appRouter.push('/chat/$sessionId');
          }
          break;
        default:
          appRouter.push('/notifications');
      }
    } catch (_) {
      // Ignore malformed notification payload.
    }
  }

  /// Save FCM message as notification in RTDB
  Future<void> _saveNotificationFromFcm(RemoteMessage message) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final data = message.data;
    final notif = NotificationModel(
      type: data['type'] ?? 'message',
      title: message.notification?.title ?? '',
      body: message.notification?.body ?? '',
      senderId: data['senderId'],
      senderName: data['senderName'],
      intendedFor: uid,
      sessionId: data['sessionId'],
      requestId: data['requestId'],
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    await saveNotification(notif);
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // LOCAL NOTIFICATION STORAGE (Firebase RTDB)
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Save a notification to Firebase RTDB
  ///
  /// [notif.intendedFor] must already be set to the recipient's user id.
  Future<void> saveNotification(NotificationModel notif) async {
    final ref = _db.ref('Notifications').push();
    notif.notificationId = ref.key;
    await ref.set(notif.toJson());
  }

  /// Watch all notifications for a user (real-time, sorted latest-first).
  ///
  /// Merges flat `/Notifications` (`intendedFor == userId`) and legacy
  /// per-user `/Notifications/$userId` records, with unindexed fallback.
  Stream<List<NotificationModel>> watchNotifications(String userId) {
    final controller = StreamController<List<NotificationModel>>();
    final flatMap = <String, NotificationModel>{};
    final nestedMap = <String, NotificationModel>{};
    StreamSubscription<DatabaseEvent>? flatSub;
    StreamSubscription<DatabaseEvent>? fallbackSub;
    StreamSubscription<DatabaseEvent>? nestedSub;

    void emitMerged() {
      if (controller.isClosed) return;
      final merged = <String, NotificationModel>{};
      merged.addAll(nestedMap);
      merged.addAll(flatMap);
      final list = merged.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      controller.add(list);
    }

    void parseSnapshot(
      DataSnapshot snapshot,
      Map<String, NotificationModel> target, {
      bool filterByUid = false,
      bool isNested = false,
    }) {
      target.clear();
      if (!snapshot.exists || snapshot.value is! Map) {
        emitMerged();
        return;
      }
      final raw = Map<dynamic, dynamic>.from(snapshot.value as Map);
      for (final entry in raw.entries) {
        if (entry.value is! Map) continue;
        try {
          final map = Map<dynamic, dynamic>.from(entry.value as Map);
          if (filterByUid && map['intendedFor']?.toString() != userId) {
            continue;
          }
          final key = entry.key.toString();
          final notif = NotificationModel.fromJson(map);
          notif.notificationId ??= key;
          if (isNested) _nestedNotifIds.add(key);
          target[key] = notif;
        } catch (_) {}
      }
      emitMerged();
    }

    controller.onListen = () {
      flatSub = _db
          .ref('Notifications')
          .orderByChild('intendedFor')
          .equalTo(userId)
          .limitToLast(50)
          .onValue
          .listen(
        (event) => parseSnapshot(event.snapshot, flatMap),
        onError: (_) {
          fallbackSub ??= _db
              .ref('Notifications')
              .limitToLast(100)
              .onValue
              .listen(
            (event) => parseSnapshot(
              event.snapshot,
              flatMap,
              filterByUid: true,
            ),
            onError: (_) {},
          );
        },
      );

      nestedSub = _db.ref('Notifications').child(userId).onValue.listen(
        (event) => parseSnapshot(event.snapshot, nestedMap, isNested: true),
        onError: (_) {},
      );
    };

    controller.onCancel = () {
      flatSub?.cancel();
      fallbackSub?.cancel();
      nestedSub?.cancel();
    };

    return controller.stream;
  }

  /// Mark a notification as read
  Future<void> markAsRead(String notificationId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final flatRef = _db.ref('Notifications').child(notificationId);
    final flatSnap = await flatRef.get();
    if (flatSnap.exists && flatSnap.value is Map) {
      await flatRef.child('isRead').set(true);
      return;
    }
    if (uid != null) {
      final nestedRef = _db.ref('Notifications').child(uid).child(notificationId);
      final nestedSnap = await nestedRef.get();
      if (nestedSnap.exists && nestedSnap.value is Map) {
        await nestedRef.child('isRead').set(true);
      }
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead(String userId, {List<String>? notificationIds}) async {
    final updates = <String, dynamic>{};

    final flatSnap = await _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(userId)
        .get()
        .catchError((_) async => _db.ref('Notifications').limitToLast(100).get());
    if (flatSnap.exists && flatSnap.value is Map) {
      final map = Map<dynamic, dynamic>.from(flatSnap.value as Map);
      for (final entry in map.entries) {
        if (entry.value is! Map) continue;
        final m = Map<dynamic, dynamic>.from(entry.value as Map);
        if (m['intendedFor']?.toString() != userId) continue;
        final key = entry.key.toString();
        if (notificationIds == null || notificationIds.contains(key)) {
          updates['$key/isRead'] = true;
        }
      }
    }

    final nestedSnap = await _db.ref('Notifications').child(userId).get();
    if (nestedSnap.exists && nestedSnap.value is Map) {
      final map = Map<dynamic, dynamic>.from(nestedSnap.value as Map);
      for (final entry in map.entries) {
        if (entry.value is! Map) continue;
        final key = entry.key.toString();
        if (notificationIds == null || notificationIds.contains(key)) {
          updates['$userId/$key/isRead'] = true;
        }
      }
    }

    if (updates.isNotEmpty) {
      await _db.ref('Notifications').update(updates);
    }
  }

  /// Get unread count (one-shot)
  Future<int> getUnreadCount(String userId) async {
    int count = 0;
    try {
      final snapshot = await _db
          .ref('Notifications')
          .orderByChild('intendedFor')
          .equalTo(userId)
          .get();
      if (snapshot.exists && snapshot.value is Map) {
        final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
        for (final entry in map.values) {
          if (entry is Map && entry['isRead'] != true) count++;
        }
      }
    } catch (_) {}
    try {
      final nestedSnap = await _db.ref('Notifications').child(userId).get();
      if (nestedSnap.exists && nestedSnap.value is Map) {
        final map = Map<dynamic, dynamic>.from(nestedSnap.value as Map);
        for (final entry in map.values) {
          if (entry is Map && entry['isRead'] != true) count++;
        }
      }
    } catch (_) {}
    return count;
  }

  /// Watch unread count (real-time stream)
  Stream<int> watchUnreadCount(String userId) {
    return watchNotifications(userId).map(
      (list) => list.where((n) => !n.isRead).length,
    );
  }

  /// Delete a single notification
  Future<void> deleteNotification(String notificationId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final flatRef = _db.ref('Notifications').child(notificationId);
    final flatSnap = await flatRef.get();
    if (flatSnap.exists && flatSnap.value is Map) {
      await flatRef.remove();
    }
    if (uid != null && _nestedNotifIds.contains(notificationId)) {
      await _db.ref('Notifications').child(uid).child(notificationId).remove();
    } else if (uid != null) {
      final nestedRef = _db.ref('Notifications').child(uid).child(notificationId);
      final nestedSnap = await nestedRef.get();
      if (nestedSnap.exists) {
        await nestedRef.remove();
      }
    }
  }

  /// Clear all notifications
  Future<void> clearAll(String userId) async {
    final updates = <String, dynamic>{};
    try {
      final snapshot = await _db
          .ref('Notifications')
          .orderByChild('intendedFor')
          .equalTo(userId)
          .get();
      if (snapshot.exists && snapshot.value is Map) {
        final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
        for (final entry in map.entries) {
          if (entry.value is Map) {
            updates[entry.key.toString()] = null;
          }
        }
      }
    } catch (_) {}
    updates[userId] = null;
    if (updates.isNotEmpty) {
      await _db.ref('Notifications').update(updates);
    }
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// BACKGROUND MESSAGE HANDLER
//
// This MUST be a top-level function (not inside a class).
// Registered in main.dart via:
//   FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase inside the background isolate so plugins & RTDB work cleanly.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Already initialized in this isolate.
  }
}
