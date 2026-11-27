import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greyoutapp/screens/auth/create_profile_screen.dart';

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
            'assets/avatars/avatar1.png': ['assets/avatars/avatar1.png'],
            'assets/avatars/avatar3.png': ['assets/avatars/avatar3.png'],
          };
          return ByteData.view(
            Uint8List.fromList(utf8.encode(jsonEncode(manifest))).buffer,
          );
        }
        return null;
      });

  testWidgets('Capture CreateProfileScreen Neo-Brutalist design', (tester) async {
    final key = GlobalKey();
    tester.view.physicalSize = const Size(412 * 2.5, 960 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: RepaintBoundary(
          key: key,
          child: const CreateProfileScreen(),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));
    await saveScreenshot(tester, key, 'create_profile_screen.png');

    // Type a custom name to verify dynamic 1st letter glance avatar update
    await tester.enterText(find.byType(TextField), 'CyberPhantom');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('C'), findsWidgets);
    await saveScreenshot(tester, key, 'create_profile_screen_typed.png');

    // Tap the dice button to test the 3D rolling animation
    await tester.tap(find.text('🎲'));
    // Pump mid-animation (e.g. 250ms into the roll)
    await tester.pump(const Duration(milliseconds: 250));
    await saveScreenshot(tester, key, 'create_profile_dice_rolling.png');

    // Settle the roll to complete
    await tester.pump(const Duration(milliseconds: 500));
    await saveScreenshot(tester, key, 'create_profile_dice_landed.png');
  });
}
