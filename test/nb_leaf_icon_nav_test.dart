import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/theme/nb_design_system.dart';
import 'package:greyoutapp/widgets/neo_brutalist_leaf_icon.dart';

void main() {
  testWidgets('Render NeoBrutalistLeafIcon active and inactive in dark and light modes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 260));
    final repaintKey = GlobalKey();

    final widget = MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0F0F14),
        body: Center(
          child: RepaintBoundary(
            key: repaintKey,
            child: Container(
              padding: const EdgeInsets.all(20),
              color: const Color(0xFF0F0F14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dark mode nav row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131318),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const NeoBrutalistLeafIcon(
                              size: 24,
                              color: Color(0xFFA79EB8),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'VENT',
                              style: TextStyle(
                                color: const Color(0xFFA79EB8),
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 40),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const NeoBrutalistLeafIcon(
                              size: 24,
                              color: Color(0xFFD3F000),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'VENT',
                              style: TextStyle(
                                color: Color(0xFFD3F000),
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Light mode nav row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const NeoBrutalistLeafIcon(
                              size: 24,
                              color: Color(0xFF6A6278),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'VENT',
                              style: TextStyle(
                                color: const Color(0xFF6A6278),
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 40),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const NeoBrutalistLeafIcon(
                              size: 24,
                              color: Color(0xFF7C3AED),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'VENT',
                              style: TextStyle(
                                color: Color(0xFF7C3AED),
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ],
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

    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    expect(find.byType(NeoBrutalistLeafIcon), findsNWidgets(4));

    // Capture screenshot
    await tester.runAsync(() async {
      final boundary =
          repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      const outputDir =
          r'C:\Users\ASUS\.gemini\antigravity\brain\20689a25-6493-45a8-a713-4ae08efb0af9';
      File('$outputDir/nb_leaf_icon_preview.png').writeAsBytesSync(bytes);
    });
  });
}
