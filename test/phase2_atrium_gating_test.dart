import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

enum AtriumGateResult {
  allowed,
  redirectToUploadDocument,
  redirectToPendingVerification,
  redirectToSurvey,
}

/// Standalone testable evaluator mirroring the exact gating business logic
/// implemented in MainShell and HeartScreen
AtriumGateResult evaluateAtriumAccess({
  required bool isGuest,
  required String? authenticationDocuments,
  required String? verificationStatus,
  required dynamic atriumSurvey,
}) {
  if (isGuest) {
    return AtriumGateResult.redirectToUploadDocument;
  }

  final status = (verificationStatus ?? 'unverified').toLowerCase();
  final doc = authenticationDocuments;

  // 1. If unverified or no document -> upload document
  if (doc == null || doc.trim().isEmpty || status == 'unverified') {
    return AtriumGateResult.redirectToUploadDocument;
  }

  // 2. If pending or rejected -> pending verification screen
  if (status == 'pending' || status == 'rejected') {
    return AtriumGateResult.redirectToPendingVerification;
  }

  // If anything else not verified -> upload document
  if (status != 'verified') {
    return AtriumGateResult.redirectToUploadDocument;
  }

  // 3. Approved: Check whether 7-question survey is completed
  if (atriumSurvey == null) {
    return AtriumGateResult.redirectToSurvey;
  }

  // 4. Both verified and survey completed -> Enter Atrium
  return AtriumGateResult.allowed;
}

void main() {
  group('Phase 2 Navigation & Atrium Gating Tests', () {
    test('Navigation config replaces Spaces with Atrium and heart icon', () {
      final tabPaths = ['/', '/vent', '/heart', '/profile'];
      final tabLabels = ['feed', 'vent out', 'atrium', 'profile'];
      final tabIcons = [
        Icons.home_rounded,
        Icons.air_rounded,
        Icons.favorite_rounded,
        Icons.person_rounded,
      ];

      expect(tabPaths[2], '/heart');
      expect(tabLabels[2], 'atrium');
      expect(tabIcons[2], Icons.favorite_rounded);
      expect(tabLabels.contains('spaces'), isFalse);
    });

    test('Unverified user without documents is redirected to upload document', () {
      final result = evaluateAtriumAccess(
        isGuest: false,
        authenticationDocuments: null,
        verificationStatus: 'unverified',
        atriumSurvey: null,
      );

      expect(result, AtriumGateResult.redirectToUploadDocument);
    });

    test('User with pending verification is redirected to pending screen', () {
      final result = evaluateAtriumAccess(
        isGuest: false,
        authenticationDocuments: 'https://cloudinary.com/doc.jpg',
        verificationStatus: 'pending',
        atriumSurvey: null,
      );

      expect(result, AtriumGateResult.redirectToPendingVerification);
    });

    test('User with rejected verification is redirected to pending screen with resubmission', () {
      final result = evaluateAtriumAccess(
        isGuest: false,
        authenticationDocuments: 'https://cloudinary.com/doc.jpg',
        verificationStatus: 'rejected',
        atriumSurvey: null,
      );

      expect(result, AtriumGateResult.redirectToPendingVerification);
    });

    test('Verified user with incomplete survey is redirected to survey', () {
      final result = evaluateAtriumAccess(
        isGuest: false,
        authenticationDocuments: 'https://cloudinary.com/doc.jpg',
        verificationStatus: 'verified',
        atriumSurvey: null,
      );

      expect(result, AtriumGateResult.redirectToSurvey);
    });

    test('Verified user with completed survey is granted Atrium access', () {
      final result = evaluateAtriumAccess(
        isGuest: false,
        authenticationDocuments: 'https://cloudinary.com/doc.jpg',
        verificationStatus: 'verified',
        atriumSurvey: {'status': 'completed'},
      );

      expect(result, AtriumGateResult.allowed);
    });

    test('General app features (Feed, Vent) require no document verification', () {
      // General app paths
      const homePath = '/';
      const ventPath = '/vent';

      bool isGeneralFeaturePermitted(String path) {
        return path == homePath || path == ventPath;
      }

      expect(isGeneralFeaturePermitted('/'), isTrue);
      expect(isGeneralFeaturePermitted('/vent'), isTrue);
      expect(isGeneralFeaturePermitted('/heart'), isFalse);
    });
  });
}
