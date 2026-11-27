/// Mirrors: com.greyout.app.models.Post
class PostModel {
  String? postId;
  String? senderId;
  int noOfLikes;
  List<String>? contentList;
  String? destinationGroupId;
  String? sourceGroupId;
  String? textContent;
  String? timeOfPublish;
  String? title;
  String? username;
  List<String>? tags;
  String? authorProfilePic;

  PostModel({
    this.postId,
    this.senderId,
    this.noOfLikes = 0,
    this.contentList,
    this.destinationGroupId,
    this.sourceGroupId,
    this.textContent,
    this.timeOfPublish,
    this.title,
    this.username,
    this.tags,
    this.authorProfilePic,
  });

  factory PostModel.fromJson(Map<dynamic, dynamic> json) {
    // Handle no_of_likes as both String and int (matching Android Any? type)
    int likes = 0;
    final rawLikes = json['no_of_likes'];
    if (rawLikes is int) {
      likes = rawLikes;
    } else if (rawLikes is String) {
      likes = int.tryParse(rawLikes) ?? 0;
    }

    return PostModel(
      postId: (json['postId'] ?? json['PostId']) as String?,
      senderId: (json['SenderId'] ?? json['senderId']) as String?,
      noOfLikes: likes,
      contentList: (json['contentList'] as List<dynamic>?)?.cast<String>(),
      destinationGroupId: json['destinationGroupId'] as String?,
      sourceGroupId: json['sourceGroupId'] as String?,
      textContent: json['textContent'] as String?,
      timeOfPublish: json['timeOfPublish'] as String?,
      title: json['title'] as String?,
      username: json['username'] as String?,
      tags: () {
        if (json['tags'] is List) {
          return (json['tags'] as List<dynamic>).cast<String>();
        } else if (json['tag'] is String && (json['tag'] as String).isNotEmpty) {
          return [json['tag'] as String];
        }
        return null;
      }(),
      authorProfilePic: json['authorProfilePic'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'postId': postId,
      'senderId': senderId,
      'no_of_likes': noOfLikes,
      'contentList': contentList,
      'destinationGroupId': destinationGroupId,
      'sourceGroupId': sourceGroupId,
      'textContent': textContent,
      'timeOfPublish': timeOfPublish,
      'title': title,
      'username': username,
      'tags': tags,
      'authorProfilePic': authorProfilePic,
    };
  }

  /// Check if the post has displayable content
  bool get hasContent =>
      (textContent != null && textContent!.trim().isNotEmpty) ||
      (contentList != null && contentList!.isNotEmpty);

  /// Dummy ID used for "See More" pagination button
  static const String seeMoreDummyId = '__SEE_MORE__';
  bool get isSeeMoreDummy => postId == seeMoreDummyId;
}
