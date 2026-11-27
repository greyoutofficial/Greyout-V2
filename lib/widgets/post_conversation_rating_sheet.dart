import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';

/// PostConversationRatingSheet
///
/// Prompts users to leave quick, 1-tap feedback for their chat peer.
/// Submissions are anonymous, strictly bound to the conversation session,
/// and protected against duplicate or self-ratings.
class PostConversationRatingSheet extends StatefulWidget {
  final String sessionId;
  final String peerUserId;
  final String peerAnonymousName;

  const PostConversationRatingSheet({
    super.key,
    required this.sessionId,
    required this.peerUserId,
    required this.peerAnonymousName,
  });

  static Future<void> show(
    BuildContext context, {
    required String sessionId,
    required String peerUserId,
    required String peerAnonymousName,
  }) async {
    try {
      final myUid = FirebaseAuth.instance.currentUser?.uid;
      if (myUid == null || myUid == peerUserId) return;

      // Check if already rated
      final db = DatabaseService();
      final alreadyRated = await db.hasRatedSession(
        raterUserId: myUid,
        targetUserId: peerUserId,
        sessionId: sessionId,
      );

      if (alreadyRated || !context.mounted) return;

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => PostConversationRatingSheet(
          sessionId: sessionId,
          peerUserId: peerUserId,
          peerAnonymousName: peerAnonymousName,
        ),
      );
    } catch (_) {}
  }

  @override
  State<PostConversationRatingSheet> createState() =>
      _PostConversationRatingSheetState();
}

class _PostConversationRatingSheetState
    extends State<PostConversationRatingSheet> {
  final _db = DatabaseService();
  String _selectedOption = 'respectful';
  bool _isSubmitting = false;

  final _options = [
    (
      'respectful',
      '🌟 Kind & Respectful',
      5.0,
      'Friendly, polite, and great community spirit.',
    ),
    (
      'engaging',
      '💬 Engaging & Fun',
      5.0,
      'Great conversation tempo, thoughtful or funny.',
    ),
    (
      'neutral',
      '⚡ Average / Okay',
      3.5,
      'Normal chat, nothing particularly notable.',
    ),
    (
      'disrespectful',
      '⚠️ Disrespectful',
      1.0,
      'Rude, offensive, or inappropriate behaviour.',
    ),
  ];

  Future<void> _submit() async {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    if (myUid == null) return;

    setState(() => _isSubmitting = true);

    try {
      final selected =
          _options.firstWhere((opt) => opt.$1 == _selectedOption);

      await _db.submitBehaviourFeedback(
        raterUserId: myUid,
        targetUserId: widget.peerUserId,
        sessionId: widget.sessionId,
        score: selected.$3,
        tag: selected.$1,
        feedback: selected.$2,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Thank you! Your feedback helps keep the community safe.',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF22C55E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    final bg = isDark ? const Color(0xFF161424) : Colors.white;
    final border = isDark ? const Color(0xFF2A2538) : const Color(0xFFE8E3F5);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);
    final textSecondary =
        isDark ? const Color(0xFF9286A7) : const Color(0xFF675A80);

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

          // Title
          Text(
            'Rate Conversation',
            style: GoogleFonts.syne(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),

          Text(
            'How was your conversation with ${widget.peerAnonymousName}? Ratings are 100% anonymous.',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          // Options list
          ..._options.map((opt) {
            final isSelected = _selectedOption == opt.$1;
            return GestureDetector(
              onTap: () => setState(() => _selectedOption = opt.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF7C3AED).withValues(alpha: 0.08)
                      : (isDark
                          ? const Color(0xFF1E1A2E)
                          : const Color(0xFFF9F8FD)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF7C3AED)
                        : border,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opt.$2,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opt.$4,
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: isSelected
                          ? const Color(0xFF7C3AED)
                          : textSecondary.withValues(alpha: 0.4),
                      size: 20,
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Skip',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: _isSubmitting ? null : _submit,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFF9D7BFF)],
                      ),
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Submit',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
