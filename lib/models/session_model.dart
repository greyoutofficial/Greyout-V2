/// Mirrors: com.greyout.app.models.Session
///
/// Session States:
/// - created: Initial state when session is created (connection request accepted)
/// - start: Session begins, users can exchange messages
/// - resume: Session resumes from pause
/// - paused: One user quit, session paused (can resume if user returns)
/// - ended: Both users quit or session was explicitly ended
class SessionModel {
  String? sessionId;
  int? endTime;
  List<String>? members;
  Map<String, String>? membersToCharacterMap;
  int? sessionDuration;
  int? sessionStartTime;
  String? category;
  bool isActive;
  String? sessionState; // created | start | resume | paused | ended
  String? sessionInitiatorId;
  String? sessionInitiatorAnonymousName;
  String? receiverId;
  String? receiverAnonymousName;
  int? stateTimestamp;
  Map<String, bool>? usersInChat;
  Map<String, int>? lastLeftAt;
  String? whoWantsToConnect;
  String? restartRequestMessage;
  bool isConnectionRequest;

  SessionModel({
    this.sessionId,
    this.endTime,
    this.members,
    this.membersToCharacterMap,
    this.sessionDuration,
    this.sessionStartTime,
    this.category,
    this.isActive = true,
    this.sessionState = 'created',
    this.sessionInitiatorId,
    this.sessionInitiatorAnonymousName,
    this.receiverId,
    this.receiverAnonymousName,
    this.stateTimestamp,
    this.usersInChat,
    this.lastLeftAt,
    this.whoWantsToConnect,
    this.restartRequestMessage,
    this.isConnectionRequest = false,
  });

  factory SessionModel.fromJson(Map<dynamic, dynamic> json) {
    // Parse members list
    List<String>? members;
    if (json['members'] != null) {
      members = (json['members'] as List<dynamic>).cast<String>();
    }

    // Parse membersToCharacterMap
    Map<String, String>? nameMap;
    if (json['membersToCharacterMap'] != null) {
      nameMap = Map<String, String>.from(json['membersToCharacterMap'] as Map);
    }

    // Parse usersInChat
    Map<String, bool>? usersInChat;
    if (json['usersInChat'] != null) {
      usersInChat = Map<String, bool>.from(json['usersInChat'] as Map);
    }

    Map<String, int>? lastLeftAt;
    if (json['lastLeftAt'] != null) {
      final rawMap = Map<dynamic, dynamic>.from(json['lastLeftAt'] as Map);
      lastLeftAt = rawMap.map(
        (key, value) => MapEntry(key.toString(), (value as num).toInt()),
      );
    }

    return SessionModel(
      sessionId: json['sessionId'] as String?,
      endTime: (json['endTime'] as num?)?.toInt(),
      members: members,
      membersToCharacterMap: nameMap,
      sessionDuration: (json['sessionDuration'] as num?)?.toInt(),
      sessionStartTime: (json['sessionStartTime'] as num?)?.toInt(),
      category: json['category'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      sessionState: json['sessionState'] as String? ?? 'created',
      sessionInitiatorId: json['sessionInitiatorId'] as String?,
      sessionInitiatorAnonymousName:
          json['sessionInitiatorAnonymousName'] as String?,
      receiverId: json['receiverId'] as String?,
      receiverAnonymousName: json['receiverAnonymousName'] as String?,
      stateTimestamp: (json['stateTimestamp'] as num?)?.toInt(),
      usersInChat: usersInChat,
      lastLeftAt: lastLeftAt,
      whoWantsToConnect: json['whoWantsToConnect'] as String?,
      restartRequestMessage: json['restartRequestMessage'] as String?,
      isConnectionRequest: json['isConnectionRequest'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'endTime': endTime,
      'members': members,
      'membersToCharacterMap': membersToCharacterMap,
      'sessionDuration': sessionDuration,
      'sessionStartTime': sessionStartTime,
      'category': category,
      'isActive': isActive,
      'sessionState': sessionState,
      'sessionInitiatorId': sessionInitiatorId,
      'sessionInitiatorAnonymousName': sessionInitiatorAnonymousName,
      'receiverId': receiverId,
      'receiverAnonymousName': receiverAnonymousName,
      'stateTimestamp': stateTimestamp,
      'usersInChat': usersInChat,
      'lastLeftAt': lastLeftAt,
      'whoWantsToConnect': whoWantsToConnect,
      'restartRequestMessage': restartRequestMessage,
      'isConnectionRequest': isConnectionRequest,
    };
  }

  /// Get the peer's anonymous name given the current user's ID
  String? getPeerName(String myUserId) {
    if (membersToCharacterMap != null) {
      for (final entry in membersToCharacterMap!.entries) {
        if (entry.key != myUserId) return entry.value;
      }
    }

    if (myUserId == sessionInitiatorId) {
      return receiverAnonymousName;
    }
    if (myUserId == receiverId) {
      return sessionInitiatorAnonymousName;
    }
    return null;
  }

  /// Get the current user's anonymous name from the session data
  String? getMyName(String myUserId) {
    if (membersToCharacterMap != null && membersToCharacterMap!.containsKey(myUserId)) {
      return membersToCharacterMap![myUserId];
    }
    if (myUserId == sessionInitiatorId) {
      return sessionInitiatorAnonymousName;
    }
    if (myUserId == receiverId) {
      return receiverAnonymousName;
    }
    return null;
  }

  /// Get the peer's user ID given the current user's ID
  String? getPeerId(String myUserId) {
    if (members == null) return null;
    for (final member in members!) {
      if (member != myUserId) return member;
    }
    return null;
  }
}
