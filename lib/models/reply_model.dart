/// Mirrors: com.greyout.app.models.Reply
class ReplyModel {
  String? replyId;
  String? authorName;
  String? text;
  int? time;
  String? commentId;
  String? userId;
  String? authorProfilePic;
  String? parentReplyId;

  ReplyModel({
    this.replyId,
    this.authorName,
    this.text,
    this.time,
    this.commentId,
    this.userId,
    this.authorProfilePic,
    this.parentReplyId,
  });

  factory ReplyModel.fromJson(Map<dynamic, dynamic> json) {
    return ReplyModel(
      replyId: json['replyId'] as String?,
      authorName: json['authorName'] as String?,
      text: json['text'] as String?,
      time: (json['time'] as num?)?.toInt(),
      commentId: json['commentId'] as String?,
      userId: json['userId'] as String?,
      authorProfilePic: json['authorProfilePic'] as String?,
      parentReplyId: json['parentReplyId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'replyId': replyId,
      'authorName': authorName,
      'text': text,
      'time': time,
      'commentId': commentId,
      'userId': userId,
      'authorProfilePic': authorProfilePic,
      'parentReplyId': parentReplyId,
    };
  }
}
