class FcmTokenModel {
  String? fcmToken;
  String? anonymousName;
  String? userId;
  int? timestamp;

  FcmTokenModel({
    this.fcmToken,
    this.anonymousName,
    this.userId,
    this.timestamp,
  });

  factory FcmTokenModel.fromJson(Map<dynamic, dynamic> json) {
    return FcmTokenModel(
      fcmToken: json['fcmToken'] as String?,
      anonymousName: json['anonymousName'] as String?,
      userId: json['userId'] as String?,
      timestamp: (json['timestamp'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fcmToken': fcmToken,
      'anonymousName': anonymousName,
      'userId': userId,
      'timestamp': timestamp,
    };
  }
}
