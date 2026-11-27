import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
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

Widget buildSplashScreenPreview() {
  return Scaffold(
    backgroundColor: NB.surfaceBase,
    body: SafeArea(
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              // Slanted Underground Badge over Stacked Logo Block
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 26),
                      decoration: BoxDecoration(
                        color: NB.surfaceLowest,
                        borderRadius: NB.radiusSm,
                        border: Border.all(color: NB.electricPurple, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x997C3AED),
                            blurRadius: 20,
                            spreadRadius: 0,
                          ),
                          BoxShadow(
                            color: NB.electricPurple,
                            offset: Offset(6, 6),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'grey',
                            style: NB.display(size: 64, color: Colors.white)
                                .copyWith(letterSpacing: 1.5, height: 0.9),
                          ),
                          Text(
                            'out',
                            style: NB.display(size: 64, color: NB.acidLime)
                                .copyWith(letterSpacing: 1.5, height: 0.9),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: 64,
                            height: 3,
                            color: NB.hotPinkContainer,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'ZERO-LOG ANONYMOUS PROTOCOL',
                            style: NB.mono(
                              size: 10,
                              color: NB.textSecondary,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Positioned(
                      top: -16,
                      right: -10,
                      child: NBTiltPill(
                        label: '100% RAW // ANON',
                        bg: NB.acidLime,
                        textColor: NB.deepBlack,
                        icon: Icons.bolt_rounded,
                        angleRadians: -0.04,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'INITIALIZING ENCRYPTED NODE...',
                      style: NB.mono(size: 10, color: NB.textHint),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 160,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: NB.radiusXs,
                          border: Border.all(color: NB.borderBlack, width: 2),
                        ),
                        child: LinearProgressIndicator(
                          value: 0.65,
                          backgroundColor: NB.surfaceContainer,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(NB.acidLime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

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

  testWidgets('Capture SplashScreen Centered', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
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
          child: buildSplashScreenPreview(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await saveScreenshot(tester, key, 'splash_screen_centered.png');
  });
}
