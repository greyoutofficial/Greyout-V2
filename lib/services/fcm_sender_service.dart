import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// FCM SENDER SERVICE
//
// HTTP client that communicates with the Amygz Notification Server.
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

class FcmSenderService {
  static final FcmSenderService _instance = FcmSenderService._();
  factory FcmSenderService() => _instance;
  FcmSenderService._();

  /// Base URL of the notification server
  static const String _baseUrl = 'https://amygz-flutter-wh9y.onrender.com';

  /// API key shared between the Flutter app and the notification server.
  static const String _apiKey =
      'eaf27cd91933987bae297b3275859237d3cb062237b4466026147be0227d12be';

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // PRIVATE HELPERS
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Common headers for all API requests (includes Firebase ID token when signed in)
  Future<Map<String, String>> _buildHeaders() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'x-api-key': _apiKey,
    };
    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken != null && idToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $idToken';
      }
    } catch (_) {}
    return headers;
  }

  /// POST to the notification server. Fails silently.
  Future<void> _post(String endpoint, Map<String, dynamic> body) async {
    try {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;

      // Logic: Do not send targeted notification to self (Sender same as Receiver)
      // We check all potential target fields
      final String? senderId = body['senderId']?.toString() ?? currentUid;
      final String? receiverId = body['receiverId']?.toString() ?? body['userId']?.toString() ?? body['intendedFor']?.toString();
      
      if (senderId != null && receiverId != null && senderId == receiverId) {
        return;
      }

      final uri = Uri.parse('$_baseUrl$endpoint');
      final encodedBody = jsonEncode(body);
      final headers = await _buildHeaders();

      http.Response response;
      try {
        // Render free tier can take 25-45s on cold start.
        response = await http
            .post(uri, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 45));
      } on Exception {
        // Retry once after wake-up delay.
        response = await http
            .post(uri, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 30));
      }

      if (response.statusCode != 200) {
        debugPrint(
          '[FcmSender] $endpoint failed (${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[FcmSender] $endpoint error: $e');
    }
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // PUBLIC API
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Send a push notification for a new chat message.
  Future<void> sendMessageNotification({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String sessionId,
    String? messageBody,
  }) async {
    // Skip notification if either user has blocked the other
    try {
      final db = FirebaseDatabase.instance;
      final blockedBySender = await db.ref('Users').child(senderId).child('blockedUsers').child(receiverId).get();
      final blockedByReceiver = await db.ref('Users').child(receiverId).child('blockedUsers').child(senderId).get();
      if (blockedBySender.exists && blockedBySender.value == true) {
        return;
      }
      if (blockedByReceiver.exists && blockedByReceiver.value == true) {
        return;
      }
    } catch (_) {}

    await _post('/api/notify/message', {
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'sessionId': sessionId,
      'messageBody': messageBody ?? 'Sent a message',
    });
  }

  /// Send a push notification for a new connect request.
  Future<void> sendConnectRequestNotification({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String requestId,
  }) async {
    await _post('/api/notify/connect', {
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'requestId': requestId,
    });
  }

  Future<void> sendConnectAcceptedNotification({
    required String originalSenderId,
    required String receiverId,
    required String receiverName,
    String? sessionId,
  }) async {
    await _post('/api/notify/accepted', {
      'senderId': originalSenderId,
      'receiverName': receiverName,
      'receiverId': receiverId,
      'sessionId': sessionId ?? '',
    });
  }

  Future<void> sendVerificationNotification({
    required String userId,
    required String status,
  }) async {
    await _post('/api/notify/verification', {
      'userId': userId,
      'status': status,
    });
  }

  Future<void> sendLevelUpNotification({
    required String userId,
    required String newRank,
    String? oldRank,
  }) async {
    await _post('/api/notify/levelup', {
      'userId': userId,
      'newRank': newRank,
      'oldRank': ?oldRank,
    });
  }

  Future<void> sendSessionStartNotification({
    required String userId,
    required String partnerName,
    required String sessionId,
  }) async {
    await _post('/api/notify/session-start', {
      'userId': userId,
      'partnerName': partnerName,
      'sessionId': sessionId,
    });
  }

  Future<void> sendCustomNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    await _post('/api/notify/custom', {
      'userId': userId,
      'title': title,
      'body': body,
      'data': ?data,
    });
  }

  Future<void> sendGroupNotification({
    required String groupId,
    required String title,
    required String body,
    List<String>? excludeUserIds,
    Map<String, dynamic>? data,
  }) async {
    await _post('/api/notify/group', {
      'groupId': groupId,
      'title': title,
      'body': body,
      'excludeUserIds': ?excludeUserIds,
      'data': ?data,
    });
  }

  /// Broadcast a notification to ALL users.
  Future<void> sendBroadcastNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    // Note: Server-side logic handles exclusion of the broadcaster's own FCM token.
    await _post('/api/notify/broadcast', {
      'title': title,
      'body': body,
      'data': ?data,
    });
  }
}
