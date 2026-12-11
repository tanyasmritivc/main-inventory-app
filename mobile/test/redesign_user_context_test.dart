import 'package:mobile/features/world/first_space.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile/core/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/world/user_context.dart';
import 'package:mobile/core/ui/scroll_edges.dart';

void main() {
  test('setup progress follows the source of a confirmed save', () {
    for (final entry in {
      'text': FirstSpaceAction.chat,
      'spreadsheet': FirstSpaceAction.spreadsheet,
      'photo': FirstSpaceAction.extract,
    }.entries) {
      final draft = {
        'source_kind': entry.key,
        'status': 'saved',
        'receipt': {'saved_count': 1},
      };
      expect(completedCaptureAction(draft), entry.value);
      expect(completedCaptureAction({...draft, 'status': 'draft'}), isNull);
      expect(
        completedCaptureAction({
          ...draft,
          'receipt': {'saved_count': 0},
        }),
        isNull,
      );
    }
  });

  test(
    'explicit inventory type wins, old answers still resolve, unknown is neutral',
    () {
      UserContext profile(Map answers) =>
          UserContext(answers: answers, child: const SizedBox());
      for (final kit in [
        'products',
        'warehouse',
        'tools',
        'engineering',
        'robotics',
        'lab',
        'home',
      ]) {
        expect(profile({'use_case': 'home', 'keep_track': kit}).kit, kit);
      }
      expect(profile({'use_case': 'workshop'}).kit, 'tools');
      expect(profile({'tracked_in': 'shopify'}).importFirst, isTrue);
      expect(profile({'tracked_in': 'nowhere'}).importFirst, isFalse);
      expect(profile({}).kit, 'mixed');
      expect(
        const UserContext(
          hasStock: true,
          spaceName: 'Shelf A',
          child: SizedBox(),
        ).example,
        contains('Shelf A'),
      );
    },
  );

  test(
    'bin art uses units and keeps other saved Space IDs out of the result',
    () {
      InventoryItem item(String category, int units, String? space) =>
          InventoryItem.fromJson({
            'id': category,
            'name': category,
            'category': category,
            'quantity': units,
            'space_id': space,
            'location': 'Shelf',
          });
      final hints = UserContext.spaceHints(
        [
          item('Tools', 2, 'a'),
          item('Electronics', 10, null),
          item('Tools', 90, 'b'),
        ],
        [
          {'id': 'a', 'name': 'Shelf', 'item_count': 2},
        ],
      );
      expect(hints['a']?.bin, 'electronics');
      expect(hints['a']?.units, 12);
      expect(hints['b'], isNull);
      expect(
        UserContext.dominantBin([
          item('Motion', 4, 'a'),
          item('Tools', 4, 'a'),
        ]),
        isNull,
      );
    },
  );

  test(
    'goals use authorized names and preserve a neutral welcome when skipped',
    () {
      UserContext profile(String? goal, {bool stock = false}) => UserContext(
        answers: {'main_need': goal, 'tracked_in': 'spreadsheet'},
        hasStock: stock,
        itemName: stock ? 'AA batteries' : null,
        spaceName: stock ? 'Drawer' : null,
        child: const SizedBox(),
      );
      expect(profile('counts').welcomeDetail, contains('spreadsheet'));
      expect(
        profile('find', stock: true).example,
        'Where can I find AA batteries?',
      );
      expect(
        profile('counts', stock: true).example,
        'How many AA batteries do we have?',
      );
      expect(
        profile('counts', stock: true).stockSuggestion(canEdit: false),
        isNull,
      );
      expect(
        profile('shared', stock: true).questionAbout('Drawer'),
        contains('checked out'),
      );
      expect(profile(null).welcomeDetail, contains('one item'));
    },
  );

  testWidgets('floating blur follows both edges of the active list', (
    tester,
  ) async {
    final edges = ScrollEdges();
    final controller = ScrollController();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: edges.track(
          ListView(
            controller: controller,
            children: const [SizedBox(height: 2400)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(edges.value, (top: false, bottom: true));
    controller.jumpTo(150);
    await tester.pumpAndSettle();
    expect(edges.value, (top: true, bottom: true));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(edges.value, (top: true, bottom: false));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    edges.dispose();
  });
}
