import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greyoutapp/theme/nb_design_system.dart';
import 'package:greyoutapp/models/session_history_model.dart';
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

  testWidgets('Capture Atrium Chats Tab and Card UI', (tester) async {
    final mockSessions = [
      SessionHistoryModel(
        sessionId: 'heart_123456_789',
        sessionName: 'Atrium Connection',
        timestamp: 'Nov 14, 2026',
        peerName: 'MidnightEcho',
        receiverId: 'peer_user_1',
        sessionType: 'heart',
      ),
      SessionHistoryModel(
        sessionId: 'heart_987654_321',
        sessionName: 'Atrium Connection',
        timestamp: 'Nov 13, 2026',
        peerName: 'VelvetViper',
        receiverId: 'peer_user_2',
        sessionType: 'heart',
      ),
    ];

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repaintBoundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: NB.bg,
        ),
        home: RepaintBoundary(
          key: repaintBoundaryKey,
          child: Scaffold(
            backgroundColor: NB.bg,
            body: SafeArea(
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
                                    color: NB.hotPinkContainer,
                                    borderRadius: NB.radiusXs,
                                    border: Border.all(color: NB.borderBlack, width: 1.5),
                                  ),
                                  child: Text(
                                    'DIRECT MATCH',
                                    style: NB.mono(size: 9, color: Colors.white),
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
                      ],
                    ),
                  ),

                  // Tabs
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: NB.card,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('🏛️'),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Atrium',
                                    style: NB.heading(
                                      size: 13,
                                      color: NB.textSecondary,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(width: 2, height: double.infinity, color: NB.borderBlack),
                          Expanded(
                            child: Container(
                              color: NB.deepBlack,
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('💬'),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Chats',
                                    style: NB.heading(
                                      size: 13,
                                      color: NB.electricPurple,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: NB.electricPurple,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${mockSessions.length}',
                                      style: NB.mono(
                                        size: 9,
                                        color: Colors.white,
                                        weight: FontWeight.w700,
                                      ),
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

                  // Chat List
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: mockSessions.length,
                      itemBuilder: (context, index) {
                        final s = mockSessions[index];
                        final online = index == 0;
                        final isBlocked = false;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: NBCard(
                            padding: EdgeInsets.zero,
                            borderColor: NB.borderBlack,
                            shadow: NB.shadowSm,
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  Container(
                                    width: 6,
                                    decoration: const BoxDecoration(
                                      color: NB.electricPurple,
                                      borderRadius: BorderRadius.horizontal(left: Radius.circular(14)),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          NBGlanceAvatar(
                                            initial: s.peerName![0].toUpperCase(),
                                            size: 42,
                                            enableGlance: false,
                                            bg: NB.surfaceHigh,
                                            boxShadow: const [
                                              BoxShadow(
                                                color: NB.electricPurple,
                                                offset: Offset(3, 3),
                                                blurRadius: 0,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        s.peerName!,
                                                        style: NB.heading(
                                                          size: 15,
                                                          color: NB.textPrimary,
                                                        ),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    Text(
                                                      s.timestamp!,
                                                      style: NB.mono(size: 10, color: NB.textHint),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: BoxDecoration(
                                                        color: online ? NB.acidLime : NB.textHint,
                                                        shape: BoxShape.circle,
                                                        border: Border.all(color: NB.borderBlack, width: 1),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      online ? 'online now' : 'offline',
                                                      style: NB.caption(
                                                        size: 12,
                                                        color: online ? NB.acidLime : NB.textSecondary,
                                                        weight: FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                      decoration: BoxDecoration(
                                                        color: NB.electricPurple.withValues(alpha: 0.15),
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: NB.electricPurple.withValues(alpha: 0.4), width: 1),
                                                      ),
                                                      child: Text(
                                                        'ATRIUM',
                                                        style: NB.mono(size: 8, color: NB.electricPurple, weight: FontWeight.w700),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          if (!isBlocked)
                                            NBButton(
                                              label: 'Chat →',
                                              bg: NB.electricPurple,
                                              textColor: Colors.white,
                                              height: 36,
                                              width: 96,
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
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Atrium'), findsOneWidget);
    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('MidnightEcho'), findsOneWidget);
    expect(find.text('VelvetViper'), findsOneWidget);
    expect(find.text('online now'), findsOneWidget);
    expect(find.text('offline'), findsOneWidget);

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/atrium_chats_screen.png');
          await file.writeAsBytes(buffer);
        }
      }
    });

    await tester.pumpWidget(const SizedBox());
  });
}
