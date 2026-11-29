import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/low_stock_prefs.dart';
import '../inventory/item_detail_sheet.dart';

/// Barcode matches contain only a preview. Load the full record before
/// opening the editor, using the same inventory or share as the scan.
Future<void> openScannedItem(
  BuildContext context,
  ApiClient api,
  String itemId, {
  String? shareId,
  String permission = 'edit',
  required VoidCallback onItemUpdated,
}) async {
  if (itemId.isEmpty) {
    throw const AskRequestException('This scan did not identify a saved item.');
  }
  final inventory = api.inventoryContext;
  InventoryItem? item;
  if (shareId != null) {
    final rows = await api.getShareInventory(shareId);
    final row = rows
        .whereType<Map<String, dynamic>>()
        .where((entry) => entry['item_id'] == itemId)
        .firstOrNull;
    if (row != null) item = InventoryItem.fromJson(row);
  } else if (inventory != null && api.teamId == null) {
    final world = inventory.organizationId ?? 'personal';
    final response = await api.collaboration(
      '/worlds/${Uri.encodeComponent(world)}/resources/${Uri.encodeComponent(inventory.inventoryId)}/item/${Uri.encodeComponent(itemId)}',
    );
    final row = response['resource'];
    if (response['inventory_id'] == inventory.inventoryId &&
        row is Map<String, dynamic> &&
        row['item_id'] == itemId) {
      item = InventoryItem.fromJson(row);
    }
  } else {
    final result = await api.searchItems(query: '');
    item = result.items.where((entry) => entry.itemId == itemId).firstOrNull;
  }
  if (item == null) {
    throw const AskRequestException('This item is no longer available here.');
  }
  final thresholds = await LowStockPrefs.loadAll();
  if (!context.mounted) return;
  api.assertCurrentContext();
  await showItemDetailSheet(
    context,
    item: item,
    api: api,
    shareId: shareId,
    permission: permission,
    spaceName: item.location,
    initialThreshold: thresholds[itemId],
    onItemUpdated: (_) => onItemUpdated(),
  );
}
