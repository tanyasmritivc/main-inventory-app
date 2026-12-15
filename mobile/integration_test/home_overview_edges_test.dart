import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/ui/utility_page.dart';
import 'package:mobile/features/home/home_overview.dart';
import 'package:mobile/features/world/inventory_inbox.dart';
import 'package:mobile/features/world/user_context.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final mode in Brightness.values) {
    testWidgets(
      'Home prompts wrap and Overview uses UIKit edges in ${mode.name}',
      (tester) async {
        const name = 'M4x40mm Half Threaded Stainless Steel Socket Head Screw';
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(mode),
            home: Builder(
              builder: (context) => Scaffold(
                body: UserContext(
                  hasStock: true,
                  itemName: name,
                  child: InventoryInbox(
                    organization: 'Workshop',
                    items: 298,
                    spaces: 1,
                    done: const {},
                    hasStock: true,
                    otherChats: const [],
                    canEditStock: true,
                    onAction: (_) {},
                    onChat: () {},
                    onOpenThread: (_) {},
                    onStockAction: (_) {},
                    onRefresh: () async {},
                    onOverview: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => UtilityPage(
                            title: 'Overview',
                            extendBodyToBottom: true,
                            body: HomeOverview(
                              title: 'Overview',
                              floatingControls: true,
                              items: const [],
                              spaces: List.generate(
                                20,
                                (i) => {'name': 'Shelf $i', 'item_count': 2},
                              ),
                              pendingReviews: 0,
                              lowStock: 0,
                              outOfStock: 0,
                              lentOut: 0,
                              onAsk: (_) {},
                              onChooseSpace: () {},
                              onOpenReview: () {},
                              onOpenLowStock: () {},
                              onOpenOutOfStock: () {},
                              onOpenCheckouts: () {},
                              onOpenItem: (_) {},
                              onOpenSpace: (_) {},
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final prompt = find.text('Where can I find $name?');
        await tester.ensureVisible(prompt);
        await tester.pumpAndSettle();
        final panel = tester.getRect(
          find.ancestor(of: prompt, matching: find.byType(Card)).first,
        );
        expect(
          tester.getTopLeft(find.text('Suggested')).dx,
          closeTo(panel.left + 4, .01),
        );
        expect(tester.getBottomRight(prompt).dy, lessThan(panel.bottom - 10));
        final overview = find.widgetWithText(TextButton, 'Overview');
        await tester.ensureVisible(overview);
        await tester.tap(overview);
        await tester.pumpAndSettle();
        final summary = find.text('298 items.');
        await tester.ensureVisible(summary);
        await tester.tap(summary);
        await tester.pumpAndSettle();
        expect(find.text('Overview'), findsOneWidget);
        expect(find.byType(AppBar), findsNothing);
        await tester.drag(find.byType(ListView), const Offset(0, -220));
        await tester.pumpAndSettle();
        final edges = tester
            .widgetList<UiKitView>(find.byType(UiKitView))
            .where((v) => v.viewType == 'com.findez.app/scroll-material');
        expect(edges.map((v) => (v.creationParams as Map)['top']).toSet(), {
          true,
          false,
        });
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(InventoryInbox), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
