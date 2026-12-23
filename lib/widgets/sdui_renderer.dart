import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/feature_flag_service.dart';
import '../services/remote_asset_service.dart';
import '../services/sdui_service.dart';
import '../theme/nb_design_system.dart';

/// Renders Server-Driven UI (SDUI) blocks for a given [placement].
/// Listens reactively to [SduiService.revision], [FeatureFlagService.revision],
/// and [RemoteAssetService.revision] so Admin Panel updates appear live.
class SduiSlot extends StatelessWidget {
  final String placement;
  final EdgeInsetsGeometry padding;

  const SduiSlot({
    super.key,
    required this.placement,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 4),
  });

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge([
      SduiService().revision,
      FeatureFlagService().revision,
      RemoteAssetService().revision,
    ]);

    return AnimatedBuilder(
      animation: listenable,
      builder: (context, _) {
        final blocks = SduiService().blocksForPlacement(placement);
        if (blocks.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: blocks
                .map((block) => _SduiBlockWidget(block: block))
                .toList(),
          ),
        );
      },
    );
  }
}

class _SduiBlockWidget extends StatelessWidget {
  final SduiBlock block;
  const _SduiBlockWidget({required this.block});

  Color _parseAccentColor(BuildContext context) {
    final raw = block.accentColorHex;
    if (raw != null && raw.isNotEmpty) {
      final clean = raw.replaceFirst('#', '');
      final hex = clean.length == 6 ? 'FF$clean' : clean;
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return NB.acidLime;
  }

  IconData _resolveIcon(String? name) {
    switch (name?.toLowerCase()) {
      case 'megaphone':
      case 'campaign':
        return Icons.campaign_rounded;
      case 'sparkle':
      case 'stars':
        return Icons.auto_awesome_rounded;
      case 'shield':
      case 'verified':
        return Icons.verified_user_rounded;
      case 'heart':
      case 'favorite':
        return Icons.favorite_rounded;
      case 'chat':
      case 'vent':
        return Icons.chat_bubble_rounded;
      case 'rocket':
        return Icons.rocket_launch_rounded;
      case 'warning':
        return Icons.warning_amber_rounded;
      default:
        return Icons.bolt_rounded;
    }
  }

  void _handleCta(BuildContext context, {String? route}) {
    final targetRoute = route ?? block.ctaRoute;
    if (targetRoute != null && kAllowedSduiRoutes.contains(targetRoute)) {
      context.push(targetRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (block.type) {
      case SduiComponentType.spacer:
        return SizedBox(height: block.spacingHeight);
      case SduiComponentType.announcementBanner:
        return _buildBanner(context);
      case SduiComponentType.promoCard:
        return _buildPromoCard(context);
      case SduiComponentType.quickActionRow:
        return _buildQuickActionRow(context);
    }
  }

  Widget _buildBanner(BuildContext context) {
    final accent = _parseAccentColor(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NB.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent),
            ),
            child: Icon(_resolveIcon(block.iconName), color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (block.badge != null && block.badge!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      block.badge!.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                if (block.title.isNotEmpty)
                  Text(
                    block.title,
                    style: TextStyle(
                      color: NB.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (block.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    block.subtitle,
                    style: TextStyle(
                      color: NB.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
                if (block.ctaText != null &&
                    block.ctaText!.isNotEmpty &&
                    block.ctaRoute != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _handleCta(context),
                    child: Text(
                      '${block.ctaText!} →',
                      style: TextStyle(
                        color: accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (block.dismissible)
            IconButton(
              icon: Icon(Icons.close, size: 18, color: NB.textSecondary),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () => SduiService().dismissBlock(block.id),
            ),
        ],
      ),
    );
  }

  Widget _buildPromoCard(BuildContext context) {
    final accent = _parseAccentColor(context);
    final resolvedImage = RemoteAssetService().resolveImageUrl(
      assetKey: block.imageAssetKey,
      fallbackUrl: block.imageUrl,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: NB.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NB.borderBlack, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (resolvedImage != null && resolvedImage.isNotEmpty)
            CachedNetworkImage(
              imageUrl: resolvedImage,
              height: 130,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) => const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (block.badge != null && block.badge!.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          block.badge!.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        block.title,
                        style: TextStyle(
                          color: NB.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (block.dismissible)
                      GestureDetector(
                        onTap: () => SduiService().dismissBlock(block.id),
                        child: Icon(Icons.close,
                            size: 18, color: NB.textSecondary),
                      ),
                  ],
                ),
                if (block.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    block.subtitle,
                    style: TextStyle(
                      color: NB.textSecondary,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
                if (block.ctaText != null &&
                    block.ctaText!.isNotEmpty &&
                    block.ctaRoute != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _handleCta(context),
                      child: Text(
                        block.ctaText!,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionRow(BuildContext context) {
    if (block.actions.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: block.actions.map((action) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: Icon(_resolveIcon(action.iconName),
                    size: 16, color: NB.acidLime),
                label: Text(
                  action.label,
                  style: TextStyle(
                    color: NB.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: NB.surfaceCard,
                side: BorderSide(color: NB.borderBlack),
                onPressed: action.route != null
                    ? () => _handleCta(context, route: action.route)
                    : null,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
