/// Atrium Survey Question Model & Survey Data Structures
class AtriumQuestion {
  final String id;
  final String title;
  final String subtitle;
  final List<AtriumOption> options;

  const AtriumQuestion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.options,
  });
}

class AtriumOption {
  final String key;
  final String label;
  final String description;
  final String emoji;

  const AtriumOption({
    required this.key,
    required this.label,
    required this.description,
    required this.emoji,
  });
}

/// The 7 core personality and compatibility questions for Atrium
class AtriumSurveyData {
  static const List<AtriumQuestion> questions = [
    // Question 1: Meme Knowledge & Humour References
    AtriumQuestion(
      id: 'meme_knowledge',
      title: 'Meme Lore & Internet Culture',
      subtitle: 'How deep down the rabbit hole are your meme references?',
      options: [
        AtriumOption(
          key: 'chronically_online',
          label: 'Chronically Online',
          description: 'Deep absurdist humor, niche TikTok/Reels lore, and surreal memes.',
          emoji: '🌐',
        ),
        AtriumOption(
          key: 'relatable_mainstream',
          label: 'Relatable & Viral',
          description: 'Classic Twitter/X screenshots, witty Reels, and trending pop-culture memes.',
          emoji: '📱',
        ),
        AtriumOption(
          key: 'wholesome_nostalgic',
          label: 'Wholesome & Nostalgic',
          description: 'Animal videos, nostalgic 2010s throwbacks, and heartwarming humor.',
          emoji: '🐶',
        ),
        AtriumOption(
          key: 'casual_observer',
          label: 'Casual Observer',
          description: "I laugh when a friend sends one, but I don't obsess over meme trends.",
          emoji: '👀',
        ),
      ],
    ),

    // Question 2: Humour Style
    AtriumQuestion(
      id: 'humour_style',
      title: 'Type of Humour',
      subtitle: 'What kind of humor gets you laughing uncontrollably?',
      options: [
        AtriumOption(
          key: 'witty_sarcastic',
          label: 'Witty & Sarcastic',
          description: 'Quick banter, deadpan irony, playful roasting, and satire.',
          emoji: '😏',
        ),
        AtriumOption(
          key: 'dark_unhinged',
          label: 'Dark & Edgy',
          description: 'Shock value, unpredictable punchlines, and boundary-pushing black comedy.',
          emoji: '💀',
        ),
        AtriumOption(
          key: 'silly_absurd',
          label: 'Silly & Absurd',
          description: 'Slapstick chaos, unexplainable sound effects, and random goofy moments.',
          emoji: '🤪',
        ),
        AtriumOption(
          key: 'clever_observational',
          label: 'Clever & Observational',
          description: 'Puns, linguistic wordplay, and sharp relatable takes on everyday life.',
          emoji: '🧐',
        ),
      ],
    ),

    // Question 3: Thinking Patterns & Perspective
    AtriumQuestion(
      id: 'thinking_pattern',
      title: 'Thinking Patterns & Perspective',
      subtitle: 'When dissecting life, ideas, or problems, how does your mind work?',
      options: [
        AtriumOption(
          key: 'intuitive_creative',
          label: 'Intuitive & Creative',
          description: 'Big picture visionary, connecting unrelated dots, guided by gut feel.',
          emoji: '🎨',
        ),
        AtriumOption(
          key: 'analytical_logical',
          label: 'Analytical & Logical',
          description: 'First principles, evidence, structured thinking, and methodical inquiry.',
          emoji: '🔬',
        ),
        AtriumOption(
          key: 'philosophical_deep',
          label: 'Philosophical & Reflective',
          description: 'Questioning existence, ethics, motives, and the "why" behind human behavior.',
          emoji: '🌌',
        ),
        AtriumOption(
          key: 'pragmatic_grounded',
          label: 'Pragmatic & Grounded',
          description: 'Action-oriented, street smarts, straightforward logic, and real-world clarity.',
          emoji: '🧭',
        ),
      ],
    ),

    // Question 4: Conversation Style
    AtriumQuestion(
      id: 'conversation_style',
      title: 'Conversation Tempo',
      subtitle: 'What is your preferred conversational rhythm?',
      options: [
        AtriumOption(
          key: 'midnight_deep_talks',
          label: 'Midnight Deep Talks',
          description: 'Unfiltered 2 AM conversations exploring thoughts rarely shared in the day.',
          emoji: '🌙',
        ),
        AtriumOption(
          key: 'rapid_fire_banter',
          label: 'Rapid-Fire Banter',
          description: 'High energy, ping-pong memes, quick witty retorts, and lively chatter.',
          emoji: '⚡',
        ),
        AtriumOption(
          key: 'chill_easygoing',
          label: 'Chill & Easygoing',
          description: 'Warm, low-pressure flow where comfortable pauses are welcomed.',
          emoji: '☕',
        ),
        AtriumOption(
          key: 'curious_explorer',
          label: 'Curious Explorer',
          description: 'Asking unexpected questions, unpacking passions, and exploring rabbit holes.',
          emoji: '🔍',
        ),
      ],
    ),

    // Question 5: Interests & Passions
    AtriumQuestion(
      id: 'interests_passion',
      title: 'Core Interests & Passions',
      subtitle: 'What could you talk about endlessly without getting bored?',
      options: [
        AtriumOption(
          key: 'art_music_cinema',
          label: 'Music, Cinema & Art',
          description: 'Curating playlists, underground tracks, screenplay vibes, and visual creativity.',
          emoji: '🎬',
        ),
        AtriumOption(
          key: 'tech_gaming_coding',
          label: 'Gaming, Tech & Building',
          description: 'Co-op games, indie tech, futuristic gadgets, and coding side-projects.',
          emoji: '🎮',
        ),
        AtriumOption(
          key: 'stories_books_psychology',
          label: 'Stories, Books & Psychology',
          description: 'Fictional worlds, human behavior, compelling books, and wild true stories.',
          emoji: '📚',
        ),
        AtriumOption(
          key: 'food_wanderlust_fitness',
          label: 'Food, Travel & Adventures',
          description: 'Secret food spots, solo travel stories, cafe hopping, and outdoor movement.',
          emoji: '✈️',
        ),
      ],
    ),

    // Question 6: Social Interaction Preference
    AtriumQuestion(
      id: 'social_interaction',
      title: 'Social Interaction Style',
      subtitle: 'In an anonymous one-on-one dynamic, which role do you naturally fall into?',
      options: [
        AtriumOption(
          key: 'vivid_storyteller',
          label: 'The Storyteller',
          description: 'Painting pictures with words, sharing hilarious personal mishaps and vivid experiences.',
          emoji: '🗣️',
        ),
        AtriumOption(
          key: 'empathic_listener',
          label: 'The Empathetic Listener',
          description: 'Offering an attentive ear, genuinely listening, and creating a safe sounding board.',
          emoji: '🎧',
        ),
        AtriumOption(
          key: 'playful_debater',
          label: 'The Playful Debater',
          description: 'Challenging assumptions, devil’s advocate, and respectful intellectual sparring.',
          emoji: '🥊',
        ),
        AtriumOption(
          key: 'calming_presence',
          label: 'The Calming Presence',
          description: 'Grounded, peaceful, non-judgmental, with zero pressure to be performative.',
          emoji: '🌿',
        ),
      ],
    ),

    // Question 7: Personality & Compatibility Goal
    AtriumQuestion(
      id: 'compatibility_goal',
      title: 'Compatibility & Connection Goal',
      subtitle: 'What spark are you hoping to find in Atrium?',
      options: [
        AtriumOption(
          key: 'wavelength_connection',
          label: 'Mind-to-Mind Wavelength',
          description: 'Someone who instinctively "gets" your thought process without translation.',
          emoji: '🔮',
        ),
        AtriumOption(
          key: 'authentic_vulnerability',
          label: 'Authentic Vulnerability',
          description: 'A genuine connection free from real-world masks, status, or judgments.',
          emoji: '🕊️',
        ),
        AtriumOption(
          key: 'laughter_stress_relief',
          label: 'Pure Laughter & Fun',
          description: 'Lighthearted escapism, sharing ridiculous memes, and forgetting daily stress.',
          emoji: '🎉',
        ),
        AtriumOption(
          key: 'spontaneous_adventure',
          label: 'Spontaneous Spark',
          description: 'A surprise conversation with someone whose perspective expands your world.',
          emoji: '✨',
        ),
      ],
    ),
  ];
}

