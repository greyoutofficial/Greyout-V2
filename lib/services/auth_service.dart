import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'notification_service.dart';
import 'presence_service.dart';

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
      try {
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
      } catch (e) {
        final errStr = e.toString();
        // If native GoogleSignIn fails due to missing SHA-1 / OAuth client (ApiException: 10 / 12500 / DEVELOPER_ERROR),
        // seamlessly fall back to Firebase Auth's web-based OAuth provider flow (does not require SHA-1).
        if (errStr.contains('ApiException: 10') ||
            errStr.contains('12500') ||
            errStr.contains('DEVELOPER_ERROR') ||
            errStr.contains('sign_in_failed')) {
          final googleProvider = GoogleAuthProvider();
          googleProvider.addScope('email');
          googleProvider.addScope('profile');
          try {
            userCredential = await _authInstance.signInWithProvider(googleProvider);
          } on FirebaseAuthException catch (authErr) {
            if (authErr.code == 'web-context-canceled' ||
                authErr.code == 'canceled') {
              return null; // User cancelled
            }
            rethrow;
          }
        } else {
          rethrow;
        }
      }
    }

    final user = userCredential.user;
    if (user != null) {
      // Block users deleted by an administrator and unregister their orphaned Auth account
      final deletedSnap =
          await _dbInstance.ref('DeletedUsers').child(user.uid).get();
      if (deletedSnap.exists && deletedSnap.value != null) {
        try {
          await user.delete();
        } catch (_) {}
        try {
          await _googleSignInInstance.signOut();
        } catch (_) {}
        await _authInstance.signOut();
        throw FirebaseAuthException(
          code: 'user-deleted',
          message:
              'This account was deleted by an administrator. Your email has been unregistered.',
        );
      }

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
        await NotificationService().syncFcmToken();
      } else {
        // Existing user: ensure email verification flag and timestamp without overwriting any data
        await _dbInstance.ref('Users').child(user.uid).update({
          'isEmailVerified': true,
          'updatedAt': ServerValue.timestamp,
        });
        await NotificationService().syncFcmToken();
      }
    }

    return userCredential;
  }

  /// Sign in with email & password
  Future<UserCredential> signIn(String email, String password) async {
    final credential = await _authInstance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      final deletedSnap =
          await _dbInstance.ref('DeletedUsers').child(user.uid).get();
      final userSnap = await _dbInstance.ref('Users').child(user.uid).get();
      if ((deletedSnap.exists && deletedSnap.value != null) ||
          !userSnap.exists ||
          userSnap.value == null) {
        // Account was deleted from Admin Panel: purge orphaned Firebase Auth record so email unregisters
        try {
          await user.delete();
        } catch (_) {}
        await _authInstance.signOut();
        throw FirebaseAuthException(
          code: 'user-deleted',
          message:
              'This account was deleted by an administrator. Your email is now unregistered.',
        );
      }
      await NotificationService().syncFcmToken();
    }
    return credential;
  }

  /// Sign up â€” creates Firebase Auth user + initial record in Users node
  Future<String> signUp({
    required String name,
    required String email,
    required String password,
    String collegeName = '',
  }) async {
    UserCredential credential;
    try {
      credential = await _authInstance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;

      // Check if this email belongs to an orphaned Auth user deleted in the Admin Panel.
      try {
        final existingCred = await _authInstance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final existingUser = existingCred.user;
        if (existingUser != null) {
          final userSnap =
              await _dbInstance.ref('Users').child(existingUser.uid).get();
          if (!userSnap.exists || userSnap.value == null) {
            // Orphaned Auth user from Admin deletion -> unregister old Auth & recreate cleanly
            await _dbInstance
                .ref('DeletedUsers')
                .child(existingUser.uid)
                .remove()
                .catchError((_) {});
            await existingUser.delete();
            credential = await _authInstance.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );
          } else {
            await _authInstance.signOut();
            rethrow;
          }
        } else {
          rethrow;
        }
      } on FirebaseAuthException catch (loginErr) {
        if (loginErr.code == 'wrong-password' ||
            loginErr.code == 'invalid-credential') {
          throw FirebaseAuthException(
            code: 'email-already-in-use',
            message:
                'This email is registered in Auth. If deleted by admin, enter your previous password or reset it to unregister.',
          );
        }
        rethrow;
      }
    }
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
    await NotificationService().syncFcmToken();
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
    final uid = _authInstance.currentUser?.uid;
    await PresenceService().setInactive();
    if (uid != null) {
      try {
        await _dbInstance.ref('Users').child(uid).child('fcmToken').remove();
      } catch (_) {}
    }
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
