import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greyoutapp/models/search_request_model.dart';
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

  testWidgets('Notifications Requests tab Neo-Brutalist cards render and snapshot', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repaintBoundaryKey = GlobalKey();

    final incomingRequests = [
      SearchRequestModel(
        requestId: 'req_1',
        senderAnonymousName: 'Metabolic Cortex 39',
        fragmentType: 'VENTOUT',
        category: 'Just Want to Talk',
        requestStatus: 'accepted',
        sessionId: 'session_123',
      ),
      SearchRequestModel(
        requestId: 'req_2',
        senderAnonymousName: 'GreyFlux',
        fragmentType: 'VENTOUT',
        category: 'Profile Connect',
        requestStatus: 'accepted',
        sessionId: 'session_456',
      ),
      SearchRequestModel(
        requestId: 'req_3',
        senderAnonymousName: 'NeonCode',
        fragmentType: 'VENTOUT',
        category: 'Just Want to Talk',
        requestStatus: 'pending',
      ),
      SearchRequestModel(
        requestId: 'req_4',
        senderAnonymousName: 'AfterglowRook',
        fragmentType: 'VENTOUT',
        category: 'Search',
        requestStatus: 'accepted',
        sessionId: 'session_789',
      ),
    ];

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
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: NB.cardDecoration(
                            bg: NB.card,
                            radius: NB.radiusSm,
                            boxShadow: NB.shadowSm,
                          ),
                          child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                        ),
                        const SizedBox(width: 14),
                        Text('notifications', style: NB.display(size: 24, color: NB.textPrimary)),
                        const Spacer(),
                        NBChip(
                          label: 'Mark all read',
                          bg: NB.acidYellow,
                          borderColor: NB.borderBlack,
                          textColor: NB.deepBlack,
                        ),
                      ],
                    ),
                  ),

                  // Tab bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: NB.card,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('All', style: NB.label(size: 13, weight: FontWeight.w600)),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: NB.hotPink,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('3', style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              color: NB.deepBlack,
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Requests', style: NB.heading(size: 13, color: NB.acidYellow, weight: FontWeight.w700)),
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: NB.mintGreen,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text('39', style: NB.caption(size: 10, color: NB.deepBlack, weight: FontWeight.w800)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Sent', style: NB.label(size: 13, weight: FontWeight.w600)),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: NB.electricPurple,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('26', style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Container(height: 1.5, color: NB.borderBlack),

                  // Cards List
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: incomingRequests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final request = incomingRequests[index];
                        final name = request.senderAnonymousName ?? 'Anonymous';
                        final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
                        final type = request.fragmentType ?? '';
                        final category = request.category ?? '';
                        final status = request.requestStatus ?? 'pending';
                        final isAccepted = status == 'accepted';
                        final isPending = !isAccepted;

                        final avatarColors = [
                          NB.electricPurple,
                          NB.cobaltBlue,
                          NB.hotPink,
                          NB.mintGreen,
                          NB.acidLime,
                        ];
                        final avatarBg = avatarColors[index % avatarColors.length];

                        return NBCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: NB.borderBlack,
                          borderWidth: 2.0,
                          shadow: NB.shadowSm,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  NBGlanceAvatar(
                                    initial: initials,
                                    size: 46,
                                    bg: avatarBg,
                                    textColor: avatarBg == NB.acidLime ? NB.deepBlack : Colors.white,
                                    borderColor: NB.borderBlack,
                                    borderWidth: 2.0,
                                    borderRadius: NB.radiusSm,
                                    fontSize: 18,
                                    enableGlance: false,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: NB.heading(
                                            size: 15,
                                            color: NB.textPrimary,
                                            weight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            if (type.isNotEmpty)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: NB.mintGreen.withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(4),
                                                  border: Border.all(color: NB.mintGreen, width: 1.2),
                                                ),
                                                child: Text(
                                                  '💨 Vent',
                                                  style: NB.mono(
                                                    size: 10,
                                                    weight: FontWeight.w700,
                                                    color: NB.mintGreen,
                                                  ),
                                                ),
                                              ),
                                            if (category.isNotEmpty)
                                              Text(category, style: NB.caption(size: 11, color: NB.textSecondary)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (isPending) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: NBButton(
                                        label: 'Decline',
                                        bg: NB.surfaceHigh,
                                        textColor: const Color(0xFFEF4444),
                                        borderColor: NB.borderBlack,
                                        height: 40,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: NBButton(
                                        label: 'Accept',
                                        bg: NB.acidLime,
                                        textColor: NB.deepBlack,
                                        borderColor: NB.borderBlack,
                                        shadow: NB.shadowSm,
                                        height: 40,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (isAccepted) ...[
                                const SizedBox(height: 12),
                                NBButton(
                                  label: 'Open chat →',
                                  bg: NB.electricPurple,
                                  textColor: Colors.white,
                                  borderColor: NB.borderBlack,
                                  shadow: NB.shadowSm,
                                  height: 42,
                                ),
                              ],
                            ],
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

    expect(find.text('notifications'), findsOneWidget);
    expect(find.text('Metabolic Cortex 39'), findsOneWidget);
    expect(find.text('NeonCode'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
    expect(find.text('Open chat →'), findsNWidgets(3));

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/notifications_requests_updated.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });

  testWidgets('Notifications Sent tab Neo-Brutalist cards render and snapshot', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repaintBoundaryKey = GlobalKey();

    final sentRequests = [
      SearchRequestModel(
        requestId: 'sent_1',
        receiverAnonymousName: 'VeilCipher',
        fragmentType: 'VENTOUT',
        category: 'Just Want to Talk',
        requestStatus: 'pending',
      ),
      SearchRequestModel(
        requestId: 'sent_2',
        receiverAnonymousName: 'FrostPhase',
        fragmentType: 'VENTOUT',
        category: 'Just Want to Talk',
        requestStatus: 'pending',
      ),
      SearchRequestModel(
        requestId: 'sent_3',
        receiverAnonymousName: 'NightCipher',
        fragmentType: 'VENTOUT',
        category: 'Just Want to Talk',
        requestStatus: 'accepted',
        sessionId: 'session_night',
      ),
      SearchRequestModel(
        requestId: 'sent_4',
        receiverAnonymousName: 'Cosmic Traveler 80',
        fragmentType: 'VENTOUT',
        category: 'Search',
        requestStatus: 'pending',
      ),
      SearchRequestModel(
        requestId: 'sent_5',
        receiverAnonymousName: 'Phoenix Wanderer 54',
        fragmentType: 'VENTOUT',
        category: 'Life & Everything',
        requestStatus: 'accepted',
        sessionId: 'session_phoenix',
      ),
    ];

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
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: NB.cardDecoration(
                            bg: NB.card,
                            radius: NB.radiusSm,
                            boxShadow: NB.shadowSm,
                          ),
                          child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                        ),
                        const SizedBox(width: 14),
                        Text('notifications', style: NB.display(size: 24, color: NB.textPrimary)),
                        const Spacer(),
                        NBChip(
                          label: 'Mark all read',
                          bg: NB.acidYellow,
                          borderColor: NB.borderBlack,
                          textColor: NB.deepBlack,
                        ),
                      ],
                    ),
                  ),

                  // Tab bar with Sent selected
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: NB.card,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('All', style: NB.label(size: 13, weight: FontWeight.w600)),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: NB.hotPink,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('3', style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Requests', style: NB.label(size: 13, weight: FontWeight.w600)),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: NB.mintGreen,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('39', style: NB.caption(size: 10, color: NB.deepBlack, weight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              color: NB.deepBlack,
                              child: Center(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Sent', style: NB.heading(size: 13, color: NB.acidYellow, weight: FontWeight.w700)),
                                    const SizedBox(width: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: NB.electricPurple,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text('26', style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Container(height: 1.5, color: NB.borderBlack),

                  // Cards List
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: sentRequests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final request = sentRequests[index];
                        final name = request.receiverAnonymousName ?? 'Anonymous';
                        final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
                        final type = request.fragmentType ?? '';
                        final category = request.category ?? '';
                        final status = request.requestStatus ?? 'pending';
                        final isAccepted = status == 'accepted';

                        final avatarColors = [
                          NB.electricPurple,
                          NB.cobaltBlue,
                          NB.hotPink,
                          NB.mintGreen,
                          NB.acidLime,
                        ];
                        final avatarBg = avatarColors[index % avatarColors.length];

                        return NBCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: NB.borderBlack,
                          borderWidth: 2.0,
                          shadow: NB.shadowSm,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  NBGlanceAvatar(
                                    initial: initials,
                                    size: 46,
                                    bg: avatarBg,
                                    textColor: avatarBg == NB.acidLime ? NB.deepBlack : Colors.white,
                                    borderColor: NB.borderBlack,
                                    borderWidth: 2.0,
                                    borderRadius: NB.radiusSm,
                                    fontSize: 18,
                                    enableGlance: false,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: NB.heading(
                                            size: 15,
                                            color: NB.textPrimary,
                                            weight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            if (type.isNotEmpty)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: NB.mintGreen.withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(4),
                                                  border: Border.all(color: NB.mintGreen, width: 1.2),
                                                ),
                                                child: Text(
                                                  '💨 Vent',
                                                  style: NB.mono(
                                                    size: 10,
                                                    weight: FontWeight.w700,
                                                    color: NB.mintGreen,
                                                  ),
                                                ),
                                              ),
                                            if (category.isNotEmpty)
                                              Text(category, style: NB.caption(size: 11, color: NB.textSecondary)),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: isAccepted ? NB.mintGreen : NB.acidYellow,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: NB.borderBlack, width: 1.5),
                                              boxShadow: NB.shadowSm,
                                            ),
                                            child: Text(
                                              isAccepted ? 'ACCEPTED ✓' : 'PENDING ⏳',
                                              style: NB.mono(
                                                size: 10,
                                                weight: FontWeight.w800,
                                                color: NB.deepBlack,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (isAccepted) ...[
                                const SizedBox(height: 12),
                                NBButton(
                                  label: 'Open chat →',
                                  bg: NB.electricPurple,
                                  textColor: Colors.white,
                                  borderColor: NB.borderBlack,
                                  shadow: NB.shadowSm,
                                  height: 42,
                                ),
                              ],
                            ],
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

    expect(find.text('VeilCipher'), findsOneWidget);
    expect(find.text('FrostPhase'), findsOneWidget);
    expect(find.text('NightCipher'), findsOneWidget);
    expect(find.text('PENDING ⏳'), findsNWidgets(3));
    expect(find.text('ACCEPTED ✓'), findsNWidgets(2));
    expect(find.text('Open chat →'), findsNWidgets(2));

    await tester.runAsync(() async {
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final file = File('C:/Users/ASUS/.gemini/antigravity/brain/20689a25-6493-45a8-a713-4ae08efb0af9/notifications_sent_updated.png');
          await file.writeAsBytes(buffer);
        }
      }
    });
  });
}
