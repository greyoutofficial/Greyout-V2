import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greyoutapp/theme/atrium_colors.dart';
import 'package:greyoutapp/models/behaviour_rating_model.dart';
import 'package:greyoutapp/widgets/user_behaviour_rating_dialog.dart';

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
            'google_fonts/Syne-ExtraBold.ttf': <Object?>[],
            'google_fonts/Syne-Bold.ttf': <Object?>[],
            'google_fonts/Syne-Regular.ttf': <Object?>[],
            'google_fonts/DMSans-Regular.ttf': <Object?>[],
            'google_fonts/DMSans-Bold.ttf': <Object?>[],
            'google_fonts/DMSans-Medium.ttf': <Object?>[],
            'google_fonts/DMSans-SemiBold.ttf': <Object?>[],
            'google_fonts/DMSans-ExtraBold.ttf': <Object?>[],
          };
          return const StandardMessageCodec().encodeMessage(manifest);
        }
        if (key == 'AssetManifest.json') {
          final manifest = {
            'google_fonts/Syne-ExtraBold.ttf': ['google_fonts/Syne-ExtraBold.ttf'],
            'google_fonts/Syne-Bold.ttf': ['google_fonts/Syne-Bold.ttf'],
            'google_fonts/Syne-Regular.ttf': ['google_fonts/Syne-Regular.ttf'],
            'google_fonts/DMSans-Regular.ttf': ['google_fonts/DMSans-Regular.ttf'],
            'google_fonts/DMSans-Bold.ttf': ['google_fonts/DMSans-Bold.ttf'],
            'google_fonts/DMSans-Medium.ttf': ['google_fonts/DMSans-Medium.ttf'],
            'google_fonts/DMSans-SemiBold.ttf': ['google_fonts/DMSans-SemiBold.ttf'],
            'google_fonts/DMSans-ExtraBold.ttf': ['google_fonts/DMSans-ExtraBold.ttf'],
          };
          return ByteData.view(Uint8List.fromList(utf8.encode(jsonEncode(manifest))).buffer);
        }
        return null;
      });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 1: Atrium Direct Match Idle Screen
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Atrium Direct Match Screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AtriumColors.mainBackground,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: AtriumColors.mainBackground,
            body: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AtriumColors.secondarySurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AtriumColors.borders),
                            boxShadow: [
                              BoxShadow(
                                color: AtriumColors.primaryText.withValues(
                                  alpha: 0.04,
                                ),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            size: 16,
                            color: AtriumColors.primaryText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        ShaderMask(
                          shaderCallback:
                              (bounds) => const LinearGradient(
                                colors: [
                                  AtriumColors.interactiveAccent,
                                  AtriumColors.premiumAccent,
                                ],
                              ).createShader(bounds),
                          child: Text(
                            'Atrium',
                            style: GoogleFonts.syne(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          height: 36,
                          width: 36,
                          decoration: BoxDecoration(
                            color: AtriumColors.secondarySurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AtriumColors.borders),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            size: 17,
                            color: AtriumColors.interactiveAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AtriumColors.secondarySurface,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: AtriumColors.borders),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.male_rounded,
                                size: 16,
                                color: AtriumColors.interactiveAccent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Male',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AtriumColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Hero Banner
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                colors: [
                                  AtriumColors.primaryAccent.withValues(
                                    alpha: 0.45,
                                  ),
                                  AtriumColors.secondarySurface,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(color: AtriumColors.borders),
                              boxShadow: [
                                BoxShadow(
                                  color: AtriumColors.primaryText.withValues(
                                    alpha: 0.04,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [
                                        AtriumColors.interactiveAccent,
                                        AtriumColors.premiumAccent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AtriumColors.interactiveAccent
                                            .withValues(alpha: 0.35),
                                        blurRadius: 16,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.favorite_rounded,
                                    size: 30,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Find Your Match',
                                        style: GoogleFonts.syne(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: AtriumColors.primaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Instant direct pairing with verified students on your exact wavelength.',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                          color: AtriumColors.secondaryText,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Vibe Survey Status Card
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AtriumColors.secondarySurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AtriumColors.borders),
                              boxShadow: [
                                BoxShadow(
                                  color: AtriumColors.primaryText.withValues(
                                    alpha: 0.03,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AtriumColors.primaryAccent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome,
                                        size: 16,
                                        color: AtriumColors.interactiveAccent,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Vibe Profile Active',
                                            style: GoogleFonts.syne(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AtriumColors.primaryText,
                                            ),
                                          ),
                                          Text(
                                            '7/7 Questions Answered',
                                            style: GoogleFonts.dmSans(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: AtriumColors.secondaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'Edit Vibe',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AtriumColors.interactiveAccent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Compatibility is calculated across meme lore, conversation tempo, humour style, thinking patterns, and core interests.',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: AtriumColors.secondaryText,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Trust Badges
                          Row(
                            children: [
                              (
                                Icons.verified_user_rounded,
                                'Verified',
                              ),
                              (
                                Icons.visibility_off_rounded,
                                'Anonymous',
                              ),
                              (
                                Icons.favorite_border_rounded,
                                'Direct Match',
                              ),
                            ].map((b) {
                              return Expanded(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AtriumColors.secondarySurface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AtriumColors.borders,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        b.$1,
                                        size: 20,
                                        color: AtriumColors.interactiveAccent,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        b.$2,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AtriumColors.primaryText,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 36),

                          // Start Match Button
                          Container(
                            height: 58,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              gradient: const LinearGradient(
                                colors: [
                                  AtriumColors.interactiveAccent,
                                  AtriumColors.premiumAccent,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AtriumColors.interactiveAccent
                                      .withValues(alpha: 0.35),
                                  blurRadius: 18,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.favorite_rounded,
                                  size: 22,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Find My Match',
                                  style: GoogleFonts.syne(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          Center(
                            child: Text(
                              'Direct, automated matching based on your 7-question survey',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AtriumColors.secondaryText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'atrium_categories_screen.png');
    await saveScreenshot(tester, repaintKey, 'atrium_direct_match_screen.png');
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 2: Atrium Searching Radar Screen
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Atrium Searching Radar Screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AtriumColors.mainBackground,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: AtriumColors.mainBackground,
            body: SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer radar wave
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AtriumColors.interactiveAccent.withValues(
                                alpha: 0.15,
                              ),
                              width: 1.5,
                            ),
                          ),
                        ),
                        // Middle radar wave
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AtriumColors.interactiveAccent.withValues(
                                alpha: 0.25,
                              ),
                              width: 2.0,
                            ),
                          ),
                        ),
                        // Inner wave
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AtriumColors.primaryAccent.withValues(
                              alpha: 0.4,
                            ),
                            border: Border.all(
                              color: AtriumColors.interactiveAccent.withValues(
                                alpha: 0.4,
                              ),
                              width: 2,
                            ),
                          ),
                        ),
                        // Center Heart
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                AtriumColors.interactiveAccent,
                                AtriumColors.premiumAccent,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AtriumColors.interactiveAccent
                                    .withValues(alpha: 0.45),
                                blurRadius: 20,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),

                    Text(
                      'Finding Your Match...',
                      style: GoogleFonts.syne(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AtriumColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      'Scanning active verified students & matching vibes',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AtriumColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 36),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AtriumColors.secondarySurface,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AtriumColors.borders),
                        boxShadow: [
                          BoxShadow(
                            color: AtriumColors.primaryText.withValues(
                              alpha: 0.03,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AtriumColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'atrium_users_screen.png');
    await saveScreenshot(
      tester,
      repaintKey,
      'atrium_searching_radar_screen.png',
    );
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 3: Atrium Matched Screen
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Atrium Matched Screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AtriumColors.mainBackground,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: AtriumColors.mainBackground,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Celebration Heart
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              AtriumColors.interactiveAccent,
                              AtriumColors.premiumAccent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AtriumColors.interactiveAccent.withValues(
                                alpha: 0.4,
                              ),
                              blurRadius: 24,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text(
                        "It's a Match!",
                        style: GoogleFonts.syne(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AtriumColors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Text(
                        'Connecting you directly to your vibe match',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: AtriumColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Peer Matched Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AtriumColors.secondarySurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AtriumColors.borders),
                          boxShadow: [
                            BoxShadow(
                              color: AtriumColors.primaryText.withValues(
                                alpha: 0.05,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    AtriumColors.interactiveAccent,
                                    AtriumColors.premiumAccent,
                                  ],
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'V',
                                style: GoogleFonts.syne(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'VelvetStar',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AtriumColors.primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtriumColors.primaryAccent,
                                      borderRadius: BorderRadius.circular(100),
                                      border: Border.all(
                                        color: AtriumColors.borders,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.auto_awesome,
                                          size: 12,
                                          color: AtriumColors.interactiveAccent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '96% Compatibility',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AtriumColors.premiumAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AtriumColors.interactiveAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Starting secure anonymous session...',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AtriumColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 32),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AtriumColors.secondarySurface,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: AtriumColors.borders),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AtriumColors.secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'atrium_waiting_screen.png');
    await saveScreenshot(tester, repaintKey, 'atrium_matched_screen.png');
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 4: Atrium Survey Screen ("Let's Find Your Vibe")
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Atrium Survey Screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    final options = [
      (
        'chronically_online',
        'Chronically Online',
        'Deep absurdist humor, niche TikTok/Reels lore, and surreal memes.',
        '🌐',
      ),
      (
        'relatable_mainstream',
        'Relatable & Viral',
        'Classic Twitter/X screenshots, witty Reels, and trending pop-culture memes.',
        '📱',
      ),
      (
        'wholesome_nostalgic',
        'Wholesome & Nostalgic',
        'Animal videos, nostalgic 2010s throwbacks, and heartwarming humor.',
        '🐶',
      ),
      (
        'casual_observer',
        'Casual Observer',
        "I laugh when a friend sends one, but I don't obsess over meme trends.",
        '👀',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AtriumColors.mainBackground,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: AtriumColors.mainBackground,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AtriumColors.primaryText,
                size: 20,
              ),
              title: Text(
                "Let's Find Your Vibe",
                style: GoogleFonts.syne(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AtriumColors.primaryText,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AtriumColors.primaryAccent,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AtriumColors.borders),
                      ),
                      child: Text(
                        '1 of 7',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AtriumColors.premiumAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: const LinearProgressIndicator(
                      value: 1 / 7,
                      backgroundColor: AtriumColors.borders,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AtriumColors.interactiveAccent,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AtriumColors.primaryAccent.withValues(
                                    alpha: 0.45,
                                  ),
                                  AtriumColors.secondarySurface,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AtriumColors.borders),
                              boxShadow: [
                                BoxShadow(
                                  color: AtriumColors.primaryText.withValues(
                                    alpha: 0.03,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Meme Lore & Internet Culture',
                                  style: GoogleFonts.syne(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AtriumColors.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'How deep down the rabbit hole are your meme references?',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13,
                                    color: AtriumColors.secondaryText,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'SELECT YOUR PREFERENCE',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              color: AtriumColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...options.map((opt) {
                            final isSelected = opt.$1 == 'chronically_online';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color:
                                    isSelected
                                        ? AtriumColors.primaryAccent
                                        : AtriumColors.secondarySurface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      isSelected
                                          ? AtriumColors.interactiveAccent
                                          : AtriumColors.borders,
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        isSelected
                                            ? AtriumColors.interactiveAccent
                                                .withValues(alpha: 0.15)
                                            : AtriumColors.primaryText
                                                .withValues(alpha: 0.02),
                                    blurRadius: isSelected ? 8 : 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.$4,
                                    style: const TextStyle(fontSize: 26),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          opt.$2,
                                          style: GoogleFonts.dmSans(
                                            fontSize: 15,
                                            fontWeight:
                                                isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                            color: AtriumColors.primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          opt.$3,
                                          style: GoogleFonts.dmSans(
                                            fontSize: 12,
                                            color: AtriumColors.secondaryText,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            isSelected
                                                ? AtriumColors.interactiveAccent
                                                : AtriumColors.borders,
                                        width: 1.5,
                                      ),
                                      color:
                                          isSelected
                                              ? AtriumColors.interactiveAccent
                                              : Colors.transparent,
                                    ),
                                    child:
                                        isSelected
                                            ? const Icon(
                                              Icons.check,
                                              size: 14,
                                              color: Colors.white,
                                            )
                                            : null,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: AtriumColors.secondarySurface,
                      border: Border(
                        top: BorderSide(color: AtriumColors.borders),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              gradient: const LinearGradient(
                                colors: [
                                  AtriumColors.interactiveAccent,
                                  AtriumColors.premiumAccent,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AtriumColors.interactiveAccent
                                      .withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Next Question',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'atrium_survey_screen.png');
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 5: Modernized Profile Screen with Behaviour Rating
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Profile Screen with Behaviour Rating', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    const bg = Color(0xFF0A0A10);
    const cardBg = Color(0xFF161424);
    const border = Color(0xFF2A2538);
    const purple = Color(0xFF7C4DFF);
    const textSecondary = Color(0xFF9286A7);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: bg,
            body: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Profile',
                            style: GoogleFonts.syne(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: border),
                            ),
                            child: const Icon(
                              Icons.settings_outlined,
                              size: 20,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Avatar
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: cardBg,
                              border: Border.all(color: purple, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: purple.withValues(alpha: 0.3),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'V',
                              style: GoogleFonts.syne(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF22C55E),
                              ),
                              child: const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Anonymous Name & Verification Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'VelvetEcho',
                          style: GoogleFonts.syne(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Bio
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        'Late-night philosophical conversations, indie acoustics & zero judgment.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Behaviour Rating Badge (Modernized)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: purple.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '4.9 · Exceptional Vibe',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 13,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Modernized Stats Row
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            _buildStatItem('Posts', '18'),
                            _buildStatDivider(border),
                            _buildStatItem('Streak', '12 🔥'),
                            _buildStatDivider(border),
                            _buildStatItem('Behaviour', '4.9 ★'),
                            _buildStatDivider(border),
                            _buildStatItem('Status', 'Verified ✓'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Profile Navigation Cards
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          _buildProfileMenuTile(
                            icon: Icons.shield_outlined,
                            iconColor: const Color(0xFF22C55E),
                            title: 'Atrium ID Verification',
                            subtitle: 'Student ID verified & approved',
                            border: border,
                            cardBg: cardBg,
                            textSecondary: textSecondary,
                          ),
                          const SizedBox(height: 12),
                          _buildProfileMenuTile(
                            icon: Icons.favorite_border_rounded,
                            iconColor: const Color(0xFFB9798C),
                            title: 'My Vibe Survey',
                            subtitle: '7/7 dimensions complete',
                            border: border,
                            cardBg: cardBg,
                            textSecondary: textSecondary,
                          ),
                          const SizedBox(height: 12),
                          _buildProfileMenuTile(
                            icon: Icons.history_rounded,
                            iconColor: purple,
                            title: 'Conversation History',
                            subtitle: '24 past anonymous connections',
                            border: border,
                            cardBg: cardBg,
                            textSecondary: textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'profile_screen.png');
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 6: Behaviour Rating Transparency Dialog
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Behaviour Rating Dialog', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    const rating = BehaviourRatingModel(
      averageScore: 4.88,
      totalRatings: 18,
      positiveRatings: 17,
      neutralRatings: 1,
      negativeRatings: 0,
      status: 'active',
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: const Color(0xFF0A0A10).withValues(alpha: 0.8),
            body: Align(
              alignment: Alignment.bottomCenter,
              child: UserBehaviourRatingDialog(
                rating: rating,
                username: 'VelvetEcho',
                isMe: true,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'behaviour_rating_dialog.png');
  });

  // ═════════════════════════════════════════════════════════════════════════
  // SCREENSHOT 7: Post-Conversation Rating Sheet
  // ═════════════════════════════════════════════════════════════════════════
  testWidgets('Capture Post-Conversation Rating Sheet', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintKey = GlobalKey();

    const bg = Color(0xFF161424);
    const border = Color(0xFF2A2538);
    const textSecondary = Color(0xFF9286A7);

    final options = [
      (
        'great_vibe',
        'Great Vibe (+1)',
        'Fun, polite, respectful, and great energy',
        '🌸',
        const Color(0xFF22C55E),
      ),
      (
        'neutral',
        'Okay (Neutral)',
        'Ordinary conversation or brief interaction',
        '😐',
        const Color(0xFFF59E0B),
      ),
      (
        'uncomfortable',
        'Uncomfortable (-1)',
        'Rude, disrespectful, or made me uncomfortable',
        '⚠️',
        const Color(0xFFEF4444),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: RepaintBoundary(
          key: repaintKey,
          child: Scaffold(
            backgroundColor: const Color(0xFF0A0A10).withValues(alpha: 0.8),
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border.all(color: border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFB9798C).withValues(
                              alpha: 0.15,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Text('✨', style: TextStyle(fontSize: 22)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rate Your Conversation',
                                style: GoogleFonts.syne(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'How was your experience chatting with VelvetEcho?',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    ...options.map((opt) {
                      final isSelected = opt.$1 == 'great_vibe';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? opt.$5.withValues(alpha: 0.12)
                              : const Color(0xFF0F0E17),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? opt.$5 : border,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(opt.$4, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.$2,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected ? opt.$5 : Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    opt.$3,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle, color: opt.$5, size: 20),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F0E17),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            size: 16,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ratings are 100% anonymous & protected against spam or retaliation.',
                              style: GoogleFonts.dmSans(
                                fontSize: 11.5,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7C4DFF), Color(0xFF5E35B1)],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Submit Feedback',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await saveScreenshot(tester, repaintKey, 'post_conversation_sheet.png');
  });
}

Widget _buildStatItem(String label, String value) {
  return Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: GoogleFonts.syne(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            color: const Color(0xFF9286A7),
          ),
        ),
      ],
    ),
  );
}

Widget _buildStatDivider(Color border) {
  return Container(width: 1, height: 28, color: border);
}

Widget _buildProfileMenuTile({
  required IconData icon,
  required Color iconColor,
  required String title,
  required String subtitle,
  required Color border,
  required Color cardBg,
  required Color textSecondary,
}) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: iconColor.withValues(alpha: 0.12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: textSecondary, size: 20),
      ],
    ),
  );
}
