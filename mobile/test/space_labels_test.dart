import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/features/inventory/space_labels_page.dart';
import 'package:mobile/features/inventory/label_paper.dart';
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
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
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
      expect(calls, isEmpty);
      await tester.tap(find.byType(DropdownButton<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brother QL-820NWB').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Suggested · 62 × 29 mm'), findsOneWidget);
      await tester.tap(find.text('Continue to print'));
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.method), ['print']);
      expect(calls.last.arguments['labels'], [
        {
          'name': 'Item a',
          'url': 'https://findez.ai/inventory?inventory=inv&item=a',
        },
      ]);
      expect(calls.last.arguments['printer_id'], 'ipp://fixture/previous');
      expect(calls.last.arguments['width_mm'], 62.0);
      expect(calls.last.arguments['height_mm'], 29.0);
      await tester.tap(find.text('Print 1 label'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brother QL-820NWB'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sheet printer').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue to print'));
      await tester.pumpAndSettle();
      expect(calls.last.arguments['printer_id'], 'ipp://fixture/printer');
      expect(calls.last.arguments['paper'], 'sheet');
      expect(writes.length, 1);
    },
  );
  testWidgets(
    'personal studio switches from filtered item selection to Space QR labels',
    (tester) async {
      fixture.respond = (request) {
        if (request.path.endsWith('/spaces')) {
          return {
            'spaces': [
              {'id': 'g', 'name': 'Garage'},
              {'id': 'w', 'name': 'Warehouse'},
            ],
          };
        }
        return {
          'items': [
            {
              'item_id': 'a',
              'name': 'Hand drill',
              'location': 'Garage',
              'part_number': 'AB-123',
            },
            {'item_id': 'b', 'name': 'Spanner', 'location': 'Warehouse'},
          ],
        };
      };
      await tester.pumpWidget(
        MaterialApp(
          home: SpaceLabelsPage(
            api: fixture.api,
            spaceName: 'Inventory',
            loadTemplates: ({account}) async =>
                LabelLibrary({'templates': [], 'assignments': {}}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'AB123');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      expect(find.text('Print 1 label'), findsOneWidget);
      expect(find.text('Save label'), findsOneWidget);
      await tester.tap(find.text('Spaces'));
      await tester.pumpAndSettle();
      expect(find.text('Save label'), findsNothing);
      expect(find.text('Warehouse'), findsOneWidget);
      await tester.tap(find.text('Garage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview label'));
      await tester.pumpAndSettle();
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<LabelPainter>()
          .single;
      expect(painter.content.url, 'https://findez.ai/inventory?space=Garage');
      expect(painter.content.values['quantity'], '1');
    },
  );

  testWidgets(
    'stock suggestion follows the new shape and a size can be chosen before items',
    (tester) async {
      PaperSettings? choice;
      double height = 200;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  choice = await chooseLabelPaper(
                    context,
                    layoutHeight: height,
                    hasItems: false,
                    previous: choice,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brother QL-820NWB').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose items'));
      await tester.pumpAndSettle();
      expect(choice!['width_mm'], 62);
      height = 800;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Suggested · 29 × 62 mm'), findsOneWidget);
      await tester.tap(find.text('Choose items'));
      await tester.pumpAndSettle();
      expect(choice!['width_mm'], 29);
      expect(choice!['height_mm'], 62);
    },
  );
  testWidgets(
    'an imported driver profile ignores retired stock and preserves the supported size and margins',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'findez.labelPrinterProfiles.v1': jsonEncode([
          {
            'id': 'fixture',
            'name': 'Shop driver',
            'last': 'retired',
            'sizes': [
              {
                'id': 'auto',
                'name': 'Loaded roll',
                'width': 61,
                'height': 30,
                'preferred': true,
                'margins': [1, 2, 3, 4],
              },
            ],
          },
        ]),
      });
      PaperSettings? choice;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  choice = await chooseLabelPaper(context, layoutHeight: 200);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shop driver').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Suggested · Loaded roll'), findsOneWidget);
      await tester.tap(find.text('Continue to print'));
      await tester.pumpAndSettle();
      expect(choice!['paper'], 'label');
      expect(choice!['width_mm'], 61);
      expect(choice!['height_mm'], 30);
      expect(labelPreviewArea(choice), {'width': 55, 'height': 26});
    },
  );
}
