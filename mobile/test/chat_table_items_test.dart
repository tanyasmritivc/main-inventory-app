import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/ask_answer.dart';
import 'package:mobile/features/chat/ask_answer_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());

  testWidgets(
    'a saved breakdown opens exact imported rows, then the selected item',
    (tester) async {
      const inventory = '10000000-0000-4000-8000-000000000001';
      const answer =
          'Breakdown by part type (spreadsheet "Shaft" column, 305 imported records, complete scan):\n\n'
          '| Part type | Records |\n|---|---:|\n| Screws | 79 |\n| No type recorded | 24 |';
      Map<String, dynamic> record(int index, String name, String? field) => {
        'item_id':
            '20000000-0000-4000-8000-${index.toString().padLeft(12, '0')}',
        'name': name,
        'category': 'Screws',
        'location': 'Fastener DB',
        'import_data': {
          'fields': [
            {'name': 'Shaft', 'value': field},
          ],
        },
      };
      fixture.respond = (r) => switch (r.path) {
        '/worlds/personal/directory' => {
          'inventories': [
            {'inventory_id': inventory, 'name': 'Hardware'},
          ],
        },
        '/inventories/$inventory/search_items' => {
          'items': [
            record(1, 'M4', 'Screws'),
            record(2, 'M6', 'Screws'),
            record(3, 'Nut', 'Nuts'),
            record(4, 'Unclassified', null),
            {...record(5, 'Manual item', null), 'import_data': null},
          ],
        },
        _ => throw StateError('Unexpected route ${r.path}'),
      };
      final api = ApiClient.forWorld(
        fixture.api,
        'personal',
        isCurrent: () => true,
      );
      AskResourceLink? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AskAnswerView(
              chatBubble: true,
              answer: answer,
              api: api,
              onOpenResource: (link) => opened = link,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Screws'));
      await tester.pumpAndSettle();
      expect(find.text('M4'), findsOneWidget);
      expect(find.text('M6'), findsOneWidget);
      expect(find.text('Nut'), findsNothing);
      await tester.tap(find.text('M6'));
      await tester.pumpAndSettle();
      expect(opened?.inventoryId, inventory);
      expect(opened?.id, record(2, '', '')['item_id']);
      await tester.tap(find.text('No type recorded'));
      await tester.pumpAndSettle();
      expect(opened?.id, record(4, '', '')['item_id']);
    },
  );
}
