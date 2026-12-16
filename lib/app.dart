import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';
import 'theme/app_colors.dart';
import 'widgets/in_app_message_banner.dart';

class AmygzApp extends StatelessWidget {
  final RouterConfig<Object> routerConfig;

  AmygzApp({
    super.key,
    RouterConfig<Object>? routerConfig,
  }) : routerConfig = routerConfig ?? appRouter;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeModeController.instance,
      builder: (context, themeMode, child) {
        AppColors.updateThemeMode(themeMode);

        return MaterialApp.router(
          title: 'GreyOut',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: routerConfig,
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            final overlayStyle = AppTheme.systemUiOverlayStyleFor(brightness);

            SystemChrome.setSystemUIOverlayStyle(overlayStyle);

            Widget content = AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  const InAppMessageBannerHost(),
                ],
              ),
            );

            if (kIsWeb) {
              final mq = MediaQuery.of(context);
              if (mq.size.width > 640) {
                const double frameWidth = 480;
                content = Container(
                  color: brightness == Brightness.dark
                      ? const Color(0xFF0A0A0F)
                      : const Color(0xFFEDE8DC),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Container(
                    width: frameWidth,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.black, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF7C3AED),
                          offset: Offset(8, 8),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: MediaQuery(
                      data: mq.copyWith(
                        size: Size(frameWidth, mq.size.height - 32),
                      ),
                      child: content,
                    ),
                  ),
                );
              }
            }

            return content;
          },
        );
      },
    );
  }
}
