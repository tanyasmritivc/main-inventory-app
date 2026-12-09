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
        'Workbench.',
        'All items',
        'Needs attention',
        'Orders',
      ];
      Future<void> checkHeader(List<String> labels) async {
        for (final label in labels) {
          expect(
            find.text(label, findRichText: true).hitTestable(),
            findsWidgets,
            reason: label,
          );
        }
        for (var i = 0; i < 3; i++) {
          await tester.dragFrom(const Offset(190, 700), const Offset(0, -460));
          await tester.pumpAndSettle();
        }
        for (final label in labels) {
          expect(
            find.text(label, findRichText: true).hitTestable(),
            findsNothing,
            reason: label,
          );
        }
        // Track an actual row while reversing direction deep in the list.
        // A second moving viewport would displace or clip it as the header opens.
        final row = find
            .byWidgetPredicate((widget) {
              final text = widget is Text ? widget.data : null;
              return text != null &&
                  (text.startsWith('Timing belt') ||
                      text.startsWith('Pending '));
            })
            .hitTestable()
            .evaluate()
            .firstWhere((element) {
              final y = tester.getCenter(find.byWidget(element.widget)).dy;
              return y > 400 && y < 650;
            });
        final anchor = find.byWidget(row.widget);
        final gesture = await tester.startGesture(const Offset(180, 520));
        await gesture.moveBy(const Offset(0, 36));
        await tester.pump();
        final scroll = Scrollable.of(row).position;
        final startPixels = scroll.pixels;
        for (final dy in [16.0, 16.0, -12.0, 16.0]) {
          final previousPixels = scroll.pixels;
          final before = tester.getCenter(anchor).dy;
          await gesture.moveBy(Offset(0, dy));
          await tester.pump(const Duration(milliseconds: 16));
          // iOS applies touch slop at drag start. Compare the card with
          // the distance the scroll physics actually accepted.
          final travel = previousPixels - scroll.pixels;
          expect(tester.getCenter(anchor).dy - before, closeTo(travel, 1));
          expect(travel * dy, greaterThanOrEqualTo(0));
        }
        expect(startPixels - scroll.pixels, greaterThan(10));
        await tester.pump(const Duration(milliseconds: 250));
        final releasedAt = tester.getCenter(anchor).dy;
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.getCenter(anchor).dy, closeTo(releasedAt, 1));

        for (final label in labels) {
          expect(
            find.text(label, findRichText: true).hitTestable(),
            findsWidgets,
            reason: 'reveal $label',
          );
        }
      }

      await checkHeader(headerLabels);
      expect(find.text('Timing belt 0000').hitTestable(), findsNothing);
      expect(find.byType(Dismissible).evaluate().length, lessThan(25));
      await spaceScrollCapture?.call('detail-scrolled-${brightness.name}');
      await tester.tap(find.text('Needs attention').hitTestable());
      await tester.pumpAndSettle();
      const reviewLabels = [
        'Workbench.',
        'All items',
        'Needs attention',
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
