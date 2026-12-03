import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inventory/label_templates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('wraps words, explicit breaks and long grapheme sequences', () {
    final lines = wrapLabelText(
      'Bolt M4\n\n1234567',
      4,
      (s) => s.length.toDouble(),
    );
    expect(lines, ['Bolt', 'M4', '', '1234', '567']);
  });
  test(
    'native print painter keeps the font size and draws a second line',
    () async {
      final recorder = ui.PictureRecorder();
      const content = LabelContent('test', {'name': 'WW WW'});
      LabelPainter({
        'height': 200,
        'paper': {
          'width': 50,
          'height': 25,
          'margins': [0, 0, 0, 0],
        },
        'fields': [
          {'kind': 'name', 'size': 24, 'width': 54, 'x': 0, 'y': 0},
        ],
      }, content).paint(ui.Canvas(recorder), const ui.Size(400, 200));
      final picture = recorder.endRecording();
      final image = await picture.toImage(400, 200);
      final rgba = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      int inkBetween(int top, int bottom) {
        var count = 0;
        for (var y = top; y < bottom; y++) {
          for (var x = 0; x < 54; x++) {
            if (rgba.getUint8((y * 400 + x) * 4) < 120) count++;
          }
        }
        return count;
      }

      expect(inkBetween(0, 30), greaterThan(0));
      expect(inkBetween(30, 60), inkBetween(0, 30));
      expect(inkBetween(60, 90), 0);
      image.dispose();
      picture.dispose();
    },
  );
  test(
    'Space default and item override render sheet and roll documents',
    () async {
      final override = {
        ...defaultPrintLayout,
        'height': 400,
        'fields': [
          {
            'kind': 'text',
            'text': 'Shelf 2 · M4',
            'x': .05,
            'y': .72,
            'size': 20,
          },
          {'kind': 'qr', 'text': '', 'x': .1, 'y': .05, 'size': 120},
        ],
      };
      final library = LabelLibrary({
        'templates': [
          {'id': 'a', 'layout': defaultPrintLayout},
          {'id': 'b', 'layout': override},
        ],
        'assignments': {'space:s': 'a', 'item:i': 'b'},
      });
      expect(library.layout('i', 's'), override);
      expect(library.layout('other', 's'), defaultPrintLayout);
      expect(library.layout('other', 'other'), isNull);
      const content = LabelContent('https://findez.ai/inventory?item=i', {
        'name': 'Fastener',
        'space': 'Garage',
      });
      expect(content.previewQr['body'], contains('<path'));
      final rows = [
        (library.layout('i', 's')!, content),
        (library.layout('other', 's')!, content),
      ];
      expect(
        () => LabelStock.forBatch([override, defaultPrintLayout]),
        throwsFormatException,
      );
      final ordered = LabelLibrary({
        ...library.data,
        'assignmentOrder': {'item:i': 1, 'space:s': 2},
      });
      expect(ordered.layout('i', 's'), defaultPrintLayout);
      final later = LabelLibrary({
        ...library.data,
        'assignmentOrder': {'item:i': 3, 'space:s': 2},
      });
      expect(later.layout('i', 's'), override);
      final stock = LabelStock.forBatch([
        defaultPrintLayout,
        {
          'height': 200,
          'paper': {'width': 50, 'height': 28.13},
        },
      ]);
      expect(stock.width, 50);
      expect(stock.height, 28.13);
      final rotated = LabelStock.fromLayout({
        'height': 600,
        'paper': {
          'width': 29,
          'height': 62,
          'margins': [1, 2, 3, 4],
          'printer': 'device',
          'media': 'roll',
        },
      });
      expect(rotated.margins.horizontal, 6);
      expect(rotated.margins.top, 1);
      expect(rotated.settings['stock'], 'roll');
      expect(
        () => LabelStock.forBatch([
          defaultPrintLayout,
          {
            ...defaultPrintLayout,
            'paper': {
              'width': 50,
              'height': 28.13,
              'margins': [0, 0, 0, 0],
            },
          },
        ]),
        throwsFormatException,
      );
      final file = latin1.decode(await labelDocument(rows, stock));
      expect(file, startsWith('%PDF'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(file).length, 2);
    },
  );
}
