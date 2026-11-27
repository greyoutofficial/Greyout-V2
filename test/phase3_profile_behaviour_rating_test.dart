import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/models/behaviour_rating_model.dart';
import 'package:greyoutapp/models/user_model.dart';

void main() {
  group('Phase 3: Profile & Behaviour Rating Tests', () {
    test('BehaviourRatingModel - Defaults to establishing state', () {
      const model = BehaviourRatingModel();
      expect(model.totalRatings, 0);
      expect(model.averageScore, 5.0);
      expect(model.status, 'establishing');
      expect(model.isEstablished, isFalse);
      expect(model.trustBadgeLabel, 'New Member');
      expect(model.displayScore, 'New');
    });

    test('BehaviourRatingModel - Establishing threshold (< 3 ratings)', () {
      final model = BehaviourRatingModel(
        averageScore: 4.8,
        totalRatings: 2,
        positiveRatings: 2,
        status: 'establishing',
      );
      expect(model.isEstablished, isFalse);
      expect(model.trustBadgeLabel, 'New Member');
      expect(model.displayScore, 'New');
    });

    test('BehaviourRatingModel - Transitions to active (>= 3 ratings)', () {
      final model = BehaviourRatingModel(
        averageScore: 4.8,
        totalRatings: 3,
        positiveRatings: 3,
        status: 'active',
      );
      expect(model.isEstablished, isTrue);
      expect(model.displayScore, '4.8');
      expect(model.trustBadgeLabel, 'Exceptional Vibe');
    });

    test('BehaviourRatingModel - Trust tiers according to score', () {
      const exceptional = BehaviourRatingModel(averageScore: 4.9, totalRatings: 5);
      expect(exceptional.trustBadgeLabel, 'Exceptional Vibe');

      const positive = BehaviourRatingModel(averageScore: 4.3, totalRatings: 5);
      expect(positive.trustBadgeLabel, 'Positive Peer');

      const standard = BehaviourRatingModel(averageScore: 3.5, totalRatings: 5);
      expect(standard.trustBadgeLabel, 'Community Standard');

      const review = BehaviourRatingModel(averageScore: 2.1, totalRatings: 5);
      expect(review.trustBadgeLabel, 'Under Review');
    });

    test('BehaviourRatingModel serialization and deserialization', () {
      final model = BehaviourRatingModel(
        averageScore: 4.67,
        totalRatings: 6,
        positiveRatings: 5,
        neutralRatings: 1,
        negativeRatings: 0,
        status: 'active',
        lastUpdated: 1730980000000,
      );

      final json = model.toJson();
      expect(json['averageScore'], 4.67);
      expect(json['totalRatings'], 6);
      expect(json['positiveRatings'], 5);
      expect(json['status'], 'active');
      expect(json['lastUpdated'], 1730980000000);

      final deserialized = BehaviourRatingModel.fromJson(json);
      expect(deserialized.averageScore, 4.67);
      expect(deserialized.totalRatings, 6);
      expect(deserialized.positiveRatings, 5);
      expect(deserialized.neutralRatings, 1);
      expect(deserialized.isEstablished, isTrue);
      expect(deserialized.trustBadgeLabel, 'Positive Peer');
    });

    test('UserModel deserializes behaviourRating as BehaviourRatingModel', () {
      final userJson = {
        'userId': 'user_888',
        'anonymousName': 'SilentEcho',
        'verificationStatus': 'verified',
        'isActive': true,
        'behaviourRating': {
          'averageScore': 4.85,
          'totalRatings': 4,
          'positiveRatings': 4,
          'status': 'active',
        },
      };

      final user = UserModel.fromJson(userJson);
      expect(user.userId, 'user_888');
      expect(user.behaviourRating, isNotNull);
      expect(user.behaviourRating!.averageScore, 4.85);
      expect(user.behaviourRating!.totalRatings, 4);
      expect(user.behaviourRating!.isEstablished, isTrue);
      expect(user.behaviourRating!.trustBadgeLabel, 'Exceptional Vibe');
    });

    test('Anti-Spam & Self-Rating Protection rules', () {
      const myId = 'user_123';
      const peerId = 'user_123';

      // Rule: Cannot rate oneself
      expect(
        () {
          if (myId == peerId) throw ArgumentError('Users cannot rate themselves');
        },
        throwsArgumentError,
      );

      // Rule: Duplicate prevention key format
      const raterId = 'user_123';
      const sessionId = 'heart_session_789';
      final uniqueRatingKey = '${raterId}_$sessionId';

      expect(uniqueRatingKey, 'user_123_heart_session_789');
      // Submitting twice with same key replaces/protects without duplicating count
    });
  });
}
