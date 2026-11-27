import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';
import 'theme/app_colors.dart';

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
          title: 'Amygz',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: routerConfig,
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            final overlayStyle = AppTheme.systemUiOverlayStyleFor(brightness);

            SystemChrome.setSystemUIOverlayStyle(overlayStyle);

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}
