class GroupModel {
  String? groupName;
  String? collegeName;
  String? groupId;
  List<String>? members;
  int noOfMembers;
  String? profileImage;
  String? ownerId;
  Map<String, dynamic>? filters;

  GroupModel({
    this.groupName,
    this.collegeName,
    this.groupId,
    this.members,
    this.noOfMembers = 0,
    this.profileImage,
    this.ownerId,
    this.filters,
  });

  factory GroupModel.fromJson(Map<dynamic, dynamic> json, {String? key}) {
    int count = 0;
    final raw = json['noOfMembers'];
    if (raw is int) {
      count = raw;
    } else if (raw is String) {
      count = int.tryParse(raw) ?? 0;
    }

    return GroupModel(
      groupName: key ?? json['groupName'] as String?,
      collegeName: json['collegeName'] as String?,
      groupId: json['groupId'] as String?,
      members: (json['members'] as List<dynamic>?)?.cast<String>(),
      noOfMembers: count,
      profileImage: json['profileImage'] as String?,
      ownerId: json['ownerId'] as String?,
      filters: json['filters'] is Map
          ? Map<String, dynamic>.from(json['filters'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'collegeName': collegeName,
      'groupId': groupId,
      'groupName': groupName,
      'members': members,
      'noOfMembers': noOfMembers,
      'profileImage': profileImage,
      'ownerId': ownerId,
      'filters': filters,
    };
  }
}
