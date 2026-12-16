import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/models/atrium_survey_model.dart';
import 'package:greyoutapp/models/user_model.dart';
import 'package:greyoutapp/screens/heart/heart_screen.dart';

void main() {
  group('Phase 2: Experience & Matching Tests', () {
    test('Strict Gender Compatibility Logic for Atrium', () {
      // Male can only pair with Female
      expect(isAtriumGenderCompatible('Male', 'Female'), isTrue);
      expect(isAtriumGenderCompatible('Male', 'Male'), isFalse);
      expect(isAtriumGenderCompatible('Male', 'LGBTQ++'), isFalse);
      expect(isAtriumGenderCompatible('Male', 'NA'), isFalse);

      // Female can only pair with Male
      expect(isAtriumGenderCompatible('Female', 'Male'), isTrue);
      expect(isAtriumGenderCompatible('Female', 'Female'), isFalse);
      expect(isAtriumGenderCompatible('Female', 'LGBTQ++'), isFalse);
      expect(isAtriumGenderCompatible('Female', 'NA'), isFalse);

      // LGBTQ+ specifications strictly pair within their own identity
      for (final g in ['Lesbian', 'Gay', 'Bisexual', 'Transgender', 'Queer']) {
        expect(isAtriumGenderCompatible(g, g), isTrue);
        expect(isAtriumGenderCompatible(g, 'Male'), isFalse);
        expect(isAtriumGenderCompatible(g, 'Female'), isFalse);
        expect(isAtriumGenderCompatible(g, 'NA'), isFalse);
      }
      expect(isAtriumGenderCompatible('Gay', 'Lesbian'), isFalse);
      expect(isAtriumGenderCompatible('Bisexual', 'Transgender'), isFalse);
      expect(isAtriumGenderCompatible('Transgender', 'Queer'), isFalse);

      // NA pairs with NA
      expect(isAtriumGenderCompatible('NA', 'NA'), isTrue);
      expect(isAtriumGenderCompatible('NA', 'Male'), isFalse);
      expect(isAtriumGenderCompatible('NA', 'Female'), isFalse);
    });
    test('Survey Question Set Verification - Exactly 7 Questions & Dimensions', () {
      expect(AtriumSurveyData.questions.length, 7);

      final questionIds = AtriumSurveyData.questions.map((q) => q.id).toList();
      expect(questionIds, containsAll([
        'meme_knowledge',
        'humour_style',
        'thinking_pattern',
        'conversation_style',
        'interests_passion',
        'social_interaction',
        'compatibility_goal',
      ]));

      for (final q in AtriumSurveyData.questions) {
        expect(q.title.isNotEmpty, isTrue);
        expect(q.subtitle.isNotEmpty, isTrue);
        expect(q.options.length, 4, reason: 'Each question should have 4 options');
        for (final opt in q.options) {
          expect(opt.key.isNotEmpty, isTrue);
          expect(opt.label.isNotEmpty, isTrue);
          expect(opt.description.isNotEmpty, isTrue);
          expect(opt.emoji.isNotEmpty, isTrue);
        }
      }
    });

    test('AtriumSurveyModel serialization and deserialization', () {
      final answers = {
        'meme_knowledge': 'chronically_online',
        'humour_style': 'witty_sarcastic',
        'thinking_pattern': 'intuitive_creative',
        'conversation_style': 'midnight_deep_talks',
        'interests_passion': 'art_music_cinema',
        'social_interaction': 'empathic_listener',
        'compatibility_goal': 'wavelength_connection',
      };

      final survey = AtriumSurveyModel(
        status: 'completed',
        completedAt: 1730970000000,
        answers: answers,
      );

      final json = survey.toJson();
      expect(json['status'], 'completed');
      expect(json['completedAt'], 1730970000000);
      expect(json['answers'], isA<Map>());

      final deserialized = AtriumSurveyModel.fromJson(json);
      expect(deserialized.status, 'completed');
      expect(deserialized.completedAt, 1730970000000);
      expect(deserialized.answers['humour_style'], 'witty_sarcastic');
      expect(deserialized.answers['social_interaction'], 'empathic_listener');
    });

    test('UserModel deserializes and exposes atriumSurvey', () {
      final userJson = {
        'userId': 'user_123',
        'anonymousName': 'PixelWolf',
        'verificationStatus': 'verified',
        'isActive': true,
        'atriumSurvey': {
          'status': 'completed',
          'humour_style': 'witty_sarcastic',
          'conversation_style': 'midnight_deep_talks',
        },
      };

      final user = UserModel.fromJson(userJson);
      expect(user.userId, 'user_123');
      expect(user.atriumSurvey, isNotNull);
      expect(user.atriumSurvey!['humour_style'], 'witty_sarcastic');
    });

    test('Compatibility Matching Algorithm - High & Complementary Matches', () {
      final userA = AtriumSurveyModel(
        completedAt: 1000,
        answers: {
          'meme_knowledge': 'chronically_online',
          'humour_style': 'witty_sarcastic',
          'thinking_pattern': 'intuitive_creative',
          'conversation_style': 'midnight_deep_talks',
          'interests_passion': 'art_music_cinema',
          'social_interaction': 'vivid_storyteller',
          'compatibility_goal': 'wavelength_connection',
        },
      );

      // User B has identical answers except social role is complementary (listener vs storyteller)
      final userB = AtriumSurveyModel(
        completedAt: 1000,
        answers: {
          'meme_knowledge': 'chronically_online',
          'humour_style': 'witty_sarcastic',
          'thinking_pattern': 'intuitive_creative',
          'conversation_style': 'midnight_deep_talks',
          'interests_passion': 'art_music_cinema',
          'social_interaction': 'empathic_listener',
          'compatibility_goal': 'wavelength_connection',
        },
      );

      final scoreAB = AtriumSurveyModel.calculateCompatibility(userA, userB);
      expect(scoreAB, greaterThanOrEqualTo(95), reason: 'Storyteller + Listener + identical vibes should be near 100%');

      // User C has different preferences
      final userC = AtriumSurveyModel(
        completedAt: 1000,
        answers: {
          'meme_knowledge': 'casual_observer',
          'humour_style': 'dark_unhinged',
          'thinking_pattern': 'pragmatic_grounded',
          'conversation_style': 'rapid_fire_banter',
          'interests_passion': 'food_wanderlust_fitness',
          'social_interaction': 'playful_debater',
          'compatibility_goal': 'laughter_stress_relief',
        },
      );

      final scoreAC = AtriumSurveyModel.calculateCompatibility(userA, userC);
      expect(scoreAC, lessThan(scoreAB));
      expect(scoreAC, greaterThanOrEqualTo(60), reason: 'Should maintain healthy floor');
    });

    test('Candidate Sorting by Compatibility Score', () {
      final userScores = {
        'user_1': 95,
        'user_2': 78,
        'user_3': 91,
        'user_4': 64,
      };

      final candidates = ['user_1', 'user_2', 'user_3', 'user_4'];
      candidates.sort((a, b) => (userScores[b] ?? 0).compareTo(userScores[a] ?? 0));

      expect(candidates, ['user_1', 'user_3', 'user_2', 'user_4']);
    });
  });
}
