import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greyoutapp/screens/auth/tutorial_screen.dart';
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
        if (key == 'AssetManifest.json') {
          final manifest = {
            'assets/images/app_logo.png': ['assets/images/app_logo.png'],
          };
          return ByteData.view(
            Uint8List.fromList(utf8.encode(jsonEncode(manifest))).buffer,
          );
        }
        return null;
      });

  testWidgets('Render and capture TutorialScreen in Light Mode', (tester) async {
    AppColors.updateThemeMode(ThemeMode.light);

    final key = GlobalKey();
    tester.view.physicalSize = const Size(412 * 2.5, 960 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      AppColors.updateThemeMode(ThemeMode.dark);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: RepaintBoundary(
          key: key,
          child: const TutorialScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('WELCOME TO GREYOUT'), findsOneWidget);
    expect(find.text('CAMPUS UNIVERSE'), findsOneWidget);
    expect(find.text('Generate an untraceable anonymous alias'), findsOneWidget);

    await saveScreenshot(tester, key, 'tutorial_light_mode_slide1.png');

    // Slide 2: Vent Out
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('VENT OUT ROOMS'), findsOneWidget);
    expect(find.text('1-ON-1 SAFE SPACE'), findsOneWidget);
    await saveScreenshot(tester, key, 'tutorial_light_mode_slide2.png');

    // Slide 3: Atrium Matching
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('ATRIUM MATCHING'), findsOneWidget);
    expect(find.text('BLIND DATING & VIBES'), findsOneWidget);
    await saveScreenshot(tester, key, 'tutorial_light_mode_slide3.png');
  });
}
