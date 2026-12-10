import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/features/inventory/inventory_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  testWidgets(
    'refresh keeps a legacy location-only item and excludes a different saved Space ID',
    (tester) async {
      fixture.respond = (r) {
        if (r.path.endsWith('/spaces')) {
          return {
            'spaces': [
              {'id': 'bench', 'name': 'Bench'},
            ],
          };
        }
        if (r.path.endsWith('/search_items')) {
          return {
            'items': [
              {
                'item_id': 'legacy',
                'name': 'Legacy wrench',
                'location': 'Bench',
                'quantity': 1,
              },
              {
                'item_id': 'other',
                'name': 'Other wrench',
                'location': 'Bench',
                'space_id': 'other-bench',
                'quantity': 1,
              },
            ],
          };
        }
        return <String, dynamic>{};
      };
      await tester.pumpWidget(
        MaterialApp(
          home: LocationItemsPage(
            api: fixture.api,
            location: 'Bench',
            spaceId: 'bench',
            items: const [],
            allItems: const [],
            thresholds: const {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(find.text('Legacy wrench'), findsOneWidget);
      expect(find.text('Other wrench'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('open Space follows its ID through rename and removal', (
    tester,
  ) async {
    var name = 'Old bench';
    var deleted = false;
    fixture.respond = (request) {
      if (request.path.endsWith('/spaces')) {
        return {
          'spaces': [
            if (!deleted) {'id': 'bench', 'name': name},
          ],
        };
      }
      if (request.path.endsWith('/search_items')) {
        return {'items': [], 'parsed': {}};
      }
      return {'display_name': 'Test', 'unread_count': 0, 'notifications': []};
    };
    await tester.pumpWidget(
      MaterialApp(
        home: LocationItemsPage(
          api: fixture.api,
          location: name,
          spaceId: 'bench',
          items: const <InventoryItem>[],
          allItems: const <InventoryItem>[],
          thresholds: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Old bench.', findRichText: true), findsOneWidget);
    name = 'Renamed on web';
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Old bench.', findRichText: true), findsNothing);
    expect(find.text('Renamed on web.', findRichText: true), findsOneWidget);
    deleted = true;
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Space unavailable'), findsOneWidget);
    expect(find.text('Renamed on web.', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
