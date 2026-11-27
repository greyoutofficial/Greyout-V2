import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greyoutapp/theme/nb_design_system.dart';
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

Widget buildPostOptionsSheetPreview() {
  return Container(
    decoration: BoxDecoration(
      color: NB.surfaceCard,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      border: Border.all(color: NB.borderBlack, width: 2.5),
      boxShadow: const [
        BoxShadow(
          color: NB.borderBlack,
          offset: Offset(0, -4),
          blurRadius: 0,
        ),
      ],
    ),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: NB.borderBlack,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            // Header badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const NBTiltPill(
                  label: 'POST ACTIONS',
                  bg: NB.acidLime,
                  textColor: NB.deepBlack,
                  angleRadians: -0.015,
                ),
                Text(
                  '02 OPTIONS',
                  style: NB.mono(
                    size: 10,
                    color: NB.textSecondary,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Edit option
            _testOptionTile(
              icon: Icons.edit_rounded,
              label: 'EDIT POST',
              subtitle: 'Modify your post content',
              badgeColor: NB.electricPurple,
              iconColor: Colors.white,
            ),
            const SizedBox(height: 12),
            // Delete option
            _testOptionTile(
              icon: Icons.delete_outline_rounded,
              label: 'DELETE POST',
              subtitle: 'Permanently remove this post',
              badgeColor: NB.hotPink,
              iconColor: Colors.white,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _testOptionTile({
  required IconData icon,
  required String label,
  required String subtitle,
  required Color badgeColor,
  required Color iconColor,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: NB.surfaceContainer,
      borderRadius: NB.radiusSm,
      border: Border.all(color: NB.borderBlack, width: 2),
      boxShadow: NB.shadowSm,
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: NB.radiusSm,
            border: Border.all(color: NB.borderBlack, width: 2),
            boxShadow: const [
              BoxShadow(
                color: NB.borderBlack,
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Icon(icon, size: 22, color: iconColor),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: NB.heading(
                  size: 14,
                  color: NB.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: NB.mono(
                  size: 11,
                  color: NB.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: NB.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: NB.borderBlack, width: 1.5),
          ),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 14,
            color: NB.textPrimary,
          ),
        ),
      ],
    ),
  );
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

  testWidgets('Capture Post Options Bottom Sheet Neo-Brutalist', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 400 * 2.0);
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
        home: Scaffold(
          backgroundColor: const Color(0xFF0D0D11),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: RepaintBoundary(
              key: key,
              child: buildPostOptionsSheetPreview(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await saveScreenshot(tester, key, 'my_posts_options_sheet.png');
  });
}
