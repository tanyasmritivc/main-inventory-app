import 'package:flutter/cupertino.dart'
    show CupertinoScrollbar, CupertinoSlidingSegmentedControl;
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
    testWidgets(
      'Space keeps rows lazy and the shared header stationary during tab changes ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        fixture.respond = (request) => {
          if (request.path.endsWith('/review-items'))
            'items': List.generate(
              80,
              (i) => {
                'id': '$i',
                'name': 'Pending $i',
                'location': 'Workbench',
              },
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
              theme: AppTheme.create(
                brightness,
              ).copyWith(platform: TargetPlatform.iOS),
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
        final title = find.text('Workbench.', findRichText: true);
        final selector = find.text('Needs attention');
        final item = find.text('Timing belt 0000');
        final titleBounds = tester.getRect(title);
        final control = find.byType(CupertinoSlidingSegmentedControl<int>);
        final selectorBounds = tester.getRect(control);
        final itemX = tester.getCenter(item).dx;

        await tester.tap(selector);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 90));
        expect(tester.getRect(title), titleBounds);
        expect(tester.getRect(control), selectorBounds);
        expect(tester.getCenter(item).dx, lessThan(itemX - 1));
        await tester.pumpAndSettle();
        final pending = find.text('Pending 0');
        final pendingX = tester.getCenter(pending).dx;
        await tester.tap(find.text('All items'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 90));
        expect(tester.getRect(title), titleBounds);
        expect(tester.getRect(control), selectorBounds);
        expect(tester.getCenter(pending).dx, greaterThan(pendingX + 1));
        await tester.pumpAndSettle();

        final headerLabels = [
          'Workbench.',
          'All items',
          'Needs attention',
          '1000 running low',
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
            await tester.dragFrom(
              const Offset(190, 700),
              const Offset(0, -460),
            );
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
          // The row should move by exactly the accepted vertical scroll distance.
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
          final outer = tester
              .state<NestedScrollViewState>(find.byType(NestedScrollView))
              .outerController;
          double visibleOffset() => scroll.pixels + outer.offset;
          final startPixels = visibleOffset();
          for (final dy in [16.0, 16.0, -12.0, 16.0]) {
            final previousPixels = visibleOffset();
            final before = tester.getCenter(anchor).dy;
            await gesture.moveBy(Offset(0, dy));
            await tester.pump(const Duration(milliseconds: 16));
            // iOS applies touch slop at drag start. Compare the card with
            // the distance the scroll physics actually accepted.
            final travel = previousPixels - visibleOffset();
            expect(tester.getCenter(anchor).dy - before, closeTo(travel, 1));
            expect(travel * dy, greaterThanOrEqualTo(0));
          }
          expect(startPixels - visibleOffset(), greaterThan(10));
          final painter = tester
              .widgetList<CustomPaint>(
                find.descendant(
                  of: find.byType(CupertinoScrollbar),
                  matching: find.byType(CustomPaint),
                ),
              )
              .map((w) => w.foregroundPainter)
              .whereType<ScrollbarPainter>()
              .first;
          expect(painter.thickness, 2.5);
          expect(painter.fadeoutOpacityAnimation.value, greaterThan(0));
          await spaceScrollCapture?.call('detail-scrolled-${brightness.name}');
          await tester.pump(const Duration(milliseconds: 250));
          final releasedAt = tester.getCenter(anchor).dy;
          await gesture.up();
          await tester.pumpAndSettle();
          expect(tester.getCenter(anchor).dy, closeTo(releasedAt, 1));
          for (
            var i = 0;
            i < 25 && painter.fadeoutOpacityAnimation.value > 0;
            i++
          ) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(painter.fadeoutOpacityAnimation.value, 0);

          for (final label in labels) {
            expect(
              find.text(label, findRichText: true).hitTestable(),
              findsNothing,
              reason: 'Small reverse drags must not reveal $label',
            );
          }
          expect(find.byTooltip('Space options').hitTestable(), findsNothing);
          expect(find.byType(CupertinoScrollbar), findsOneWidget);
          // Return to the top without triggering pull-to-refresh on the review tab.
          outer.jumpTo(0);
          await tester.pumpAndSettle();
          expect(find.byTooltip('Space options').hitTestable(), findsOneWidget);
          for (final label in labels) {
            expect(
              find.text(label, findRichText: true).hitTestable(),
              findsWidgets,
              reason: 'Return to $label',
            );
          }
        }

        await checkHeader(headerLabels);
        expect(find.text('Timing belt 0000').hitTestable(), findsOneWidget);
        expect(find.byType(Dismissible).evaluate().length, lessThan(25));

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
      },
    );
  }
}
