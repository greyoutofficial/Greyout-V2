/// Mirrors: com.greyout.app.models.SessionHistoryModel
class SessionHistoryModel {
  String? sessionId;
  String? sessionName;
  String? timestamp;
  String? peerName;
  bool active;
  String? whoWantsToConnect;
  String? sessionType; // "heart" or "ventout"
  String? sessionState; // "created" | "start" | "resume" | "paused" | "ended"
  String? receiverId;
  String? senderId;

  SessionHistoryModel({
    this.sessionId,
    this.sessionName,
    this.timestamp,
    this.peerName,
    this.active = false,
    this.whoWantsToConnect,
    this.sessionType,
    this.sessionState,
    this.receiverId,
    this.senderId,
  });

  factory SessionHistoryModel.fromJson(Map<dynamic, dynamic> json) {
    return SessionHistoryModel(
      sessionId: json['sessionId'] as String?,
      sessionName: json['sessionName'] as String?,
      timestamp: json['timestamp'] as String?,
      peerName: json['peerName'] as String?,
      active: json['active'] as bool? ?? false,
      whoWantsToConnect: json['whoWantsToConnect'] as String?,
      sessionType: json['sessionType'] as String?,
      sessionState: json['sessionState'] as String?,
      receiverId: json['receiverId'] as String?,
      senderId: json['senderId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'sessionName': sessionName,
      'timestamp': timestamp,
      'peerName': peerName,
      'active': active,
      'whoWantsToConnect': whoWantsToConnect,
      'sessionType': sessionType,
      'sessionState': sessionState,
      'receiverId': receiverId,
      'senderId': senderId,
    };
  }

  /// Get display text for session state - mirrors Android's getSessionStateDisplayText
  String get sessionStateDisplayText {
    if (sessionState == null) {
      return 'Connecting...';
    }

    switch (sessionState) {
      case 'created':
        return 'Connecting...';
      case 'start':
        return 'Connected';
      case 'resume':
        return 'Resumed';
      case 'paused':
        return 'Paused';
      case 'ended':
        return 'Ended';
      default:
        return 'Unknown';
    }
  }

  /// Check if session is in a state that allows reconnection
  bool get canReconnect {
    return sessionState == 'paused' || sessionState == 'ended' || !active;
  }

  /// Check if session is currently active (start, resume, or created states)
  bool get isSessionActive {
    return sessionState == 'start' ||
        sessionState == 'resume' ||
        sessionState == 'created' ||
        active;
  }
}
