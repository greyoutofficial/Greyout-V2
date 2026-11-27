/// Mirrors: com.greyout.app.models.Request
/// Used during the verification/signup flow before user becomes a full User.
class RequestModel {
  String? collegeName;
  String? documentUrl;
  String? email;
  String? name;
  String? password;
  String? verificationStatus;
  String? anonymousName;
  String? profileImage;
  List<String>? interests;

  RequestModel({
    this.collegeName,
    this.documentUrl,
    this.email,
    this.name,
    this.password,
    this.verificationStatus,
    this.anonymousName,
    this.profileImage,
    this.interests,
  });

  factory RequestModel.fromJson(Map<dynamic, dynamic> json) {
    return RequestModel(
      // Note: Firebase keys use "college name" with a space (PropertyName annotation in Kotlin)
      collegeName: json['college name'] as String?,
      documentUrl: json['documenturl'] as String?,
      email: json['email'] as String?,
      name: json['name'] as String?,
      password: json['password'] as String?,
      verificationStatus: json['verification status'] as String?,
      anonymousName: json['anonymousName'] as String?,
      profileImage: json['profileImage'] as String?,
      interests: (json['interests'] as List<dynamic>?)?.cast<String>(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'college name': collegeName,
      'documenturl': documentUrl,
      'email': email,
      'name': name,
      'password': password,
      'verification status': verificationStatus,
      'anonymousName': anonymousName,
      'profileImage': profileImage,
      'interests': interests,
    };
  }
}