/// Model representing a user's completed survey and compatibility calculation
class AtriumSurveyModel {
  final String status;
  final int completedAt;
  final Map<String, String> answers;

  AtriumSurveyModel({
    this.status = 'completed',
    required this.completedAt,
    required this.answers,
  });

  factory AtriumSurveyModel.fromJson(Map<dynamic, dynamic> json) {
    final rawAnswers = json['answers'];
    final answersMap = <String, String>{};
    if (rawAnswers is Map) {
      rawAnswers.forEach((key, value) {
        if (key != null && value != null) {
          answersMap[key.toString()] = value.toString();
        }
      });
    } else {
      // Handle flat map format if stored directly
      json.forEach((key, value) {
        if (key != 'status' && key != 'completedAt' && value is String) {
          answersMap[key.toString()] = value;
        }
      });
    }

    return AtriumSurveyModel(
      status: json['status'] as String? ?? 'completed',
      completedAt: json['completedAt'] is int
          ? json['completedAt'] as int
          : DateTime.now().millisecondsSinceEpoch,
      answers: answersMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'completedAt': completedAt,
      'answers': answers,
      ...answers, // Also store flat for backwards compatibility
    };
  }

  /// Calculates a compatibility match score (0 - 100%) with another user's survey.
  /// Weights:
  /// - Humour Style: 25%
  /// - Conversation Tempo: 20%
  /// - Thinking Patterns: 15%
  /// - Meme Knowledge: 15%
  /// - Interests: 10%
  /// - Social Interaction Dynamics (Storyteller + Listener = high score): 10%
  /// - Compatibility Goal: 5%
  static int calculateCompatibility(
    AtriumSurveyModel? userA,
    AtriumSurveyModel? userB,
  ) {
    if (userA == null || userB == null) return 75; // Default healthy baseline

    double score = 50.0; // Baseline compatibility

    final a = userA.answers;
    final b = userB.answers;

    // 1. Humour Style (20 pts)
    final hA = a['humour_style'] ?? a['humourType'];
    final hB = b['humour_style'] ?? b['humourType'];
    if (hA != null && hB != null) {
      if (hA == hB) {
        score += 20.0;
      } else if ((hA == 'witty_sarcastic' && hB == 'clever_observational') ||
          (hA == 'clever_observational' && hB == 'witty_sarcastic') ||
          (hA == 'silly_absurd' && hB == 'dark_unhinged')) {
        score += 15.0; // Complementary humour
      } else {
        score += 8.0;
      }
    } else {
      score += 10.0;
    }

    // 2. Conversation Style (15 pts)
    final cA = a['conversation_style'] ?? a['conversationStyle'];
    final cB = b['conversation_style'] ?? b['conversationStyle'];
    if (cA != null && cB != null) {
      if (cA == cB) {
        score += 15.0;
      } else if ((cA == 'midnight_deep_talks' && cB == 'curious_explorer') ||
          (cA == 'curious_explorer' && cB == 'midnight_deep_talks')) {
        score += 12.0;
      } else {
        score += 6.0;
      }
    } else {
      score += 8.0;
    }

    // 3. Thinking Pattern (10 pts)
    final tA = a['thinking_pattern'] ?? a['thinkingPattern'];
    final tB = b['thinking_pattern'] ?? b['thinkingPattern'];
    if (tA != null && tB != null) {
      if (tA == tB) {
        score += 10.0;
      } else if ((tA == 'intuitive_creative' && tB == 'philosophical_deep') ||
          (tA == 'philosophical_deep' && tB == 'intuitive_creative')) {
        score += 8.0;
      } else {
        score += 4.0;
      }
    } else {
      score += 5.0;
    }

    // 4. Meme Lore (10 pts)
    final mA = a['meme_knowledge'] ?? a['memeKnowledge'];
    final mB = b['meme_knowledge'] ?? b['memeKnowledge'];
    if (mA != null && mB != null) {
      if (mA == mB) {
        score += 10.0;
      } else {
        score += 5.0;
      }
    } else {
      score += 5.0;
    }

    // 5. Interests (10 pts)
    final iA = a['interests_passion'];
    final iB = b['interests_passion'];
    if (iA != null && iB != null) {
      if (iA == iB) {
        score += 10.0;
      } else {
        score += 4.0;
      }
    } else {
      score += 5.0;
    }

    // 6. Social Dynamics (10 pts) - Complementary pairing bonus!
    final sA = a['social_interaction'] ?? a['socialPreference'];
    final sB = b['social_interaction'] ?? b['socialPreference'];
    if (sA != null && sB != null) {
      // Storyteller + Listener = Golden match
      if ((sA == 'vivid_storyteller' && sB == 'empathic_listener') ||
          (sA == 'empathic_listener' && sB == 'vivid_storyteller') ||
          (sA == 'playful_debater' && sB == 'playful_debater') ||
          (sA == 'calming_presence' && sB == 'calming_presence')) {
        score += 10.0;
      } else {
        score += 5.0;
      }
    } else {
      score += 5.0;
    }

    // 7. Compatibility Goal (5 pts)
    final gA = a['compatibility_goal'] ?? a['compatibilityGoal'];
    final gB = b['compatibility_goal'] ?? b['compatibilityGoal'];
    if (gA != null && gB != null) {
      if (gA == gB) {
        score += 5.0;
      } else {
        score += 2.0;
      }
    } else {
      score += 2.0;
    }

    return score.round().clamp(60, 99);
  }
}
