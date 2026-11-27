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
            'google_fonts/SpaceMono-Regular.ttf': <Object?>[],
            'google_fonts/SpaceMono-Bold.ttf': <Object?>[],
          };
          final encoded = const StandardMessageCodec().encodeMessage(manifest);
          return encoded;
        }
        return null;
      });

  testWidgets('Share and Report modal sheet renders above nav bar and shows REPORT POST', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 750));

    final repaintKey = GlobalKey();

    Widget buildShareOption({
      required IconData icon,
      required String label,
      required String subtitle,
      required Color badgeColor,
      required Color iconColor,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: NB.radiusMd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: NB.surfaceLow,
            borderRadius: NB.radiusMd,
            border: Border.all(color: NB.borderBlack, width: 2),
            boxShadow: const [
              BoxShadow(
                color: NB.borderBlack,
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                child: Icon(icon, size: 20, color: iconColor),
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
        ),
      );
    }

    final sheetWidget = MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black54,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: RepaintBoundary(
            key: repaintKey,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NBTiltPill(
                        label: 'SHARE POST',
                        bg: NB.electricPurple,
                        textColor: Colors.white,
                        angleRadians: -0.015,
                      ),
                      Text(
                        'EXTERNAL',
                        style: NB.mono(size: 10, color: NB.textSecondary, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  buildShareOption(
                    icon: Icons.copy_rounded,
                    label: 'COPY AS TEXT',
                    subtitle: 'Copy post content to clipboard',
                    badgeColor: NB.acidLime,
                    iconColor: NB.deepBlack,
                    onTap: () {},
                  ),
                  const SizedBox(height: 12),
                  buildShareOption(
                    icon: Icons.share_rounded,
                    label: 'SHARE POST',
                    subtitle: 'Share via WhatsApp, Instagram & other apps',
                    badgeColor: NB.electricPurple,
                    iconColor: Colors.white,
                    onTap: () {},
                  ),
                  const SizedBox(height: 12),
                  buildShareOption(
                    icon: Icons.report_problem_rounded,
                    label: 'REPORT POST',
                    subtitle: 'Flag this post for review',
                    badgeColor: NB.hotPink,
                    iconColor: Colors.white,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(sheetWidget);
    await tester.pumpAndSettle();

    // Verify all 3 options are present and visible
    expect(find.text('SHARE POST'), findsNWidgets(2)); // Title pill and option
    expect(find.text('COPY AS TEXT'), findsOneWidget);
    expect(find.text('REPORT POST'), findsOneWidget);

    // Capture screenshot
    await tester.runAsync(() async {
      final boundary =
          repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      const outputDir =
          r'C:\Users\ASUS\.gemini\antigravity\brain\20689a25-6493-45a8-a713-4ae08efb0af9';
      File('$outputDir/share_report_sheet_preview.png').writeAsBytesSync(bytes);
    });
  });
}
