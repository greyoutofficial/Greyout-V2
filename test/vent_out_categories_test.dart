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
          final encoded = const StandardMessageCodec().encodeMessage(manifest);
          return encoded;
        }
        return null;
      });

  testWidgets('VentOut categories update test and snapshot', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repaintBoundaryKey = GlobalKey();

    final categories = [
      ('Stress & Anxiety', const Color(0xFFFF453A)),
      ('RANT', const Color(0xFFFF8DA1)),
      ('Academic Pressure', const Color(0xFF00E599)),
      ('Just Want to Talk', const Color(0xFFFFD600)),
      ('BT talk', const Color(0xFFE8FF00)),
    ];

    String? selectedCategory = 'BT talk';

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: NB.bg,
        ),
        home: Scaffold(
          backgroundColor: NB.bg,
          body: RepaintBoundary(
            key: repaintBoundaryKey,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'vent out',
                          style: NB.display(size: 26, color: NB.mintGreen),
                        ),
                        const Spacer(),
                        NBChip(
                          label: 'anon • safe',
                          bg: NB.mintGreen.withValues(alpha: 0.15),
                          textColor: NB.textPrimary,
                          borderColor: NB.borderBlack,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'say it. someone will listen.',
                      style: NB.mono(size: 11, color: NB.textSecondary),
                    ),
                    const SizedBox(height: 16),

                    // Top banner
                    NBCard(
                      bg: NB.mintGreen,
                      borderColor: NB.borderBlack,
                      borderWidth: 2,
                      shadow: NB.shadowSm,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.borderBlack, width: 2),
                            ),
                            child: const Icon(Icons.air_rounded, color: NB.deepBlack, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Need to Vent?',
                                  style: NB.heading(size: 16, color: NB.deepBlack, weight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pick a vibe below & connect anonymously with someone who will listen.',
                                  style: NB.body(size: 12, color: NB.deepBlack),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),
                    Text(
                      'WHAT\'S ON YOUR MIND?',
                      style: NB.caption(
                        size: 11,
                        color: NB.textSecondary,
                        weight: FontWeight.w800,
                      ).copyWith(letterSpacing: 1.6),
                    ),
                    const SizedBox(height: 12),

                    // Categories Grid / Adaptive layout
                    Column(
                      children: [
                        for (int i = 0; i < categories.length; i += 2) ...[
                          if (i > 0) const SizedBox(height: 10),
                          if (i + 1 < categories.length)
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 64,
                                    child: _buildTestTile(
                                      categories[i].$1,
                                      categories[i].$2,
                                      selectedCategory == categories[i].$1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 64,
                                    child: _buildTestTile(
                                      categories[i + 1].$1,
                                      categories[i + 1].$2,
                                      selectedCategory == categories[i + 1].$1,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            SizedBox(
                              height: 64,
                              width: double.infinity,
                              child: _buildTestTile(
                                categories[i].$1,
                                categories[i].$2,
                                selectedCategory == categories[i].$1,
                              ),
                            ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 24),
                    NBButton(
                      label: 'Find Someone →',
                      icon: Icons.search_rounded,
                      bg: NB.mintGreen,
                      textColor: NB.deepBlack,
                      borderColor: NB.borderBlack,
                      shadow: NB.shadow,
                      width: double.infinity,
                      height: 54,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify tiles
    expect(find.text('Stress & Anxiety'), findsOneWidget);
    expect(find.text('RANT'), findsOneWidget);
    expect(find.text('Academic Pressure'), findsOneWidget);
    expect(find.text('Just Want to Talk'), findsOneWidget);
    expect(find.text('BT talk'), findsOneWidget);

    // Verify Relationships and Loneliness are absent
    expect(find.text('Relationships'), findsNothing);
    expect(find.text('Loneliness'), findsNothing);
    expect(find.text('Life & Everything'), findsNothing);

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/vent_out_tiles_updated.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}

Widget _buildTestTile(String name, Color color, bool isSelected) {
  return Container(
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: NB.card, // Always dark background; do not color background on selection
      borderRadius: NB.radiusMd,
      border: Border.all(
        color: isSelected ? color : NB.borderBlack,
        width: isSelected ? 2.5 : 2,
      ),
      boxShadow: isSelected
          ? [
              BoxShadow(
                color: color,
                offset: const Offset(3.5, 3.5),
                blurRadius: 0,
              ),
            ]
          : const [
              BoxShadow(
                color: Colors.black,
                offset: Offset(3, 3),
                blurRadius: 0,
              ),
            ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: NB.heading(
              size: 14.5,
              color: color,
              weight: isSelected ? FontWeight.w900 : FontWeight.w800,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        if (isSelected) ...[
          const SizedBox(width: 8),
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black, width: 1.5),
            ),
            child: const Center(
              child: Icon(Icons.check, size: 11, color: Colors.black),
            ),
          ),
        ],
      ],
    ),
  );
}
