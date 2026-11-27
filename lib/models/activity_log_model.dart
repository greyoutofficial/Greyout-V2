class ActivityLogModel {
  String? id;
  String? userId;
  String? userDate; // Composite key for quick query: "userId_date"
  int? timeOfActivity; // Last updated timestamp
  String? dayOfActivity; // Date in YYYY-MM-DD
  int feed;
  int atrium;
  int ventout;
  int spaces;
  int groupChat;
  int datingChat;

  ActivityLogModel({
    this.id,
    this.userId,
    this.userDate,
    this.timeOfActivity,
    this.dayOfActivity,
    this.feed = 0,
    this.atrium = 0,
    this.ventout = 0,
    this.spaces = 0,
    this.groupChat = 0,
    this.datingChat = 0,
  });

  factory ActivityLogModel.fromJson(Map<dynamic, dynamic> json) {
    return ActivityLogModel(
      id: json['id'] as String?,
      userId: json['userId'] as String?,
      userDate: json['user_date'] as String?,
      timeOfActivity: json['timeOfActivity'] as int?,
      dayOfActivity: json['dayOfActivity'] as String?,
      feed: json['feed'] as int? ?? 0,
      atrium: json['atrium'] as int? ?? 0,
      ventout: json['ventout'] as int? ?? 0,
      spaces: json['spaces'] as int? ?? 0,
      groupChat: json['group_chat'] as int? ?? 0,
      datingChat: json['dating_chat'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'user_date': userDate,
      'timeOfActivity': timeOfActivity,
      'dayOfActivity': dayOfActivity,
      'feed': feed,
      'atrium': atrium,
      'ventout': ventout,
      'spaces': spaces,
      'group_chat': groupChat,
      'dating_chat': datingChat,
    };
  }
}
