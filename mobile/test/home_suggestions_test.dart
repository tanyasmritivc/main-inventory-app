import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/world/home_petal.dart';
import 'package:mobile/features/world/home_suggestions.dart';
import 'package:mobile/features/world/user_context.dart';

void main() {
  List<HomeSuggestion> select({
    String goal = 'counts',
    List<String> low = const [],
    bool? alerts = false,
    bool? loans = false,
    bool shared = true,
    String? item = 'M3 screws',
    String? recent = 'Workshop',
    bool stock = true,
    bool edit = true,
    bool spreadsheet = false,
    Set<String> done = const {},
  }) => homeSuggestions(
    user: UserContext(
      answers: {
        'main_need': goal,
        'keep_track': 'engineering',
        'tracked_in': spreadsheet ? 'spreadsheet' : 'nowhere',
      },
      itemName: item,
      hasStock: stock,
      child: const SizedBox(),
    ),
    canEdit: edit,
    hasStock: stock,
    done: done,
    low: low,
    hasAlerts: alerts,
    hasLoans: loans,
    shared: shared,
    recentSpace: recent,
  );
  test(
    'each higher priority suggestion takes precedence and has the matching art',
    () {
      expect(select(low: ['M3 screws', 'Nuts']).first, (
        action: HomeAction.restock,
        title: 'Restock 2 parts',
        detail: 'M3 screws and 1 more',
        art: HomePetalArt.low,
      ));
      expect(select(low: ['M3 screws']).first.title, 'Restock 1 part');
      expect(select().first, (
        action: HomeAction.alerts,
        title: 'Set low-stock alerts',
        detail: 'Know before M3 screws runs out',
        art: HomePetalArt.bell,
      ));
      expect(select(alerts: true, goal: 'dupes').first, (
        action: HomeAction.loans,
        title: 'Track who has what',
        detail: 'See who borrowed what',
        art: HomePetalArt.people,
      ));
      expect(select(goal: 'dupes', loans: true).first, (
        action: HomeAction.beforeBuying,
        title: 'Ask before you buy',
        detail: '"Do we already have M3 screws?"',
        art: HomePetalArt.chat,
      ));
      expect(select(alerts: null, loans: null).first, (
        action: HomeAction.recentImport,
        title: "What's in Workshop?",
        detail: 'Ask about your newest Space',
        art: HomePetalArt.chat,
      ));
    },
  );
  test(
    'unknown print history skips labels, and missing signals skip dependent actions',
    () {
      expect(
        select(alerts: null, loans: null, recent: null).single.action,
        HomeAction.camera,
      );
      expect(
        select(item: null, loans: true, recent: null).single.action,
        HomeAction.camera,
      );
      expect(
        select(
          goal: 'dupes',
          item: null,
          shared: false,
          recent: null,
        ).single.action,
        HomeAction.camera,
      );
      expect(select(edit: false, shared: false, recent: null), isEmpty);
    },
  );
  test(
    'empty inventory respects import order and avoids repeating or reviving completed actions',
    () {
      final sheet = select(
        stock: false,
        item: null,
        recent: null,
        spreadsheet: true,
      );
      expect(sheet.map((s) => s.action), [HomeAction.sheet, HomeAction.camera]);
      expect(sheet.first.art, HomePetalArt.sheet);
      expect(
        select(stock: false, item: null, recent: null).single.action,
        HomeAction.camera,
      );
      expect(
        select(
          stock: false,
          item: null,
          recent: null,
          done: {'extract', 'spreadsheet'},
        ),
        isEmpty,
      );
      expect(
        select(done: {'lowStock', 'loans'}).first.action,
        HomeAction.recentImport,
      );
    },
  );
}
