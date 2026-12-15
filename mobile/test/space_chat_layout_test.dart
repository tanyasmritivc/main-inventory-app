import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/core/ui/native_presentation.dart';
import 'package:mobile/core/ui/native_menu_button.dart';
import 'package:mobile/features/inventory/inventory_page.dart';
import 'package:mobile/features/inventory/space_labels_page.dart';
import 'package:mobile/features/world/space_order_import.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

Future<void> Function(String)? layoutCapture;
void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  Future<void> openSpace(WidgetTester tester, {bool viewer = false}) async {
    // These menu tests target Flutter popups. UIKit menus live outside the widget tree.
    debugNativePresentationOverride = false;
    addTearDown(() => debugNativePresentationOverride = null);
    fixture.respond = (request) {
      if (request.path.endsWith('/review-items')) {
        expectSync(request.path, '/inventories/inv/review-items');
        return {
          'items': [
            for (final name in ['Garage', 'Basement'])
              {'id': name, 'name': 'Review $name', 'location': name},
          ],
        };
      }
      if (request.path.endsWith('/orders')) {
        expectSync(request.queryParameters['space_id'], 'garage');
        return {
          'order_scope_id': 'garage',
          'can_manage': true,
          'space_orders_supported': true,
        };
      }
      return <String, dynamic>{};
    };
    final api = ApiClient.forInventory(
      fixture.api,
      InventoryContext.fromJson(
        inventory('inv', role: viewer ? 'viewer' : 'editor'),
        accountId: fixture.account,
        expectedInventory: 'inv',
      ),
      isCurrent: () => true,
    );
    final all = [
      for (final (name, space, quantity) in [
        ('Belt', 'garage', 2),
        ('Motor', 'garage', 7),
        ('Wheel', 'basement', 0),
      ])
        InventoryItem.fromJson({
          'item_id': name,
          'name': name,
          'quantity': quantity,
          'category': name == 'Motor' ? 'Electronics' : 'Hardware',
          'space_id': space,
        }),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: LocationItemsPage(
          api: api,
          location: 'Garage',
          spaceId: 'garage',
          items: all.where((i) => i.spaceId == 'garage').toList(),
          allItems: all,
          thresholds: const {'Belt': 2},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Space swipes between inventory, its review queue and low quantities',
    (tester) async {
      await openSpace(tester);
      await tester.drag(find.text('Belt').hitTestable(), const Offset(-650, 0));
      await tester.pumpAndSettle();
      expect(
        find.text('Garage.', findRichText: true).hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Review Garage').hitTestable(), findsOneWidget);
      expect(find.text('Review Basement'), findsNothing);
      await tester.tap(find.text('Low quantity').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Belt').hitTestable(), findsOneWidget);
      expect(find.text('Motor').hitTestable(), findsNothing);
      expect(find.text('Wheel'), findsNothing);
      await tester.drag(find.text('Belt').hitTestable(), const Offset(650, 0));
      await tester.pumpAndSettle();
      expect(find.text('Motor').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Space options'));
      await tester.pumpAndSettle();
      expect(find.text('Print item labels').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Space keeps secondary destinations in its menu and categories in filters',
    (tester) async {
      await openSpace(tester);
      expect(find.text('Orders'), findsNothing);
      expect(find.text('Projects'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Hardware'), findsNothing);
      await tester.tap(find.byTooltip('Space options'));
      await tester.pumpAndSettle();
      expect(find.text('Orders'), findsOneWidget);
      expect(find.text('Projects'), findsOneWidget);
      Navigator.of(tester.element(find.text('Projects'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sort and filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Hardware'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Belt'), findsOneWidget);
      expect(find.text('Motor'), findsNothing);
      await tester.tap(find.byTooltip('Clear category'));
      await tester.pumpAndSettle();
      expect(find.text('Motor'), findsOneWidget);
    },
  );
  testWidgets('menu actions open this Space in labels and order import', (
    tester,
  ) async {
    await openSpace(tester);
    await tester.tap(find.byTooltip('Space options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Print item labels').hitTestable());
    await tester.pumpAndSettle();
    expect(
      tester.widget<SpaceLabelsPage>(find.byType(SpaceLabelsPage)).spaceId,
      'garage',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Space options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import orders').hitTestable());
    await tester.pumpAndSettle();
    expect(
      tester.widget<SpaceOrderImport>(find.byType(SpaceOrderImport)).spaceId,
      'garage',
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('viewers can print and cannot import using the Space menu', (
    tester,
  ) async {
    await openSpace(tester, viewer: true);
    await tester.tap(find.byTooltip('Space options'));
    await tester.pumpAndSettle();
    expect(find.text('Print item labels').hitTestable(), findsOneWidget);
    expect(find.text('Import orders').hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  for (final brightness in Brightness.values) {
    for (final empty in [false, true]) {
      testWidgets(
        'header search and in-flow Ask ${brightness.name} empty=$empty',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          fixture.respond = (_) => <String, dynamic>{};
          final api = ApiClient.forInventory(
            fixture.api,
            InventoryContext.fromJson(
              inventory('layout-inventory'),
              accountId: 'actor-a',
              expectedInventory: 'layout-inventory',
            ),
            isCurrent: () => true,
          );
          final items = empty
              ? <InventoryItem>[]
              : ['Screws', 'Washers']
                    .map(
                      (name) => InventoryItem.fromJson({
                        'item_id': name,
                        'name': name,
                        'quantity': 2,
                        'category': 'Hardware',
                        'location': 'Workbench',
                      }),
                    )
                    .toList();
          await tester.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('layout-frame'),
              child: MaterialApp(
                theme: AppTheme.create(brightness),
                home: LocationItemsPage(
                  api: api,
                  location: 'Workbench',
                  spaceId: 'workbench',
                  items: items,
                  allItems: items,
                  thresholds: const {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);
          expect(find.text('Search items'), findsOneWidget);
          expect(
            find.byTooltip('Sort and filter').hitTestable(),
            findsOneWidget,
          );
          expect(find.text('Items to finish'), findsNothing);
          final ask = usesNativePresentation
              ? find.byWidgetPredicate(
                  (w) => w is NativeToolbarButton && w.label == 'Ask FindEZ',
                )
              : find.byTooltip('Ask FindEZ');
          if (usesNativePresentation) {
            expect(tester.widget<NativeToolbarButton>(ask).symbolSize, 16);
            expect(tester.getSize(ask), const Size(44, 44));
          }
          expect(ask.hitTestable(), findsOneWidget);
          expect(
            tester.getBottomLeft(ask).dy,
            lessThan(
              tester
                  .getTopLeft(
                    find.text(empty ? 'This space is empty' : 'Screws'),
                  )
                  .dy,
            ),
          );
          expect(
            tester
                .getRect(ask)
                .overlaps(tester.getRect(find.byIcon(Icons.add_rounded).last)),
            isFalse,
          );
          await layoutCapture?.call(
            '${brightness.name}-${empty ? 'empty' : 'items'}',
          );
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);
          if (!empty) {
            await tester.enterText(find.byType(TextField), 'Washer');
            // Submit the native keyboard's Search action before checking the
            // lazy list; a software keyboard can otherwise cover its rows.
            await tester.testTextInput.receiveAction(TextInputAction.search);
            await tester.pumpAndSettle();
            expect(find.text('Screws'), findsNothing);
            expect(find.text('Washers'), findsOneWidget);
          }
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), '');
          await tester.pumpAndSettle();
          await tester.testTextInput.receiveAction(TextInputAction.search);
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);
          if (!empty) {
            // iOS animates keyboard dismissal after sending its search action.
            await tester.pump(const Duration(milliseconds: 400));
            await tester.scrollUntilVisible(
              find.text('Screws'),
              100,
              scrollable: find
                  .descendant(
                    of: find.byKey(const PageStorageKey('space-items')),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            expect(find.text('Screws'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
