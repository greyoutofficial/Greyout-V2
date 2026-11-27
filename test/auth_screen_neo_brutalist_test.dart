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
import 'package:greyoutapp/screens/auth/tutorial_screen.dart';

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
            'google_fonts/DMSans-Regular.ttf': <Object?>[],
            'google_fonts/DMSans-Medium.ttf': <Object?>[],
            'google_fonts/DMSans-Bold.ttf': <Object?>[],
          };
          return const StandardMessageCodec().encodeMessage(manifest);
        }
        if (key == 'AssetManifest.json') {
          final manifest = {
            'google_fonts/SpaceGrotesk-Bold.ttf': ['google_fonts/SpaceGrotesk-Bold.ttf'],
            'google_fonts/SpaceGrotesk-SemiBold.ttf': ['google_fonts/SpaceGrotesk-SemiBold.ttf'],
            'google_fonts/SpaceGrotesk-Regular.ttf': ['google_fonts/SpaceGrotesk-Regular.ttf'],
            'google_fonts/SpaceGrotesk-Medium.ttf': ['google_fonts/SpaceGrotesk-Medium.ttf'],
            'google_fonts/PlusJakartaSans-Bold.ttf': ['google_fonts/PlusJakartaSans-Bold.ttf'],
            'google_fonts/PlusJakartaSans-SemiBold.ttf': ['google_fonts/PlusJakartaSans-SemiBold.ttf'],
            'google_fonts/PlusJakartaSans-Medium.ttf': ['google_fonts/PlusJakartaSans-Medium.ttf'],
            'google_fonts/PlusJakartaSans-Regular.ttf': ['google_fonts/PlusJakartaSans-Regular.ttf'],
            'google_fonts/SpaceMono-Regular.ttf': ['google_fonts/SpaceMono-Regular.ttf'],
            'google_fonts/SpaceMono-Bold.ttf': ['google_fonts/SpaceMono-Bold.ttf'],
            'google_fonts/Syne-Bold.ttf': ['google_fonts/Syne-Bold.ttf'],
            'google_fonts/Syne-ExtraBold.ttf': ['google_fonts/Syne-ExtraBold.ttf'],
            'google_fonts/DMSans-Regular.ttf': ['google_fonts/DMSans-Regular.ttf'],
            'google_fonts/DMSans-Medium.ttf': ['google_fonts/DMSans-Medium.ttf'],
            'google_fonts/DMSans-Bold.ttf': ['google_fonts/DMSans-Bold.ttf'],
          };
          return ByteData.view(
            Uint8List.fromList(utf8.encode(jsonEncode(manifest))).buffer,
          );
        }
        return null;
      });

  testWidgets('Capture Auth Screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: const AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await saveScreenshot(tester, key, 'auth_screen_current.png');
  });

  testWidgets('Capture Tutorial Screen Atrium slide', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: const TutorialScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Advance to slide 3 (index 2: Atrium Matching)
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('VENT OUT ROOMS'), findsOneWidget);

    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();

    expect(find.text('ATRIUM MATCHING'), findsOneWidget);
    expect(find.text('BLIND DATING & VIBES'), findsOneWidget);
    expect(find.text('GET STARTED ✦'), findsOneWidget);

    await saveScreenshot(tester, key, 'tutorial_atrium_slide.png');
  });
}
