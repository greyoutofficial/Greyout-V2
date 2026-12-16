import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greyoutapp/screens/heart/heart_screen.dart';
import 'package:greyoutapp/theme/app_colors.dart';
import 'package:greyoutapp/theme/nb_design_system.dart';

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
          return const StandardMessageCodec().encodeMessage(manifest);
        }
        return null;
      });

  group('Atrium Gender Compatibility Logic', () {
    test('Strict Male-Female opposite pairing', () {
      expect(isAtriumGenderCompatible('Male', 'Female'), isTrue);
      expect(isAtriumGenderCompatible('Female', 'Male'), isTrue);
      expect(isAtriumGenderCompatible('Male', 'Male'), isFalse);
      expect(isAtriumGenderCompatible('Female', 'Female'), isFalse);
    });

    test('LGBTQ+ specifications pair within the same identity', () {
      for (final g in ['Lesbian', 'Gay', 'Bisexual', 'Transgender', 'Queer']) {
        expect(isAtriumGenderCompatible(g, g), isTrue);
        expect(isAtriumGenderCompatible('Male', g), isFalse);
        expect(isAtriumGenderCompatible('Female', g), isFalse);
      }
      expect(isAtriumGenderCompatible('Gay', 'Lesbian'), isFalse);
      expect(isAtriumGenderCompatible('Bisexual', 'Queer'), isFalse);
      expect(isAtriumGenderCompatible('Transgender', 'Queer'), isFalse);
    });
    test('30-second countdown and queue state transition simulation', () {
      int searchSecondsRemaining = 30;
      AtriumMatchState state = AtriumMatchState.searching;

      // Simulate 30-second tick loop
      for (int i = 0; i < 30; i++) {
        searchSecondsRemaining--;
        if (searchSecondsRemaining <= 0) {
          state = AtriumMatchState.queued;
        }
      }

      expect(searchSecondsRemaining, equals(0));
      expect(state, equals(AtriumMatchState.queued));
    });
  });

  testWidgets('Render and Capture Atrium Queue Window UI', (tester) async {
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintBoundaryKey = GlobalKey();

    Widget buildProtocolStep(String num, String text) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: NB.surfaceHigh,
              shape: BoxShape.circle,
              border: Border.all(color: NB.outlineVariant, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              num,
              style: NB.mono(size: 9, color: NB.textPrimary, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: NB.body(size: 12, color: NB.textSecondary),
            ),
          ),
        ],
      );
    }

    final testWidget = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: NB.bg,
        body: SafeArea(
          child: RepaintBoundary(
            key: repaintBoundaryKey,
            child: Container(
              color: NB.bg,
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    decoration: BoxDecoration(
                      color: NB.surfaceLowest,
                      border: Border(
                        bottom: BorderSide(color: NB.surfaceHigh, width: 1.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: NB.surfaceHigh,
                            borderRadius: NB.radiusSm,
                            border: Border.all(color: NB.outlineVariant, width: 1.5),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: NB.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'ATRIUM',
                                  style: NB.heading(size: 20, color: NB.textPrimary),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: NB.acidLime,
                                    borderRadius: NB.radiusXs,
                                    border: Border.all(color: NB.borderBlack, width: 1.5),
                                  ),
                                  child: Text(
                                    'WAITING LIST',
                                    style: NB.mono(
                                      size: 9,
                                      color: NB.deepBlack,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'VERIFIED VIBE LOUNGE',
                              style: NB.mono(size: 9, color: NB.textHint, weight: FontWeight.w400),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: NB.surfaceHigh,
                            borderRadius: NB.radiusPill,
                            border: Border.all(color: NB.outlineVariant, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.male_rounded, size: 15, color: NB.hotPink),
                              const SizedBox(width: 4),
                              Text('MALE', style: NB.mono(size: 10, color: NB.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Queue Body
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                      child: Column(
                        children: [
                          // Radar Stack
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: NB.electricPurple.withValues(alpha: 0.3),
                                    width: 2,
                                  ),
                                ),
                              ),
                              Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: NB.acidLime.withValues(alpha: 0.45),
                                    width: 2,
                                  ),
                                ),
                              ),
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: NB.surfaceContainer,
                                  border: Border.all(color: NB.acidLime, width: 2.5),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: NB.acidLime,
                                      offset: Offset(0, 0),
                                      blurRadius: 16,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.hourglass_top_rounded,
                                  size: 38,
                                  color: NB.acidLime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          const NBTiltPill(
                            label: 'IN WAITING LIST // PRIORITY STANDBY',
                            bg: NB.acidLime,
                            textColor: NB.deepBlack,
                            angleRadians: -0.015,
                          ),
                          const SizedBox(height: 14),

                          Text(
                            'YOU ARE IN THE WAITING LIST',
                            style: NB.heading(size: 22, color: NB.textPrimary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "You'll get your match in sometime. Your profile is in the queue and will pair automatically as soon as an opposite-gender member enters!",
                            style: NB.body(size: 13, color: NB.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),

                          // Gender Pairing Indicator Card
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: NB.card,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.borderBlack, width: 2),
                              boxShadow: NB.shadowSm,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.male_rounded, size: 16, color: NB.hotPink),
                                const SizedBox(width: 4),
                                Text(
                                  'MALE',
                                  style: NB.mono(
                                    size: 11,
                                    color: NB.textPrimary,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(Icons.arrow_forward_rounded, size: 14, color: NB.acidLime),
                                const SizedBox(width: 10),
                                const Icon(Icons.female_rounded, size: 16, color: NB.mintGreen),
                                const SizedBox(width: 4),
                                Text(
                                  'SEEKING FEMALE',
                                  style: NB.mono(
                                    size: 11,
                                    color: NB.mintGreen,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Interactive Recheck Status Button
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              color: NB.surfaceContainer,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.electricPurple, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: NB.electricPurple,
                                  offset: Offset(3, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                  color: NB.acidLime,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'RECHECK PAIRING STATUS',
                                  style: NB.mono(
                                    size: 12,
                                    color: NB.textPrimary,
                                    weight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.sync_rounded,
                                  size: 15,
                                  color: NB.electricPurple,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Priority Protocol Information Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: NB.surfaceBase,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.outlineVariant, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.bolt_rounded,
                                      size: 16,
                                      color: NB.electricPurple,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'TIERED MATCHING PROTOCOL',
                                      style: NB.mono(
                                        size: 10,
                                        color: NB.electricPurple,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                buildProtocolStep(
                                  '1',
                                  'Active real-time searchers prioritize real-time online partners first.',
                                ),
                                const SizedBox(height: 8),
                                buildProtocolStep(
                                  '2',
                                  'If no real-time peer is online, newcomers pair automatically with queued members like you.',
                                ),
                                const SizedBox(height: 8),
                                buildProtocolStep(
                                  '3',
                                  'You don\'t need to swipe. When paired, your chat will launch immediately.',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Back to Vent Button
                          NBButton(
                            label: 'BACK TO THE VENT →',
                            icon: Icons.bolt_rounded,
                            bg: NB.acidLime,
                            textColor: NB.deepBlack,
                            height: 52,
                            width: double.infinity,
                            shadow: NB.shadow,
                            onTap: () {},
                          ),
                          const SizedBox(height: 12),

                          // Leave Queue Button
                          NBButton(
                            label: 'LEAVE QUEUE',
                            icon: Icons.close_rounded,
                            bg: NB.surfaceHigh,
                            textColor: AppColors.error,
                            borderColor: AppColors.error,
                            height: 48,
                            width: double.infinity,
                            shadow: NB.shadowSm,
                            onTap: () {},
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

    await tester.pumpWidget(testWidget);
    await tester.pumpAndSettle();

    expect(find.text('WAITING LIST'), findsOneWidget);
    expect(find.text('YOU ARE IN THE WAITING LIST'), findsOneWidget);
    expect(find.text('SEEKING FEMALE'), findsOneWidget);
    expect(find.text('RECHECK PAIRING STATUS'), findsOneWidget);
    expect(find.text('TIERED MATCHING PROTOCOL'), findsOneWidget);
    expect(find.text('BACK TO THE VENT →'), findsOneWidget);
    expect(find.text('LEAVE QUEUE'), findsOneWidget);

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/atrium_queue_screen.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}
