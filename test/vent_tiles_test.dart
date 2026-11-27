import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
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

  testWidgets('Render and Capture Colored-Font Vent Tiles (No Icons)', (tester) async {
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;

    final repaintBoundaryKey = GlobalKey();
    String selectedCategory = 'BT talk';

    final categories = [
      (
        'Stress & Anxiety',
        const Color(0xFFFF3366),
        'CH-01',
        'FREQUENCY',
      ),
      (
        'RANT',
        const Color(0xFFA855F7),
        'CH-02',
        'OVERHEAT',
      ),
      (
        'Academic Pressure',
        const Color(0xFFFF9E00),
        'CH-03',
        'OVERCLOCK',
      ),
      (
        'Just Want to Talk',
        const Color(0xFF00F0FF),
        'CH-04',
        'OPEN COMMS',
      ),
      (
        'BT talk',
        const Color(0xFFCCFF00),
        'CH-05',
        'TURBO BOOST',
      ),
    ];

    Widget buildTile(
      String name,
      Color color,
      String channelTag,
      String vibeLabel,
      bool isSelected,
      int index,
    ) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.16) : NB.card,
          borderRadius: NB.radiusMd,
          border: Border.all(
            color: isSelected ? color : NB.borderBlack,
            width: isSelected ? 2.5 : 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(color: color, offset: const Offset(3.5, 3.5), blurRadius: 0),
                  BoxShadow(color: color.withValues(alpha: 0.35), offset: Offset.zero, blurRadius: 8),
                ]
              : NB.shadowSm,
        ),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: Text(
                channelTag,
                style: NB.mono(
                  size: 8.5,
                  color: isSelected ? color : color.withValues(alpha: 0.65),
                  weight: FontWeight.w700,
                ).copyWith(letterSpacing: 0.8),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: NB.heading(
                          size: 13.5,
                          color: color,
                          weight: FontWeight.w800,
                        ).copyWith(letterSpacing: -0.2),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 17,
                        height: 17,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 1.5),
                        ),
                        child: const Center(
                          child: Icon(Icons.check, size: 10.5, color: Colors.black),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.75),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        vibeLabel,
                        style: NB.mono(
                          size: 8.5,
                          color: isSelected ? color : NB.textSecondary,
                          weight: FontWeight.w600,
                        ).copyWith(letterSpacing: 0.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    final testWidget = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: NB.deepBlack,
        body: Center(
          child: RepaintBoundary(
            key: repaintBoundaryKey,
            child: Container(
              width: 393,
              padding: const EdgeInsets.all(20),
              color: NB.deepBlack,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const NBTiltPill(
                        label: 'ARCADE CHANNELS',
                        bg: NB.acidLime,
                        textColor: NB.deepBlack,
                        angleRadians: -0.02,
                      ),
                      const Spacer(),
                      Text(
                        '[LIVE HUD ACTIVE]',
                        style: NB.mono(size: 10, color: NB.acidLime, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    "WHAT'S ON YOUR MIND?",
                    style: NB.mono(
                      size: 13,
                      weight: FontWeight.w700,
                      color: NB.textSecondary,
                    ).copyWith(letterSpacing: 1.6),
                  ),
                  const SizedBox(height: 12),
                  for (int i = 0; i < categories.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: 10),
                    if (i + 1 < categories.length)
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 70,
                              child: buildTile(
                                categories[i].$1,
                                categories[i].$2,
                                categories[i].$3,
                                categories[i].$4,
                                selectedCategory == categories[i].$1,
                                i,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 70,
                              child: buildTile(
                                categories[i + 1].$1,
                                categories[i + 1].$2,
                                categories[i + 1].$3,
                                categories[i + 1].$4,
                                selectedCategory == categories[i + 1].$1,
                                i + 1,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        height: 70,
                        width: double.infinity,
                        child: buildTile(
                          categories[i].$1,
                          categories[i].$2,
                          categories[i].$3,
                          categories[i].$4,
                          selectedCategory == categories[i].$1,
                          i,
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  NBButton(
                    label: 'Find Someone →',
                    icon: Icons.search_rounded,
                    bg: NB.mintGreen,
                    textColor: NB.deepBlack,
                    borderColor: NB.borderBlack,
                    width: double.infinity,
                    height: 54,
                    shadow: NB.shadow,
                    onTap: () {},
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

    expect(find.text('Stress & Anxiety'), findsOneWidget);
    expect(find.text('RANT'), findsOneWidget);
    expect(find.text('Academic Pressure'), findsOneWidget);
    expect(find.text('Just Want to Talk'), findsOneWidget);
    expect(find.text('BT talk'), findsOneWidget);
    expect(find.text('TURBO BOOST'), findsOneWidget);

    // Verify ZERO square icon boxes or emojis exist
    expect(find.byIcon(Icons.graphic_eq_rounded), findsNothing);
    expect(find.byIcon(Icons.whatshot_rounded), findsNothing);
    expect(find.byIcon(Icons.terminal_rounded), findsNothing);
    expect(find.byIcon(Icons.forum_rounded), findsNothing);
    expect(find.byIcon(Icons.electric_bolt_rounded), findsNothing);

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/vent_tiles_colored_fonts.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}
