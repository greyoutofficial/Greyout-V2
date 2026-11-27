import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greyoutapp/screens/auth/guidelines_screen.dart';
import 'package:greyoutapp/screens/auth/terms_screen.dart';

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
          };
          final encoded = const StandardMessageCodec().encodeMessage(manifest);
          return encoded;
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
          };
          return ByteData.view(
            Uint8List.fromList(utf8.encode(jsonEncode(manifest))).buffer,
          );
        }
        return null;
      });

  testWidgets('Render and capture GuidelinesScreen slide 1 and terms', (tester) async {
    tester.view.physicalSize = const Size(400 * 2.0, 840 * 2.0);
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
          child: const GuidelinesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('⚡ WELCOME TO GREYOUT'), findsOneWidget);
    expect(find.text('YOUR CAMPUS,\nBUT ANONYMOUS'), findsOneWidget);
    expect(find.text('STEP 01 / 04'), findsOneWidget);

    await saveScreenshot(tester, key, 'guidelines_slide_1.png');

    // Slide 2: Home Feed
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('🏠 HOME FEED'), findsOneWidget);
    expect(find.text('POST ANYTHING,\nSTAY GREY'), findsOneWidget);
    await saveScreenshot(tester, key, 'guidelines_slide_2.png');

    // Slide 3: Atrium
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('💫 ATRIUM'), findsOneWidget);
    expect(find.text('MEET SOMEONE\nFOR REAL'), findsOneWidget);
    await saveScreenshot(tester, key, 'guidelines_slide_3.png');

    // Slide 4: Vent Out (Final slide)
    await tester.tap(find.text('NEXT →'));
    await tester.pumpAndSettle();
    expect(find.text('🗣️ VENT OUT'), findsOneWidget);
    expect(find.text("LET'S GO ✦"), findsOneWidget);
    await saveScreenshot(tester, key, 'guidelines_slide_4.png');

    // Test Terms Screen
    final termsKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: termsKey,
          child: const TermsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TERMS & CONDITIONS'), findsOneWidget);
    await saveScreenshot(tester, termsKey, 'terms_screen.png');
  });
}
