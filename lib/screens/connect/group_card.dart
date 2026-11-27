import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/group_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Premium Spaces-style group card matching the Grey Out design language
class GroupCard extends StatelessWidget {
  final GroupModel group;
  const GroupCard({super.key, required this.group});

  String _groupEmoji(String? name) {
    if (name == null || name.isEmpty) return '🌐';
    const emojis = ['🏛️', '🎮', '📚', '🏳️‍🌈', '💼', '🎵', '☕', '🔬', '🎨', '🌿', '💫', '🌙'];
    int idx = 0;
    for (var c in name.codeUnits) {
      idx += c;
    }
    return emojis[idx % emojis.length];
  }

  Color _groupIconBg(String? name) {
    if (name == null || name.isEmpty) {
      return AppColors.isDarkMode ? const Color(0xFF2A2D3E) : const Color(0xFFEDE6FF);
    }
    final darkColors = [
      const Color(0xFF2A2D3E),
      const Color(0xFF1E2133),
      const Color(0xFF1A2535),
      const Color(0xFF2A1A1A),
      const Color(0xFF2A2010),
      const Color(0xFF1A2A2A),
    ];
    final lightColors = [
      const Color(0xFFEDE6FF),
      const Color(0xFFE3F2FD),
      const Color(0xFFE8F5E9),
      const Color(0xFFFCE4EC),
      const Color(0xFFFFF3E0),
      const Color(0xFFE0F7FA),
    ];
    int idx = 0;
    for (var c in name.codeUnits) {
      idx += c;
    }
    final colors = AppColors.isDarkMode ? darkColors : lightColors;
    return colors[idx % colors.length];
  }

  // Chat label — violet color
  Color get _chatLabelColor => AppColors.isDarkMode
      ? AppColors.primaryLight
      : const Color(0xFF7C3AED);

  @override
  Widget build(BuildContext context) {
    final emoji = _groupEmoji(group.groupName);
    final iconBg = _groupIconBg(group.groupName);

    return GestureDetector(
      onTap: () => context.push('/group-chat/${group.groupId}'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Emoji icon
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          group.groupName ?? 'Group',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (group.noOfMembers > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CAF50),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${group.noOfMembers} members • ${group.collegeName ?? 'all colleges'}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textHint,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Action — violet chat label
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'chat →',
                  style: AppTextStyles.label.copyWith(
                    color: _chatLabelColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
