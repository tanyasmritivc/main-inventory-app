import '../../core/api_client.dart';

/// A presentation group only. Keep identifiers and quantities on the original rows.
class ItemVariants {
  ItemVariants(this.name);
  final String name;
  final List<InventoryItem> items = [];
}

final _dimension = RegExp(
  r'^(?:tooth count|length|width|diameter|bore|size)\s*[:=]?\s*\d+(?:\.\d+)?(?:\s*(?:mm|cm|in|teeth))?$|^\d+(?:\.\d+)?\s*(?:mm|cm|in|teeth)$',
  caseSensitive: false,
);

(String, String)? variantParts(String name) {
  final pieces = name.split(' - ');
  if (pieces.length != 2 ||
      pieces.first.trim().isEmpty ||
      !_dimension.hasMatch(pieces.last.trim())) {
    return null;
  }
  final label = pieces.last.trim().replaceAllMapped(
    RegExp(r'(\d+)\.0+(?=\s|$)'),
    (m) => m[1]!,
  );
  final teeth = RegExp(
    r'^tooth count\s*[:=]?\s*(\d+)$',
    caseSensitive: false,
  ).firstMatch(label);
  return (pieces.first.trim(), teeth == null ? label : '${teeth[1]} teeth');
}

List<ItemVariants> groupVariants(Iterable<InventoryItem> items) {
  final groups = <(String, String, String), ItemVariants>{};
  for (final item in items) {
    final variant = variantParts(item.name);
    final key = (
      item.category,
      variant?.$1 ?? item.displayName,
      variant == null ? item.itemId : '',
    );
    (groups[key] ??= ItemVariants(
      variant?.$1 ?? item.displayName,
    )).items.add(item);
  }
  return groups.values.toList();
}
