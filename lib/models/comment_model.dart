/// Mirrors: com.greyout.app.models.Comment
class CommentModel {
  String? commentId;
  String? authorName;
  int? dateTime;
  String? groupId;
  String? postId;
  String? text;
  String? authorProfilePic;
  String? userId;

  CommentModel({
    this.commentId,
    this.authorName,
    this.dateTime,
    this.groupId,
    this.postId,
    this.text,
    this.authorProfilePic,
    this.userId,
  });

  factory CommentModel.fromJson(Map<dynamic, dynamic> json) {
    return CommentModel(
      commentId: (json['commentId'] ?? json['CommentId']) as String?,
      authorName: json['authorName'] as String?,
      dateTime: (json['dateTime'] as num?)?.toInt(),
      groupId: json['groupId'] as String?,
      postId: json['postId'] as String?,
      text: json['text'] as String?,
      authorProfilePic: json['authorProfilePic'] as String?,
      userId: json['userId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commentId': commentId,
      'authorName': authorName,
      'dateTime': dateTime,
      'groupId': groupId,
      'postId': postId,
      'text': text,
      'authorProfilePic': authorProfilePic,
      'userId': userId,
    };
  }
}
