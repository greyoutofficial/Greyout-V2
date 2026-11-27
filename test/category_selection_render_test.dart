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

  Widget buildCategoryTile(String name, Color color, bool isSelected) {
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

  testWidgets('Capture Vent Tile selection without background color overlap', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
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

    // Select 'Stress & Anxiety'
    const selectedCategory = 'Stress & Anxiety';

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: NB.bg,
        ),
        home: Scaffold(
          backgroundColor: NB.bg,
          body: Center(
            child: RepaintBoundary(
              key: repaintBoundaryKey,
              child: Container(
                width: 393,
                padding: const EdgeInsets.all(16),
                color: NB.bg,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "WHAT'S ON YOUR MIND?",
                      style: NB.caption(
                        size: 11,
                        color: NB.textSecondary,
                        weight: FontWeight.w800,
                      ).copyWith(letterSpacing: 1.6),
                    ),
                    const SizedBox(height: 12),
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
                                    child: buildCategoryTile(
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
                                    child: buildCategoryTile(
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
                              child: buildCategoryTile(
                                categories[i].$1,
                                categories[i].$2,
                                selectedCategory == categories[i].$1,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/vent_selection_no_overlap.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}
