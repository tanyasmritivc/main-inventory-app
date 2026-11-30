import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/features/inventory/space_labels_page.dart';
import 'package:mobile/features/inventory/label_templates.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  const channel = MethodChannel('com.findez.app/item-labels');
  testWidgets(
    'viewer prints chosen Space records and shares a native printer choice',
    (tester) async {
      final scoped = ApiClient.forInventory(
        fixture.api,
        InventoryContext.fromJson(
          inventory('inv', role: 'viewer'),
          accountId: fixture.account,
          expectedInventory: 'inv',
        ),
        isCurrent: () => true,
      );
      final writes = <dynamic>[];
      Map<String, dynamic>? saved = {
        'name': 'Previous',
        'printer_id': 'ipp://fixture/previous',
      };
      fixture.respond = (r) {
        if (r.path.endsWith('/label-printer')) {
          expect(r.path, '/organizations/org-a/label-printer');
          if (r.method == 'PUT') {
            saved = r.data;
            writes.add(saved);
          }
          return {'printer': saved};
        }
        expect(r.path, '/inventories/inv/search_items');
        return {
          'items': [
            for (final id in ['a', 'b', 'c'])
              {
                'item_id': id,
                'name': 'Item $id',
                'space_id': id == 'c' ? 'other' : 's',
                'location': 'Garage',
              },
          ],
        };
      };
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return calls.length == 1
            ? {'name': 'Shop', 'printer_id': 'ipp://fixture/printer'}
            : null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        MaterialApp(
          home: SpaceLabelsPage(
            api: scoped,
            spaceId: 's',
            spaceName: 'Garage',
            loadTemplates: ({account}) async =>
                LabelLibrary({'templates': [], 'assignments': {}}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Item c'), findsNothing);
      expect(find.text('Choose printer'), findsNothing);
      await tester.tap(find.text('Entire Space'));
      await tester.pumpAndSettle();
      expect(find.text('Print 2 labels'), findsOneWidget);
      await tester.tap(find.text('Item b'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print 1 label'));
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.method), ['print']);
      expect(calls.last.arguments['labels'], [
        {
          'name': 'Item a',
          'url': 'https://findez.ai/inventory?inventory=inv&item=a',
        },
      ]);
      expect(calls.last.arguments['printer_id'], 'ipp://fixture/previous');
      expect(calls.last.arguments['width_mm'], 50.0);
      await tester.tap(find.text('50 × 28.13 mm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Full sheet · multiple labels').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print 1 label'));
      await tester.pumpAndSettle();
      expect(calls.last.arguments['printer_id'], 'ipp://fixture/printer');
      expect(calls.last.arguments['paper'], 'sheet');
      expect(writes.length, 1);
    },
  );
}
