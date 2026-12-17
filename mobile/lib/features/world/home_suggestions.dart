import 'home_petal.dart';
import 'user_context.dart';

enum HomeAction {
  restock,
  alerts,
  loans,
  beforeBuying,
  recentImport,
  sheet,
  camera,
}

typedef HomeSuggestion = ({
  HomeAction action,
  String title,
  String detail,
  HomePetalArt art,
});

List<HomeSuggestion> homeSuggestions({
  required UserContext user,
  required bool canEdit,
  required bool? hasStock,
  required Set<String> done,
  List<String> low = const [],
  bool? hasAlerts,
  bool? hasLoans,
  bool shared = false,
  String? recentSpace,
  String? hiddenGoal,
}) {
  final goal = user.answers['main_need'];
  final item = user.itemName;
  final rows = <HomeSuggestion>[];
  final noun = user.noun == 'stock' ? 'items' : user.noun;
  void first(HomeAction action, String title, String detail, HomePetalArt art) {
    if (rows.isEmpty) {
      rows.add((action: action, title: title, detail: detail, art: art));
    }
  }

  if (low.isNotEmpty) {
    final label = low.length == 1 && noun.endsWith('s')
        ? noun.substring(0, noun.length - 1)
        : noun;
    first(
      HomeAction.restock,
      'Restock ${low.length} $label',
      low.length == 1 ? low.first : '${low.first} and ${low.length - 1} more',
      HomePetalArt.low,
    );
  }
  if (hiddenGoal != (goal ?? 'setup')) {
    if (canEdit &&
        goal == 'counts' &&
        hasAlerts == false &&
        item != null &&
        !done.contains('lowStock')) {
      first(
        HomeAction.alerts,
        'Set low-stock alerts',
        'Know before $item runs out',
        HomePetalArt.bell,
      );
    }
    if (shared &&
        hasStock == true &&
        hasLoans == false &&
        !done.contains('loans')) {
      first(
        HomeAction.loans,
        'Track who has what',
        'See who borrowed what',
        HomePetalArt.people,
      );
    }
    if (goal == 'dupes' && item != null && !done.contains('beforeBuying')) {
      first(
        HomeAction.beforeBuying,
        'Ask before you buy',
        '"Do we already have $item?"',
        HomePetalArt.chat,
      );
    }
  }
  if (recentSpace != null) {
    first(
      HomeAction.recentImport,
      "What's in $recentSpace?",
      'Ask about your newest Space',
      HomePetalArt.chat,
    );
  }
  if (canEdit &&
      hasStock == false &&
      !done.contains('spreadsheet') &&
      (user.importFirst || done.contains('extract'))) {
    first(
      HomeAction.sheet,
      user.importTitle,
      user.importHint,
      HomePetalArt.sheet,
    );
  }
  if (canEdit && !done.contains('extract')) {
    rows.add((
      action: HomeAction.camera,
      title: 'Snap a shelf',
      detail: 'Add a shelf from a photo',
      art: HomePetalArt.camera,
    ));
  }
  return rows;
}
