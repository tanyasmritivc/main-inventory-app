import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/ui/scroll_glass.dart';

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    canvas.drawColor(Colors.white, BlendMode.src);
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 4, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'UIKit softens scrolling content at both edges in both appearances',
    (tester) async {
      final scroll = ScrollController();
      for (final brightness in Brightness.values) {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: Stack(
                children: [
                  ListView(
                    controller: scroll,
                    padding: EdgeInsets.zero,
                    children: [
                      CustomPaint(
                        size: const Size(double.infinity, 2000),
                        painter: _Stripes(),
                      ),
                    ],
                  ),
                  for (final top in [true, false])
                    Align(
                      alignment: top
                          ? Alignment.topCenter
                          : Alignment.bottomCenter,
                      child: ScrollGlass(
                        top: top,
                        tint: false,
                        child: SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: Center(
                            child: TextButton(
                              onPressed: () => taps++,
                              child: Text(top ? 'Header' : 'Footer'),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Header'));
        await tester.tap(find.text('Footer'));
        expect(taps, 2);
        await tester.dragFrom(const Offset(40, 100), const Offset(0, -85));
        await tester.pumpAndSettle();
        expect(scroll.offset, greaterThan(0));
        await Future<void>.delayed(const Duration(milliseconds: 400));
        final bytes = await binding.takeScreenshot(
          'scroll-material-${brightness.name}',
        );
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
        final image = (await codec.getNextFrame()).image;
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final ratio =
            image.width /
            tester.view.physicalSize.width *
            tester.view.devicePixelRatio;
        int contrast(int y) {
          var lo = 255, hi = 0;
          for (var x = (24 * ratio).round(); x < (80 * ratio).round(); x++) {
            final red = pixels.getUint8((y * image.width + x) * 4);
            lo = math.min(lo, red);
            hi = math.max(hi, red);
          }
          return hi - lo;
        }

        final middle = contrast(image.height ~/ 2);
        final inset = (55 * ratio).round();
        expect(middle, greaterThan(200));
        expect(contrast(inset), lessThan(middle ~/ 2), reason: 'Top edge');
        expect(
          contrast(image.height - inset),
          lessThan(middle ~/ 2),
          reason: 'Bottom edge',
        );
        image.dispose();
        codec.dispose();
      }
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
    },
  );
}
