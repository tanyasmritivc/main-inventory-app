import 'ask_answer.dart';

/// A completed spreadsheet import in the assistant's timeline.
class SpreadsheetReceipt {
  const SpreadsheetReceipt({
    required this.count,
    required this.space,
    required this.spaceId,
    required this.inventoryId,
    required this.timestamp,
  });

  final int count, timestamp;
  final String space, spaceId;
  final String? inventoryId;

  String get description =>
      'Imported $count ${count == 1 ? "item" : "items"} into $space.';

  AskResourceLink? get link {
    if (inventoryId == null || spaceId.isEmpty) return null;
    return AskResourceLink(
      kind: 'space',
      id: spaceId,
      inventoryId: inventoryId!,
      label: space,
    );
  }

  Map<String, dynamic> toJson() => {
    'count': count,
    'space': space,
    'space_id': spaceId,
    'inventory_id': inventoryId,
    'timestamp': timestamp,
  };

  factory SpreadsheetReceipt.fromJson(Map<String, dynamic> json) =>
      SpreadsheetReceipt(
        count: json['count'] as int,
        space: json['space'] as String,
        spaceId: json['space_id'] as String,
        inventoryId: json['inventory_id'] as String?,
        timestamp: json['timestamp'] as int,
      );
}
