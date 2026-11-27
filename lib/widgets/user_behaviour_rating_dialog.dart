import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/behaviour_rating_model.dart';
import '../theme/app_colors.dart';

/// UserBehaviourRatingDialog
///
/// Informational sheet detailing the user's behaviour rating, trust tier,
/// and the community standards governing peer evaluations.
class UserBehaviourRatingDialog extends StatelessWidget {
  final BehaviourRatingModel rating;
  final String username;
  final bool isMe;

  const UserBehaviourRatingDialog({
    super.key,
    required this.rating,
    required this.username,
    this.isMe = false,
  });

  static void show(
    BuildContext context, {
    required BehaviourRatingModel rating,
    required String username,
    bool isMe = false,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UserBehaviourRatingDialog(
        rating: rating,
        username: username,
        isMe: isMe,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    final bg = isDark ? const Color(0xFF161424) : Colors.white;
    final border = isDark ? const Color(0xFF2A2538) : const Color(0xFFE8E3F5);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);
    final textSecondary =
        isDark ? const Color(0xFF9286A7) : const Color(0xFF675A80);
    final isEstablished = rating.isEstablished;

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Rating Hero Badge
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text('⭐', style: TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rating.trustBadgeLabel,
                      style: GoogleFonts.syne(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEstablished
                          ? '${rating.averageScore.toStringAsFixed(1)} / 5.0 (Based on ${rating.totalRatings} chats)'
                          : 'Requires at least 3 conversation ratings',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Overview Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1A2E) : const Color(0xFFF9F8FD),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HOW BEHAVIOUR RATINGS WORK',
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
                const SizedBox(height: 10),
                _bulletItem(
                  '💬 Mutual Conversations Only',
                  'Ratings can only be submitted after actual conversations in Atrium or Vent Out.',
                  textPrimary,
                  textSecondary,
                ),
                const SizedBox(height: 8),
                _bulletItem(
                  '🛡️ Anti-Spam & Duplicate Protection',
                  'Users cannot rate themselves, and only 1 rating is permitted per conversation.',
                  textPrimary,
                  textSecondary,
                ),
                const SizedBox(height: 8),
                _bulletItem(
                  '🌱 Balanced Community Safety',
                  'New members are never judged on a single chat; 3 independent evaluations establish an official score.',
                  textPrimary,
                  textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Close button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF262138)
                      : const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(100),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Got it',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bulletItem(
    String title,
    String desc,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          desc,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            color: textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
