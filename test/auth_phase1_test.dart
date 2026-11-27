import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/models/user_model.dart';
import 'package:greyoutapp/services/auth_service.dart';

void main() {
  group('Phase 1 Auth & User Model Tests', () {
    test('UserModel deserializes correctly with unverified status', () {
      final json = {
        'userId': 'test-uid-123',
        'email': 'user@example.com',
        'displayName': 'Test User',
        'verificationStatus': 'unverified',
        'anonymousName': 'Sonic Wanderer 42',
        'gender': 'Male',
        'collegeName': 'Open Community',
        'collegeId': 'open_community',
        'isActive': true,
      };

      final user = UserModel.fromJson(json);

      expect(user.userId, 'test-uid-123');
      expect(user.email, 'user@example.com');
      expect(user.verificationStatus, 'unverified');
      expect(user.anonymousName, 'Sonic Wanderer 42');
      expect(user.collegeName, 'Open Community');
      expect(user.collegeId, 'open_community');
    });

    test('AuthService.collegeIdFromName generates slug correctly', () {
      final authService = AuthService();
      expect(authService.collegeIdFromName('Open Community'), 'open_community');
      expect(authService.collegeIdFromName('IIT Bombay'), 'iit_bombay');
      expect(authService.collegeIdFromName('   AIIMS - Nagpur !  '), 'aiims_nagpur');
    });

    test('isProfileComplete passes for open-for-all user without mandatory document verification', () {
      final authService = AuthService();
      final user = UserModel(
        userId: 'u1',
        email: 'user@gmail.com',
        displayName: 'Google User',
        anonymousName: 'Cyber Phoenix 99',
        gender: 'Female',
        verificationStatus: 'unverified', // Unverified is now allowed for general app access!
      );

      expect(authService.isProfileComplete(user), isTrue);
    });

    test('isProfileComplete fails if anonymousName is missing', () {
      final authService = AuthService();
      final user = UserModel(
        userId: 'u2',
        email: 'user2@gmail.com',
        displayName: 'New User',
        anonymousName: null,
        gender: 'Male',
      );

      expect(authService.isProfileComplete(user), isFalse);
    });
  });
}
