/// Mirrors: com.greyout.app.models.SearchRequest
///
/// Represents a connection request between two users.
/// When user A sends request to user B:
/// - Stored in: ConnectionRequests/{memberPairKey}
/// - senderId = A, receiverId = B
/// - members = [A, B]
/// - memberPairKey = stable sorted key for A + B
/// - requestStatus = "pending" | "accepted" | "rejected"
class SearchRequestModel {
  String? requestId;
  String? memberPairKey;
  List<String>? members;
  String? senderId;
  String? senderAnonymousName;
  String? senderGender;
  String? receiverId;
  String? receiverAnonymousName;
  String? category;
  String? fragmentType; // "HEART" or "VENTOUT"
  bool isActive;
  int? timestamp;
  String? requestStatus; // "pending" | "accepted" | "rejected"
  String? sessionId;
  int? statusTimestamp;
  String? requestMessage;

  SearchRequestModel({
    this.requestId,
    this.memberPairKey,
    this.members,
    this.senderId,
    this.senderAnonymousName,
    this.senderGender,
    this.receiverId,
    this.receiverAnonymousName,
    this.category,
    this.fragmentType,
    this.isActive = true,
    this.timestamp,
    this.requestStatus,
    this.sessionId,
    this.statusTimestamp,
    this.requestMessage,
  });

  factory SearchRequestModel.fromJson(Map<dynamic, dynamic> json) {
    List<String>? members;
    if (json['members'] != null) {
      final rawMembers = json['members'];
      if (rawMembers is List) {
        members = rawMembers.map((member) => member.toString()).toList();
      } else if (rawMembers is Map) {
        members = rawMembers.values.map((member) => member.toString()).toList();
      }
    }

    return SearchRequestModel(
      requestId: json['requestId'] as String?,
      memberPairKey: json['memberPairKey'] as String?,
      members: members,
      senderId: json['senderId'] as String?,
      senderAnonymousName: json['senderAnonymousName'] as String?,
      senderGender: json['senderGender'] as String?,
      receiverId: json['receiverId'] as String?,
      receiverAnonymousName: json['receiverAnonymousName'] as String?,
      category: json['category'] as String?,
      fragmentType: json['fragmentType'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      timestamp: (json['timestamp'] as num?)?.toInt(),
      requestStatus: json['requestStatus'] as String?,
      sessionId: json['sessionId'] as String?,
      statusTimestamp: (json['statusTimestamp'] as num?)?.toInt(),
      requestMessage: json['requestMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'requestId': requestId,
      'memberPairKey': memberPairKey,
      'members': members,
      'senderId': senderId,
      'senderAnonymousName': senderAnonymousName,
      'senderGender': senderGender,
      'receiverId': receiverId,
      'receiverAnonymousName': receiverAnonymousName,
      'category': category,
      'fragmentType': fragmentType,
      'isActive': isActive,
      'timestamp': timestamp,
      'requestStatus': requestStatus,
      'sessionId': sessionId,
      'statusTimestamp': statusTimestamp,
      'requestMessage': requestMessage,
    };
  }
}
