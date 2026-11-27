import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

/// Mirrors: Firebase Auth logic from LoginFragment, SignupFragment, SplashActivity
class AuthService {
  FirebaseAuth? _auth;
  FirebaseDatabase? _db;
  GoogleSignIn? _googleSignIn;

  FirebaseAuth get _authInstance => _auth ??= FirebaseAuth.instance;
  FirebaseDatabase get _dbInstance => _db ??= FirebaseDatabase.instance;
  GoogleSignIn get _googleSignInInstance =>
      _googleSignIn ??= GoogleSignIn(
        scopes: const ['email', 'profile'],
      );

  AuthService({
    FirebaseAuth? auth,
    FirebaseDatabase? db,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth,
        _db = db,
        _googleSignIn = googleSignIn;

  User? get currentUser => _authInstance.currentUser;
  String? get currentUserId => _authInstance.currentUser?.uid;
  bool get isLoggedIn => _authInstance.currentUser != null;

  static const authRoute = '/auth';
  static const emailVerificationRoute = '/auth/email-verification';
  static const uploadDocumentRoute = '/upload-document';
  static const pendingVerificationRoute = '/pending-verification';
  static const createProfileRoute = '/auth/create-profile';

  String collegeIdFromName(String collegeName) {
    if (collegeName.trim().isEmpty) return '';
    return collegeName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  /// Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    UserCredential userCredential;

    if (kIsWeb) {
      // On Web, use FirebaseAuth signInWithPopup to route OAuth through Firebase's
      // authorized handler domain, avoiding origin_mismatch errors on localhost / dev ports.
      final googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.addScope('profile');
      userCredential = await _authInstance.signInWithPopup(googleProvider);
    } else {
      // Clear any prior cached session to ensure the Google account selector always appears
      try {
        await _googleSignInInstance.signOut();
      } catch (_) {}

      final GoogleSignInAccount? googleUser = await _googleSignInInstance.signIn();
      if (googleUser == null) {
        return null; // User cancelled
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      userCredential = await _authInstance.signInWithCredential(credential);
    }

    final user = userCredential.user;
    if (user != null) {
      // Check if user already exists in RTDB to preserve existing data
      final userSnapshot = await _dbInstance.ref('Users').child(user.uid).get();
      if (!userSnapshot.exists || userSnapshot.value == null) {
        // Create initial profile for new Google user (unverified by default; verification only needed for Atrium)
        await _dbInstance.ref('Users').child(user.uid).set({
          'userId': user.uid,
          'email': user.email,
          'isEmailVerified': true,
          'authenticationDocuments': null,
          'displayName': user.displayName ?? '',
          'groupId': null,
          'collegeName': null,
          'collegeId': null,
          'verificationStatus': 'unverified',
          'isBanned': false,
          'posts': [],
          'profileImage': user.photoURL,
          'anonymousName': null,
          'bio': '',
          'interests': [],
          'tags': [],
          'gender': null,
          'batchYear': null,
          'currentYear': null,
          'isActive': false,
          'earnedRewards': [],
          'xp': 0,
          'fcmToken': null,
          'atriumStatus': 'none',
          'behaviourRating': {
            'rating': 5.0,
            'reviewsCount': 0,
            'tags': {},
          },
          'createdAt': ServerValue.timestamp,
          'updatedAt': ServerValue.timestamp,
        });
      } else {
        // Existing user: ensure email verification flag and timestamp without overwriting any data
        await _dbInstance.ref('Users').child(user.uid).update({
          'isEmailVerified': true,
          'updatedAt': ServerValue.timestamp,
        });
      }
    }

    return userCredential;
  }

  /// Sign in with email & password
  Future<UserCredential> signIn(String email, String password) async {
    return await _authInstance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sign up â€” creates Firebase Auth user + initial record in Users node
  Future<String> signUp({
    required String name,
    required String email,
    required String password,
    String collegeName = '',
  }) async {
    final credential = await _authInstance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = credential.user!.uid;

    // Create initial record directly in Users node (unified approach)
    await _dbInstance.ref('Users').child(uid).set({
      'userId': uid,
      'email': email,
      'isEmailVerified': credential.user?.emailVerified ?? false,
      'authenticationDocuments': null,
      'displayName': name,
      'groupId': null,
      'collegeName': collegeName,
      'collegeId': collegeIdFromName(collegeName),
      'verificationStatus': 'pending',
      'isBanned': false,
      'posts': [],
      'profileImage': null,
      'anonymousName': null,
      'bio': '',
      'interests': [],
      'tags': [],
      'gender': null,
      'batchYear': null,
      'currentYear': null,
      'isActive': false,
      'earnedRewards': [],
      'xp': 0,
      'fcmToken': null,
      'atriumStatus': 'none',
      'behaviourRating': {
        'rating': 5.0,
        'reviewsCount': 0,
        'tags': {},
      },
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });
    return uid;
  }

  bool isProfileComplete(UserModel user) {
    bool present(String? value) => value != null && value.trim().isNotEmpty;
    return present(user.email) &&
        present(user.displayName) &&
        present(user.anonymousName) &&
        present(user.gender);
  }

  Future<String> requiredRouteForCurrentUser() async {
    final authUser = _authInstance.currentUser;
    if (authUser == null) return authRoute;

    await authUser.reload();
    final refreshedUser = _authInstance.currentUser ?? authUser;
    if (!refreshedUser.emailVerified) return emailVerificationRoute;

    final userData = await getUserData(refreshedUser.uid);
    if (userData == null) return authRoute;

    final updates = <String, dynamic>{};
    if (!userData.isEmailVerified) updates['isEmailVerified'] = true;
    if (userData.userId == null || userData.userId!.isEmpty) {
      updates['userId'] = refreshedUser.uid;
    }
    if (userData.email == null || userData.email!.isEmpty) {
      updates['email'] = refreshedUser.email;
    }
    if (userData.collegeId == null || userData.collegeId!.isEmpty) {
      final collegeName = userData.collegeName;
      if (collegeName != null && collegeName.isNotEmpty) {
        updates['collegeId'] = collegeIdFromName(collegeName);
      }
    }
    if (updates.isNotEmpty) {
      updates['updatedAt'] = ServerValue.timestamp;
      await updateUserFields(refreshedUser.uid, updates);
    }

    final effectiveUser = userData;
    if (updates['isEmailVerified'] == true) {
      effectiveUser.isEmailVerified = true;
    }
    if (updates['collegeId'] is String) {
      effectiveUser.collegeId = updates['collegeId'] as String;
    }
    effectiveUser.userId ??= refreshedUser.uid;
    effectiveUser.email ??= refreshedUser.email;

    // Document verification is no longer mandatory for general app entry.
    // It is exclusively required before accessing Atrium.
    if (effectiveUser.anonymousName == null ||
        effectiveUser.anonymousName!.trim().isEmpty) {
      return createProfileRoute;
    }

    return '/';
  }

  /// Fetch user data from Users node
  Future<UserModel?> getUserData(String uid) async {
    final snapshot = await _dbInstance.ref('Users').child(uid).get();
    if (snapshot.exists && snapshot.value != null) {
      return UserModel.fromJson(
        Map<dynamic, dynamic>.from(snapshot.value as Map),
      );
    }
    return null;
  }

  /// Update specific fields on the Users node (progressive profile build)
  Future<void> updateUserFields(
    String uid,
    Map<String, dynamic> fields,
  ) async {
    await _dbInstance.ref('Users').child(uid).update(fields);
  }

  @Deprecated('Unified Users node replaces the request node. Use getUserData instead.')
  Future<RequestModel?> getRequestData(String uid) async {
    final snapshot = await _dbInstance.ref('request').child(uid).get();
    if (snapshot.exists && snapshot.value != null) {
      return RequestModel.fromJson(
        Map<dynamic, dynamic>.from(snapshot.value as Map),
      );
    }
    return null;
  }

  @Deprecated('Unified Users node replaces the request node. Use getUserData instead.')
  Future<RequestModel?> getRequestByEmail(String email) async {
    final snapshot = await _dbInstance
        .ref('request')
        .orderByChild('email')
        .equalTo(email)
        .get();
    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final firstEntry = map.entries.first;
      return RequestModel.fromJson(
        Map<dynamic, dynamic>.from(firstEntry.value as Map),
      );
    }
    return null;
  }

  /// Send password reset email
  Future<void> resetPassword(String email) async {
    await _authInstance.sendPasswordResetEmail(email: email);
  }

  /// Sign out
  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await _googleSignInInstance.signOut();
      } catch (_) {}
    }
    await _authInstance.signOut();
  }

