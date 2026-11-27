/// Mirrors: com.greyout.app.models.Message
class MessageModel {
  String? messageId;
  String? messageString;
  String? receiverId;
  String? senderId;
  String? sessionId;
  int? time;
  String? replyToSender;
  String? replyToContent;

  MessageModel({
    this.messageId,
    this.messageString,
    this.receiverId,
    this.senderId,
    this.sessionId,
    this.time,
    this.replyToSender,
    this.replyToContent,
  });

  factory MessageModel.fromJson(Map<dynamic, dynamic> json) {
    return MessageModel(
      messageId: json['messageId'] as String?,
      messageString: json['messageString'] as String?,
      receiverId: json['receiverId'] as String?,
      senderId: json['senderId'] as String?,
      sessionId: json['sessionId'] as String?,
      time: (json['time'] as num?)?.toInt(),
      replyToSender: json['replyToSender'] as String?,
      replyToContent: json['replyToContent'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': messageId,
      'messageString': messageString,
      'receiverId': receiverId,
      'senderId': senderId,
      'sessionId': sessionId,
      'time': time,
      'replyToSender': replyToSender,
      'replyToContent': replyToContent,
    };
  }
}
