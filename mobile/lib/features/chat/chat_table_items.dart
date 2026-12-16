import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/ask_answer.dart';

String _key(String value) => value.trim().toLowerCase();

/// Resolve plain-text rows against current, authorized records. The count in an
/// old reply is a snapshot and is never used to select an item.
class ChatItemLookup {
  const ChatItemLookup(
    this.label,
    this.field, {
    this.column,
    this.space,
    this.partNumber,
  });
  final String label, field;
  final String? column, space, partNumber;

  static ChatItemLookup? fromRow(
    List<String> headers,
    List<String> row,
    int leading,
    String introduction,
  ) {
    final title = row[leading].replaceAll(RegExp(r'^\*\*|\*\*$'), '').trim();
    if (title.isEmpty || title.contains(RegExp(r'[\[\]`<>]'))) return null;
    final keys = headers.map(_key).toList();
    final field = keys[leading];
    String? cell(String header) {
      final index = keys.indexOf(header);
      return index >= 0 && index != leading ? row[index].trim() : null;
    }

    if (const {
      'item',
      'item name',
      'part',
      'part name',
      'name',
      'product',
      'part number',
      'sku',
      'barcode',
    }.contains(field)) {
      return ChatItemLookup(
        title,
        field,
        space: cell('space') ?? cell('location'),
        partNumber: cell('part number'),
      );
    }
    if (!keys.any(
      (h) => const {
        'records',
        'count',
        'record count',
        'items',
        '# items',
        'number of items',
      }.contains(h),
    )) {
      return null;
    }
    final quotedColumn = RegExp(
      r'''["“`']([^"”`'\n]{1,100})["”`']\s+column\b|\bcolumn\s+["“`']([^"”`'\n]{1,100})["”`']''',
      caseSensitive: false,
    ).firstMatch(introduction);
    final column = quotedColumn?.group(1) ?? quotedColumn?.group(2);
    if (column == null &&
        !const {
          'part type',
          'type',
          'category',
          'subcategory',
          'brand',
          'space',
          'location',
        }.contains(field)) {
      return null;
    }
    return ChatItemLookup(
      title,
      field,
      column: column,
      space: cell('space') ?? cell('location'),
    );
  }

  bool matches(InventoryItem item) {
    final value = _key(label);
    if (space != null && _key(space!) != _key(item.location)) return false;
    if (partNumber != null &&
        _key(partNumber!) != _key(item.partNumber ?? '')) {
      return false;
    }
    if (column != null) {
      final imported = item.importData;
      if (imported == null) return false;
      final fields = imported.fields.where(
        (f) => _key(f.name) == _key(column!),
      );
      final blank = const {
        'no type recorded',
        'not recorded',
        'unspecified',
        'blank',
        '(blank)',
        'empty',
      }.contains(value);
      return fields.any((f) => _key(f.value?.toString() ?? '') == value) ||
          (blank &&
              fields.every((f) => (f.value?.toString() ?? '').trim().isEmpty));
    }
    if (field == 'part type' || field == 'type') {
      final fields = item.importData?.fields.where(
        (f) => _key(f.name) == field,
      );
      if (fields != null && fields.isNotEmpty) {
        return fields.any((f) => _key(f.value?.toString() ?? '') == value);
      }
      return _key(item.category) == value;
    }
    return switch (field) {
      'category' => _key(item.category) == value,
      'subcategory' => _key(item.subcategory ?? '') == value,
      'brand' => _key(item.brand ?? '') == value,
      'location' || 'space' => _key(item.location) == value,
      'part number' || 'sku' => _key(item.partNumber ?? '') == value,
      'barcode' => _key(item.barcode ?? '') == value,
      _ => _key(item.name) == value || _key(item.partNumber ?? '') == value,
    };
  }
}

typedef _Match = ({AskResourceLink link, InventoryItem item, String inventory});

Future<List<_Match>> _find(ApiClient api, ChatItemLookup lookup) async {
  final scope = api.inventoryContext;
  final inventories = <String, String>{};
  if (scope != null) {
    inventories[scope.inventoryId] = scope.name;
  } else {
    final directory = await api.collaboration(
      '/worlds/${Uri.encodeComponent(api.worldKey!)}/directory',
    );
    for (final inv in directory['inventories'] as List) {
      inventories[inv['inventory_id'] as String] =
          (inv['name'] ?? inv['inventory_name'] ?? '').toString();
    }
  }
  final matches = <_Match>[];
  for (final inv in inventories.entries) {
    api.assertCurrentContext();
    final result = await api.collaboration(
      '/inventories/${Uri.encodeComponent(inv.key)}/search_items',
      method: 'POST',
      data: {'query': ''},
    );
    for (final raw in result['items'] as List) {
      final item = InventoryItem.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (api.chatSpaceId != null &&
          !item.belongsToSpace(api.chatSpaceId, api.chatSpaceName ?? '')) {
        continue;
      }
      if (item.itemId.isEmpty || !lookup.matches(item)) continue;
      matches.add((
        link: AskResourceLink(
          kind: 'item',
          id: item.itemId,
          inventoryId: inv.key,
          label: item.name,
        ),
        item: item,
        inventory: inv.value,
      ));
    }
  }
  api.assertCurrentContext();
  matches.sort((a, b) => a.item.name.compareTo(b.item.name));
  return matches;
}

Future<AskResourceLink?> chooseChatItem(
  BuildContext context,
  ApiClient api,
  ChatItemLookup lookup,
) {
  return showModalBottomSheet<AskResourceLink>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ItemMatches(api: api, lookup: lookup),
  );
}

class _ItemMatches extends StatefulWidget {
  const _ItemMatches({required this.api, required this.lookup});
  final ApiClient api;
  final ChatItemLookup lookup;

  @override
  State<_ItemMatches> createState() => _ItemMatchesState();
}

class _ItemMatchesState extends State<_ItemMatches> {
  late Future<List<_Match>> results = _load();

  Future<List<_Match>> _load() async {
    final items = await _find(widget.api, widget.lookup);
    if (items.length == 1 &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, items.single.link);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .7,
    child: SafeArea(
      top: false,
      child: Column(
        children: [
          ListTile(
            title: Text(
              widget.lookup.label,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            trailing: CloseButton(onPressed: () => Navigator.pop(context)),
          ),
          Expanded(
            child: FutureBuilder<List<_Match>>(
              future: results,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          describeError(snapshot.error!).$1,
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => setState(() => results = _load()),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading saved items',
                    ),
                  );
                }
                final items = snapshot.requireData;
                if (items.isEmpty) {
                  return const Center(child: Text('No matching saved items.'));
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        '${items.length} matching saved items',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final match = items[i], item = match.item;
                          return ListTile(
                            title: Text(item.name),
                            subtitle: Text(
                              [
                                if (item.partNumber?.isNotEmpty == true &&
                                    item.partNumber != item.name)
                                  item.partNumber!,
                                if (match.inventory.isNotEmpty) match.inventory,
                                if (item.location.isNotEmpty) item.location,
                                'Qty ${item.quantity}',
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(context, match.link),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