  @Deprecated('Use updateUserFields instead. The unified Users node is already initialized at signUp.')
  Future<void> createUserProfile(UserModel user) async {
    await _dbInstance.ref('Users').child(user.userId!).set(user.toJson());
  }

  /// Fetch list of colleges from Firebase "Colleges" node
  Future<List<String>> fetchColleges() async {
    final snapshot = await _dbInstance.ref('Colleges').get();
    final colleges = <String>[];


    if (snapshot.exists && snapshot.value != null) {
      final data = snapshot.value;
      if (data is Map) {
        for (final entry in data.entries) {
          final value = entry.value;
          if (value is String) {
            colleges.add(value);
          } else if (value is Map) {
            final name = value['name'] ?? value['collegeName'] ?? entry.key;
            colleges.add(name.toString());
          } else {
            colleges.add(entry.key.toString());
          }
        }
      } else if (data is List) {
        for (int i = 0; i < data.length; i++) {
          final item = data[i];
          if (item != null) {
            if (item is String) {
              colleges.add(item);
            } else if (item is Map) {
              final name = item['name'] ?? item['collegeName'] ?? 'College $i';
              colleges.add(name.toString());
            } else {
              colleges.add(item.toString());
            }
          }
        }
      }
    }

    return colleges.toSet().toList();
  }
}

/// Legacy â€” kept for @Deprecated methods above
class RequestModel {
  String? name;
  String? email;
  String? password;
  String? collegeName;
  String? verificationStatus;
  String? documentUrl;
  String? anonymousName;

  RequestModel({
    this.name,
    this.email,
    this.password,
    this.collegeName,
    this.verificationStatus,
    this.documentUrl,
    this.anonymousName,
  });

  factory RequestModel.fromJson(Map<dynamic, dynamic> json) {
    return RequestModel(
      name: json['name'] as String?,
      email: json['email'] as String?,
      password: json['password'] as String?,
      collegeName: json['college name'] as String?,
      verificationStatus: json['verification status'] as String?,
      documentUrl: json['documenturl'] as String?,
      anonymousName: json['anonymousName'] as String?,
    );
  }
}
