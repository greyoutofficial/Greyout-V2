import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greyoutapp/screens/auth/auth_screen.dart';
import 'package:greyoutapp/theme/app_colors.dart';

Future<void> saveScreenshot(
  WidgetTester tester,
  GlobalKey key,
  String filename,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();

    const outputDir =
        r'C:\Users\ASUS\.gemini\antigravity\brain\20689a25-6493-45a8-a713-4ae08efb0af9';
    File('$outputDir/$filename').writeAsBytesSync(bytes);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({});

  final fontFile = File(r'C:\Windows\Fonts\segoeui.ttf');
  final fontBytes = fontFile.readAsBytesSync();

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (ByteData? message) async {
        if (message == null) return null;
        final key = utf8.decode(message.buffer.asUint8List());
        if (key.endsWith('.ttf') || key.endsWith('.otf')) {
          return ByteData.view(fontBytes.buffer);
        }
        if (key == 'AssetManifest.bin') {
          final manifest = <String, Object?>{
            'google_fonts/SpaceGrotesk-Bold.ttf': <Object?>[],
            'google_fonts/SpaceGrotesk-SemiBold.ttf': <Object?>[],
            'google_fonts/SpaceGrotesk-Regular.ttf': <Object?>[],
            'google_fonts/SpaceGrotesk-Medium.ttf': <Object?>[],
            'google_fonts/PlusJakartaSans-Bold.ttf': <Object?>[],
            'google_fonts/PlusJakartaSans-SemiBold.ttf': <Object?>[],
            'google_fonts/PlusJakartaSans-Medium.ttf': <Object?>[],
            'google_fonts/PlusJakartaSans-Regular.ttf': <Object?>[],
            'google_fonts/SpaceMono-Regular.ttf': <Object?>[],
            'google_fonts/SpaceMono-Bold.ttf': <Object?>[],
            'google_fonts/Syne-Bold.ttf': <Object?>[],
            'google_fonts/Syne-ExtraBold.ttf': <Object?>[],
          };
          final encoded = const StandardMessageCodec().encodeMessage(manifest);
          return encoded;
        }
        return null;
      });

  testWidgets('Capture Auth Screen in Light Mode', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      AppColors.updateThemeMode(ThemeMode.dark);
    });

    AppColors.updateThemeMode(ThemeMode.light);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.light(),
        home: RepaintBoundary(
          key: key,
          child: const AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await saveScreenshot(tester, key, 'auth_screen_light_mode.png');
  });

  testWidgets('Capture Auth Screen Sign Up tab', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 950 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    AppColors.updateThemeMode(ThemeMode.dark);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: RepaintBoundary(
          key: key,
          child: const AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap to expand email fallback
    final expandBtn = find.textContaining('CONTINUE WITH EMAIL');
    if (expandBtn.evaluate().isNotEmpty) {
      await tester.tap(expandBtn);
      await tester.pumpAndSettle();
    }

    // Tap SIGN UP tab
    final signUpTab = find.text('SIGN UP');
    if (signUpTab.evaluate().isNotEmpty) {
      await tester.tap(signUpTab);
      await tester.pumpAndSettle();
    }

    await saveScreenshot(tester, key, 'auth_screen_signup.png');
  });
}
