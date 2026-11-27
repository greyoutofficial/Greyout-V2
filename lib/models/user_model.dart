import 'behaviour_rating_model.dart';

/// Mirrors: com.greyout.app.models.User
class UserModel {
  String? userId;
  String? email;
  bool isEmailVerified;
  String? authenticationDocuments;
  String? displayName;
  String? groupId;
  bool isBanned;
  int? bannedUntil;
  String? banReason;
  List<String>? posts;
  String? profileImage;
  String verificationStatus;
  String? anonymousName;
  String? bio;
  String? collegeName;
  String? collegeId;
  List<String>? interests;
  List<String>? tags;
  String? gender;
  int? age;
  String? batchYear;
  String? currentYear;
  bool isActive;
  int? lastSeen;
  List<String> earnedRewards;
  int xp;
  String? fcmToken;
  Map<dynamic, dynamic>? atriumSurvey;
  BehaviourRatingModel? behaviourRating;
  String? atriumStatus;
  Map<dynamic, dynamic>? atriumQueue;

  UserModel({
    this.userId,
    this.email,
    this.isEmailVerified = false,
    this.authenticationDocuments,
    this.displayName,
    this.groupId,
    this.isBanned = false,
    this.bannedUntil,
    this.banReason,
    this.posts,
    this.profileImage,
    this.verificationStatus = 'pending',
    this.anonymousName,
    this.bio,
    this.collegeName,
    this.collegeId,
    this.interests,
    this.tags,
    this.gender,
    this.age,
    this.batchYear,
    this.currentYear,
    this.isActive = false,
    this.lastSeen,
    this.earnedRewards = const [],
    this.xp = 0,
    this.fcmToken,
    this.atriumSurvey,
    this.behaviourRating,
    this.atriumStatus,
    this.atriumQueue,
  });

  factory UserModel.fromJson(Map<dynamic, dynamic> json) {
    return UserModel(
      userId: json['userId'] as String?,
      email: json['email'] as String?,
      isEmailVerified: json['isEmailVerified'] as bool? ?? false,
      authenticationDocuments: json['authenticationDocuments'] as String?,
      displayName: json['displayName'] as String?,
      groupId: json['groupId'] as String?,
      isBanned: (json['isBanned'] as bool? ?? false) || (json['banned'] as bool? ?? false),
      bannedUntil: json['bannedUntil'] is int
          ? json['bannedUntil'] as int
          : int.tryParse(json['bannedUntil']?.toString() ?? ''),
      banReason: json['banReason'] as String?,
      posts: (json['posts'] as List<dynamic>?)?.cast<String>(),
      profileImage: json['profileImage'] as String?,
      verificationStatus: json['verificationStatus'] as String? ?? 'pending',
      anonymousName: json['anonymousName'] as String?,
      bio: json['bio'] as String?,
      collegeName: json['collegeName'] as String?,
      collegeId: json['collegeId'] as String?,
      interests: (json['interests'] as List<dynamic>?)?.cast<String>(),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>(),
      gender: json['gender'] as String?,
      age: json['age'] is int
          ? json['age'] as int
          : int.tryParse(json['age']?.toString() ?? ''),
      batchYear: json['batchYear'] as String?,
      currentYear: json['currentYear'] as String?,
      isActive: json['isActive'] as bool? ?? false,
      lastSeen: json['lastSeen'] is int
          ? json['lastSeen'] as int
          : int.tryParse(json['lastSeen']?.toString() ?? ''),
      earnedRewards:
          (json['earnedRewards'] as List<dynamic>?)?.cast<String>() ?? [],
      xp: json['xp'] as int? ?? 0,
      fcmToken: json['fcmToken'] as String?,
      atriumSurvey:
          json['atriumSurvey'] is Map ? json['atriumSurvey'] as Map : null,
      behaviourRating: json['behaviourRating'] != null
          ? BehaviourRatingModel.fromJson(json['behaviourRating'])
          : null,
      atriumStatus: json['atriumStatus'] as String?,
      atriumQueue:
          json['atriumQueue'] is Map ? json['atriumQueue'] as Map : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'email': email,
      'isEmailVerified': isEmailVerified,
      'authenticationDocuments': authenticationDocuments,
      'displayName': displayName,
      'groupId': groupId,
      'isBanned': isBanned,
      if (bannedUntil != null) 'bannedUntil': bannedUntil,
      if (banReason != null) 'banReason': banReason,
      'posts': posts,
      'profileImage': profileImage,
      'verificationStatus': verificationStatus,
      'anonymousName': anonymousName,
      'bio': bio,
      'collegeName': collegeName,
      'collegeId': collegeId,
      'interests': interests,
      'tags': tags,
      'gender': gender,
      if (age != null) 'age': age,
      'batchYear': batchYear,
      'currentYear': currentYear,
      'isActive': isActive,
      if (lastSeen != null) 'lastSeen': lastSeen,
      'earnedRewards': earnedRewards,
      'xp': xp,
      'fcmToken': fcmToken,
      if (atriumSurvey != null) 'atriumSurvey': atriumSurvey,
      if (behaviourRating != null) 'behaviourRating': behaviourRating!.toJson(),
      if (atriumStatus != null) 'atriumStatus': atriumStatus,
      if (atriumQueue != null) 'atriumQueue': atriumQueue,
    };
  }

  /// Whether user is actively banned (accounting for temporary ban expiration)
  bool get isCurrentlyBanned {
    if (!isBanned) return false;
    if (bannedUntil != null && bannedUntil! > 0) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now >= bannedUntil!) {
        return false; // Ban expired
      }
    }
    return true;
  }

  /// Descriptive message for why and until when the user is banned
  String get banMessage {
    if (!isBanned) return '';
    final reason = banReason ?? 'Violation of community guidelines';
    if (bannedUntil == null || bannedUntil! <= 0) {
      return 'Your account has been permanently suspended by administration.\nReason: $reason';
    }
    final expiry = DateTime.fromMillisecondsSinceEpoch(bannedUntil!);
    return 'Your account is suspended until ${expiry.toLocal().toString().split('.').first}.\nReason: $reason';
  }
}
