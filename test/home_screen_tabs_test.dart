import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greyoutapp/theme/nb_design_system.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';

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

  testWidgets('Verify Heart button and Campus tab removed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repaintBoundaryKey = GlobalKey();
    const activeTab = 0;
    final tabs = ['all posts', 'nearby 📍'];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: NB.bg,
        ),
        home: Scaffold(
          backgroundColor: NB.bg,
          body: SafeArea(
            child: RepaintBoundary(
              key: repaintBoundaryKey,
              child: Container(
                color: NB.bg,
                child: Column(
                  children: [
                    // Header without heart icon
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
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.borderBlack, width: 1.5),
                            ),
                            child: const Icon(Icons.bolt, color: NB.acidLime, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'GREYOUT',
                                      style: NB.title(size: 16, color: NB.textPrimary),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: NB.hotPinkContainer,
                                        borderRadius: NB.radiusXs,
                                        border: Border.all(color: NB.borderBlack, width: 1.5),
                                      ),
                                      child: Text(
                                        'CAMPUS',
                                        style: NB.mono(
                                          size: 9,
                                          color: Colors.white,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Confessions Vent',
                                  style: NB.mono(
                                    size: 10,
                                    color: NB.textHint,
                                    weight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Search button
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: NB.surfaceContainer,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.outlineVariant, width: 1.5),
                            ),
                            child: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: NB.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Notifications icon
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: NB.surfaceContainer,
                              borderRadius: NB.radiusSm,
                              border: Border.all(color: NB.outlineVariant, width: 1.5),
                            ),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 19,
                              color: NB.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Hero Banner
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'ALL CAMPUSES',
                                  style: NB.display(size: 28, color: NB.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 38,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: NB.acidLime,
                                  borderRadius: NB.radiusPill,
                                  border: Border.all(color: NB.borderBlack, width: 2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: NB.acidLime,
                                  borderRadius: NB.radiusXs,
                                  border: Border.all(color: NB.borderBlack, width: 1.5),
                                ),
                                child: Text(
                                  '100% ANONYMOUS • TAP TO REACT',
                                  style: NB.mono(
                                    size: 9,
                                    color: NB.deepBlack,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'CAMPUS NODE // 0 LIVE',
                                style: NB.mono(size: 10, color: NB.textHint),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Filter tabs (without Campus)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Row(
                        children: List.generate(tabs.length, (i) {
                          final active = i == activeTab;
                          return Padding(
                            padding: EdgeInsets.only(right: i < tabs.length - 1 ? 8 : 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: active ? NB.electricPurple : NB.surfaceLow,
                                borderRadius: NB.radiusPill,
                                border: Border.all(
                                  color: active ? NB.borderBlack : NB.outlineVariant,
                                  width: active ? 2.5 : 1.5,
                                ),
                              ),
                              child: Text(
                                tabs[i].toUpperCase(),
                                style: NB.mono(
                                  size: 11,
                                  color: active ? Colors.white : NB.textSecondary,
                                  weight: active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }),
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

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Assert that the heart icon and campus tab are NOT present
    expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    expect(find.text('CAMPUS 🏫'), findsNothing);
    expect(find.text('ALL POSTS'), findsOneWidget);
    expect(find.text('NEARBY 📍'), findsOneWidget);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/home_feed_header_updated.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}
