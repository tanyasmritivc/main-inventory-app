import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/inventory/label_templates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
      for (final (paper, pages) in [
        (
          <String, Object>{
            'paper': 'label',
            'width_mm': 50.0,
            'height_mm': 28.13,
          },
          2,
        ),
        (<String, Object>{'paper': 'sheet'}, 1),
      ]) {
        final file = latin1.decode(await labelDocument(rows, paper));
        expect(file, startsWith('%PDF'));
        expect(RegExp(r'/Type\s*/Page\b').allMatches(file).length, pages);
      }
    },
  );
}
