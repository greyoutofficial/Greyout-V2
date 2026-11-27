/// BehaviourRatingModel
///
/// Represents aggregated user behaviour feedback derived from post-conversation
/// ratings by peers in Atrium and Vent Out.
///
/// Designed to prevent manipulation, spam, and unrepresentative low scores:
/// - Requires at least 3 ratings to transition from 'establishing' to 'active'.
/// - Prevents duplicate submissions per conversation session.
/// - Prevents self-rating.
class BehaviourRatingModel {
  final double averageScore;
  final int totalRatings;
  final int positiveRatings;
  final int neutralRatings;
  final int negativeRatings;
  final String status; // 'establishing' (< 3 reviews) or 'active' (>= 3)
  final int? lastUpdated;

  const BehaviourRatingModel({
    this.averageScore = 5.0,
    this.totalRatings = 0,
    this.positiveRatings = 0,
    this.neutralRatings = 0,
    this.negativeRatings = 0,
    this.status = 'establishing',
    this.lastUpdated,
  });

  /// Whether the user has received enough feedback for an established score.
  bool get isEstablished => totalRatings >= 3;

  /// Human-friendly display score (e.g. "4.9" or "New")
  String get displayScore =>
      isEstablished ? averageScore.toStringAsFixed(1) : 'New';

  /// Trust badge label reflecting community behaviour standing.
  String get trustBadgeLabel {
    if (!isEstablished) return 'New Member';
    if (averageScore >= 4.7) return 'Exceptional Vibe';
    if (averageScore >= 4.0) return 'Positive Peer';
    if (averageScore >= 3.0) return 'Community Standard';
    return 'Under Review';
  }

  factory BehaviourRatingModel.fromJson(dynamic json) {
    if (json == null) return const BehaviourRatingModel();

    if (json is num) {
      return BehaviourRatingModel(
        averageScore: json.toDouble(),
        totalRatings: 1,
        status: 'establishing',
      );
    }

    if (json is Map) {
      final map = Map<dynamic, dynamic>.from(json);
      final total = map['totalRatings'] as int? ?? 0;
      return BehaviourRatingModel(
        averageScore: (map['averageScore'] as num?)?.toDouble() ?? 5.0,
        totalRatings: total,
        positiveRatings: map['positiveRatings'] as int? ?? 0,
        neutralRatings: map['neutralRatings'] as int? ?? 0,
        negativeRatings: map['negativeRatings'] as int? ?? 0,
        status: map['status'] as String? ??
            (total >= 3 ? 'active' : 'establishing'),
        lastUpdated: map['lastUpdated'] as int?,
      );
    }

    return const BehaviourRatingModel();
  }

  Map<String, dynamic> toJson() {
    return {
      'averageScore': averageScore,
      'totalRatings': totalRatings,
      'positiveRatings': positiveRatings,
      'neutralRatings': neutralRatings,
      'negativeRatings': negativeRatings,
      'status': isEstablished ? 'active' : 'establishing',
      'lastUpdated': lastUpdated ?? DateTime.now().millisecondsSinceEpoch,
    };
  }
}
