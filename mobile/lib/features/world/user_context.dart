import '../../core/inventory_context.dart' show spaceIdentifier;
import 'package:flutter/widgets.dart';
import '../../core/api_client.dart' show InventoryItem;

typedef SpacePreview = ({
  String? bin,
  String? item,
  int units,
  int low,
  List<String> photos,
});

enum StockSuggestion {
  lowStock(
    'Set low-stock alerts',
    'Choose a Space to review quantities',
    'bin',
  ),
  loans('Track who has what', 'Open the check-out tracker', 'bin'),
  beforeBuying('Ask before you buy', 'Check what you already have', 'bubble');

  const StockSuggestion(this.title, this.detail, this.artwork);
  final String title, detail, artwork;
}

/// Presentation preferences for the active organization. A Space ID or a user's
/// ability to see or edit it is always resolved by the existing scoped client.
class UserContext extends InheritedWidget {
  const UserContext({
    super.key,
    required super.child,
    this.answers = const {},
    this.hasStock = false,
    this.spaceName,
    this.itemName,
  });

  final Map answers;
  final bool hasStock;
  final String? spaceName, itemName;

  /// Only use a category when it is the sole leader by unit count.
  static String? dominantBin(Iterable<InventoryItem> items) {
    final totals = <String, int>{};
    for (final item in items) {
      if (item.quantity <= 0) continue;
      final category = item.category.trim().toLowerCase();
      totals.update(
        category,
        (n) => n + item.quantity,
        ifAbsent: () => item.quantity,
      );
    }
    final ranked = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranked.isEmpty ||
        (ranked.length > 1 && ranked[0].value == ranked[1].value)) {
      return null;
    }
    return switch (ranked.first.key) {
      'fasteners' => 'fasteners',
      'motion' => 'motion',
      'electronics' => 'electronics',
      'tools' => 'tools',
      _ => null,
    };
  }

  /// Derive display hints once per directory refresh from that inventory's
  /// cache. Keep saved IDs distinct from legacy name-only associations.
  static Map<String, SpacePreview> spaceHints(
    Iterable<InventoryItem> inventory,
    Iterable<Map<String, dynamic>> spaces, {
    Map<String, int> thresholds = const {},
  }) {
    final byId = <String, List<InventoryItem>>{};
    final byName = <String, List<InventoryItem>>{};
    for (final item in inventory) {
      final id = item.spaceId;
      if (id != null && id.isNotEmpty) {
        (byId[id] ??= []).add(item);
      } else {
        (byName[item.location] ??= []).add(item);
      }
    }
    final hints = <String, SpacePreview>{};
    for (final space in spaces) {
      final id = spaceIdentifier(space);
      if (id.isEmpty) continue;
      final items = [...?byId[id], ...?byName[space['name']]];
      if (items.isEmpty || space['item_count'] != items.length) continue;
      hints[id] = (
        bin: dominantBin(items),
        low: items
            .where(
              (i) =>
                  i.quantity <=
                  ((i.reorderEnabled
                          ? i.reorderThreshold
                          : thresholds[i.itemId]) ??
                      0),
            )
            .length,
        units: items.fold<int>(0, (total, item) => total + item.quantity),
        photos: items
            .map((item) => item.imageUrl?.trim())
            .whereType<String>()
            .where((url) => url.isNotEmpty)
            .toSet()
            .take(4)
            .toList(),
        item: items
            .map((i) => i.name.trim())
            .where((v) => v.isNotEmpty)
            .firstOrNull,
      );
    }
    return hints;
  }

  static UserContext of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UserContext>() ??
      const UserContext(child: SizedBox.shrink());

  UserContext wrap(Widget page) => UserContext(
    answers: answers,
    hasStock: hasStock,
    spaceName: spaceName,
    itemName: itemName,
    child: page,
  );

  String get kit {
    final choice = answers['keep_track'];
    if (const {
      'mixed',
      'products',
      'warehouse',
      'tools',
      'engineering',
      'robotics',
      'lab',
      'home',
    }.contains(choice)) {
      return choice as String;
    }
    if (answers['tracked_in'] == 'shopify') return 'products';
    return switch (answers['use_case']) {
      'home' => 'home',
      'workshop' => 'tools',
      'robotics' => 'robotics',
      'lab' => 'lab',
      _ => 'mixed',
    };
  }

  StockSuggestion? stockSuggestion({required bool canEdit}) {
    if (!hasStock) return null;
    return switch (answers['main_need']) {
      'counts' when canEdit => StockSuggestion.lowStock,
      'shared' => StockSuggestion.loans,
      'dupes' => StockSuggestion.beforeBuying,
      _ => null,
    };
  }

  String get welcomeDetail {
    if (hasStock && spaceName != null) {
      return 'You can already explore ${spaceName!}. $example';
    }
    return switch (answers['main_need']) {
      'counts' when importFirst =>
        'Bring in your spreadsheet, then ask me how many you have.',
      'counts' =>
        'Give me an item and its count. You can check the quantity here later.',
      'find' =>
        'Tell me where you put something. Next time, you can ask me where it is.',
      'shared' =>
        'Start with a shared item. You can record who borrows it and check who has it.',
      'dupes' =>
        'Add a few $noun you own. Before you buy another, ask me to check.',
      _ => 'Start with a photo or tell me about one item you want to remember.',
    };
  }

  String questionAbout(String space) => switch (answers['main_need']) {
    'counts' => 'How many units are in $space?',
    'shared' => 'Which items in $space are checked out?',
    'dupes' => 'What do I already have in $space?',
    _ => 'What is in $space?',
  };

  bool get importFirst => const {
    'spreadsheet',
    'shopify',
    'another',
  }.contains(answers['tracked_in']);
  String get importTitle => switch (answers['tracked_in']) {
    'shopify' => 'Import from Shopify',
    'another' => 'Import from your old app',
    _ => 'Import a sheet',
  };
  String get importHint => switch (answers['tracked_in']) {
    'shopify' => 'Export products as CSV and send it here',
    'another' => 'Export a CSV and send it here',
    _ => 'Excel, Google Sheets or CSV',
  };
  String get noun => switch (kit) {
    'products' => 'products',
    'warehouse' => 'stock',
    'tools' => 'tools',
    'engineering' || 'robotics' => 'parts',
    'lab' => 'kits',
    'home' => 'things',
    _ => 'items',
  };
  List<(String, int)> get samples => switch (kit) {
    'products' => [
      ('Amber bottle', 12),
      ('Gift box', 8),
      ('Shipping label', 30),
    ],
    'warehouse' => [
      ('Packing carton', 24),
      ('Mailing tube', 8),
      ('Tape roll', 4),
    ],
    'tools' => [('Socket set', 2), ('Clamp', 6), ('Drill bit', 12)],
    'robotics' => [('M3 screw', 60), ('Servo', 4), ('Jumper wire', 10)],
    'engineering' => [
      ('Resistor', 50),
      ('Prototype board', 4),
      ('Header pin', 20),
    ],
    'lab' => [('Test tube', 30), ('Beaker', 6), ('Safety goggles', 8)],
    'home' => [('AA battery', 8), ('HDMI cable', 2), ('Light bulb', 4)],
    _ => [('Small box', 4), ('Tape roll', 2), ('Storage bag', 10)],
  };

  String questionAboutItem(String item) => switch (answers['main_need']) {
    'counts' => 'How many $item do we have?',
    'dupes' => 'Do we already have $item?',
    'shared' => 'Is $item checked out?',
    _ => 'Where can I find $item?',
  };

  String get example {
    if (hasStock) {
      if (itemName != null) {
        return questionAboutItem(itemName!);
      }
      return spaceName == null
          ? 'What is running low?'
          : questionAbout(spaceName!);
    }
    return switch (kit) {
      'products' => 'We got 120 Oud 50ml bottles',
      'warehouse' => 'Received 40 cartons of 12oz mugs',
      'tools' => 'Sam took the 3/8 socket set',
      'engineering' => 'Add 50 resistors to Electronics',
      'robotics' => 'We got 200 M3 screws',
      'lab' => 'Add 30 test tubes to Cabinet B',
      'home' => 'Put the spare batteries in the hall drawer',
      _ => 'Help me record what is on my shelf',
    };
  }

  @override
  bool updateShouldNotify(UserContext oldWidget) =>
      answers != oldWidget.answers ||
      hasStock != oldWidget.hasStock ||
      spaceName != oldWidget.spaceName ||
      itemName != oldWidget.itemName;
}
