/// Unified notification model for all in-app notification types.
///
/// Types:
///  - `connect_request`        — someone sent a connect request
///  - `connect_accepted`       — your connect request was accepted
///  - `message`                — new chat message received
///  - `verification_approved`  — account was verified
///  - `verification_rejected`  — account verification was rejected
class NotificationModel {
  String? notificationId;
  String type;           // connect_request | connect_accepted | message | verification_approved | verification_rejected | level_up | session_start | broadcast | custom
  String title;
  String body;
  String? senderId;
  String? senderName;
  String? intendedFor;
  String? sessionId;     // for message & accepted request deep-links
  String? requestId;     // for connect_request deep-links
  int timestamp;
  bool isRead;

  NotificationModel({
    this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    this.senderId,
    this.senderName,
    this.intendedFor,
    this.sessionId,
    this.requestId,
    required this.timestamp,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<dynamic, dynamic> json) {
    return NotificationModel(
      notificationId: json['notificationId'] as String?,
      type: json['type'] as String? ?? 'message',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      senderId: json['senderId'] as String?,
      senderName: json['senderName'] as String?,
      intendedFor: json['intendedFor'] as String?,
      sessionId: json['sessionId'] as String?,
      requestId: json['requestId'] as String?,
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationId': notificationId,
      'type': type,
      'title': title,
      'body': body,
      'senderId': senderId,
      'senderName': senderName,
      'intendedFor': intendedFor,
      'sessionId': sessionId,
      'requestId': requestId,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }

  /// Human-readable time ago string
  String get timeAgo {
    final now = DateTime.now().millisecondsSinceEpoch;
    final diff = now - timestamp;
    final seconds = diff ~/ 1000;
    final minutes = seconds ~/ 60;
    final hours = minutes ~/ 60;
    final days = hours ~/ 24;

    if (days > 0) return '${days}d ago';
    if (hours > 0) return '${hours}h ago';
    if (minutes > 0) return '${minutes}m ago';
    return 'Just now';
  }
}
