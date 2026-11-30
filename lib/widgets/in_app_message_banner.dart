import 'package:flutter/material.dart';
import '../router.dart';
import '../services/in_app_banner_service.dart';
import '../theme/nb_design_system.dart';

/// Global floating Neo-Brutalist notification banner rendered above all routes.
class InAppMessageBannerHost extends StatelessWidget {
  const InAppMessageBannerHost({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<InAppBannerData?>(
      valueListenable: InAppBannerService().currentBanner,
      builder: (context, banner, _) {
        final topPadding = MediaQuery.of(context).padding.top;
        return Positioned(
          top: topPadding + 10,
          left: 14,
          right: 14,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -1.2),
                  end: Offset.zero,
                ).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              );
            },
            child: banner == null
                ? const SizedBox.shrink()
                : _BannerCard(
                    key: ValueKey(banner.id),
                    banner: banner,
                  ),
          ),
        );
      },
    );
  }
}

class _BannerCard extends StatelessWidget {
  final InAppBannerData banner;

  const _BannerCard({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    final cleanName = banner.senderName.replaceFirst(RegExp(r'^@+'), '');
    final initial = cleanName.isNotEmpty ? cleanName[0].toUpperCase() : 'A';

    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) < -120) {
            InAppBannerService().dismiss();
          }
        },
        onTap: () {
          final targetRoute = banner.route;
          InAppBannerService().dismiss();
          appRouter.push(targetRoute);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: NB.cardDecoration(
            bg: NB.card,
            borderColor: NB.borderBlack,
            borderWidth: 2.5,
            radius: NB.radiusSm,
            boxShadow: NB.shadow,
          ),
          child: Row(
            children: [
              // Avatar with source accent ring
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: banner.accentColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: NB.heading(
                    size: 18,
                    color: NB.deepBlack,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Sender + source badge + message preview
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '@$cleanName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NB.heading(
                              size: 14,
                              color: NB.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: banner.accentColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: NB.borderBlack,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            banner.sourceLabel,
                            style: NB.mono(
                              size: 9,
                              weight: FontWeight.w800,
                              color: NB.deepBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      banner.messagePreview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NB.body(
                        size: 13,
                        color: NB.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Dismiss button
              GestureDetector(
                onTap: () => InAppBannerService().dismiss(),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: NB.textHint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
