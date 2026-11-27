import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';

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
    } catch (e) {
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
    final msgSessionId = message.data['sessionId'];
    if (msgSessionId != null && msgSessionId == activeChatSessionId) {
      return;
    }

    _showLocalNotification(message);
  }

  /// Show a local notification popup
  void _showLocalNotification(RemoteMessage message) {
    final title = message.notification?.title ?? 'Amygz';
    final body = message.notification?.body ?? '';
    if (title.isEmpty && body.isEmpty) return;

    final payload = jsonEncode(message.data);
    _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
      title,
      body,
      NotificationDetails(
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
          navigatorKey.currentState?.pushNamed('/chat/$sessionId');
        }
        break;
      case 'connect_request':
      case 'connect_accepted':
        navigatorKey.currentState?.pushNamed('/notifications');
        break;
      case 'verification_approved':
      case 'verification_rejected':
      case 'level_up':
        navigatorKey.currentState?.pushNamed('/notifications');
        break;
      default:
        navigatorKey.currentState?.pushNamed('/notifications');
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
            navigatorKey.currentState?.pushNamed('/chat/$sessionId');
          }
          break;
        default:
          navigatorKey.currentState?.pushNamed('/notifications');
      }
    } catch (e) {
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
  /// [userId] is matched against the `intendedFor` field in the Notification node.
  Stream<List<NotificationModel>> watchNotifications(String userId) {
    return _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(userId)
        .limitToLast(50)
        .onValue
        .map((event) {
      final list = <NotificationModel>[];
      if (event.snapshot.exists && event.snapshot.value != null) {
        final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        for (final entry in map.entries) {
          try {
            final notif = NotificationModel.fromJson(
                Map<dynamic, dynamic>.from(entry.value as Map));
            notif.notificationId ??= entry.key.toString();
            list.add(notif);
          } catch (_) {}
        }
      }
      // Sort latest first
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  /// Mark a notification as read
  Future<void> markAsRead(String notificationId) async {
    await _db
        .ref('Notifications')
        .child(notificationId)
        .child('isRead')
        .set(true);
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead(String userId, {List<String>? notificationIds}) async {
    if (notificationIds != null && notificationIds.isNotEmpty) {
      final updates = <String, dynamic>{};
      for (final id in notificationIds) {
        updates['$id/isRead'] = true;
      }
      await _db.ref('Notifications').update(updates);
      return;
    }

    final snapshot = await _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(userId)
        .get();
    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final updates = <String, dynamic>{};
      for (final key in map.keys) {
        updates['$key/isRead'] = true;
      }
      await _db.ref('Notifications').update(updates);
    }
  }

  /// Get unread count (one-shot)
  Future<int> getUnreadCount(String userId) async {
    final snapshot = await _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(userId)
        .get();
    if (!snapshot.exists || snapshot.value == null) return 0;
    final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
    int count = 0;
    for (final entry in map.values) {
      try {
        final m = Map<dynamic, dynamic>.from(entry as Map);
        if (m['isRead'] != true) count++;
      } catch (_) {}
    }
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
    await _db
        .ref('Notifications')
        .child(notificationId)
        .remove();
  }

  /// Clear all notifications
  Future<void> clearAll(String userId) async {
    final snapshot = await _db
        .ref('Notifications')
        .orderByChild('intendedFor')
        .equalTo(userId)
        .get();
    if (!snapshot.exists || snapshot.value == null) return;
    final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
    final updates = <String, dynamic>{};
    for (final key in map.keys) {
      updates[key.toString()] = null;
    }
    await _db.ref('Notifications').update(updates);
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
  // Firebase must be initialized in background isolate
  // Note: Firebase.initializeApp() is called here because background
  // handlers run in a separate isolate.
  // The notification is automatically displayed by the system.
  // No need to show a local notification here.
}
