import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/features/inventory/item_variants.dart';

void main() {
  test(
    'Recognized sizes group for display and preserve the underlying items',
    () {
      InventoryItem belt(String id, String name) => InventoryItem.fromJson({
        'item_id': id,
        'name': name,
        'category': 'Hardware',
        'quantity': 2,
      });
      final a = belt('a', 'Timing belt - Tooth Count 120.0');
      final b = belt('b', 'Timing belt - Tooth Count 150.0');
      final misc = belt('misc', 'Timing belt - spare');
      final groups = groupVariants([a, b, misc]);
      expect(groups.length, 2);
      expect(groups.first.items, [same(a), same(b)]);
      expect(variantParts(a.name), ('Timing belt', '120 teeth'));
      expect(variantParts('Shim - Length 1.05 mm'), ('Shim', 'Length 1.05 mm'));
      expect(variantParts(misc.name), isNull);
      expect(a.name, 'Timing belt - Tooth Count 120.0');
      expect(a.quantity, 2);
      expect(b.itemId, 'b');
    },
  );
}
