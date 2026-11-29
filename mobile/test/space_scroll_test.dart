import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/inventory/inventory_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

Future<void> Function(String)? spaceScrollCapture;

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  for (final brightness in Brightness.values) {
    testWidgets('Space has one lazy scrolling viewport ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      fixture.respond = (request) => {
        if (request.path.endsWith('/review-items'))
          'items': List.generate(
            80,
            (i) => {'id': '$i', 'name': 'Pending $i', 'location': 'Workbench'},
          ),
      };
      final items = List.generate(
        1000,
        (i) => InventoryItem.fromJson({
          'space_id': 'workbench',
          'item_id': 'item-$i',
          'name': 'Timing belt ${i.toString().padLeft(4, '0')}',
          'quantity': i % 12 + 1,
          'category': 'Hardware',
          'location': 'Workbench',
        }),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('space-scroll-frame'),
          child: MaterialApp(
            theme: AppTheme.create(brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                viewInsets: EdgeInsets.zero,
              ),
              child: child!,
            ),
            home: LocationItemsPage(
              api: ApiClient.forInventory(
                fixture.api,
                InventoryContext.fromJson(
                  inventory('inv'),
                  accountId: fixture.account,
                  expectedInventory: 'inv',
                ),
                isCurrent: () => true,
              ),
              spaceId: 'workbench',
              location: 'Workbench',
              items: items,
              allItems: items,
              thresholds: {for (final item in items) item.itemId: 20},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Timing belt 0999'), findsNothing);
      expect(find.byType(Dismissible).evaluate().length, lessThan(20));
      await spaceScrollCapture?.call('detail-${brightness.name}');
      final headerLabels = [
        'Workbench',
        'Items',
        'Review & low quantity',
        'Print item labels',
        'Import orders',
        'Ask FindEZ',
        'Orders',
        'All',
      ];
      Future<void> checkHeader(List<String> labels) async {
        for (final label in labels) {
          expect(find.text(label).hitTestable(), findsWidgets, reason: label);
        }
        for (var i = 0; i < 3; i++) {
          await tester.dragFrom(const Offset(190, 700), const Offset(0, -460));
          await tester.pumpAndSettle();
        }
        for (final label in labels) {
          expect(find.text(label).hitTestable(), findsNothing, reason: label);
        }
        await tester.dragFrom(const Offset(190, 400), const Offset(0, 90));
        await tester.pumpAndSettle();
        for (final label in labels) {
          expect(
            find.text(label).hitTestable(),
            findsWidgets,
            reason: 'reveal $label',
          );
        }
      }

      await checkHeader(headerLabels);
      expect(find.text('Timing belt 0000').hitTestable(), findsNothing);
      expect(find.byType(Dismissible).evaluate().length, lessThan(25));
      await spaceScrollCapture?.call('detail-scrolled-${brightness.name}');
      await tester.tap(find.text('Review & low quantity').hitTestable());
      await tester.pumpAndSettle();
      const reviewLabels = [
        'Workbench',
        'Items',
        'Review & low quantity',
        'Review',
        'Low quantity',
      ];
      await checkHeader(reviewLabels);
      await tester.tap(find.text('Low quantity').hitTestable());
      await tester.pumpAndSettle();
      await checkHeader(reviewLabels);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
