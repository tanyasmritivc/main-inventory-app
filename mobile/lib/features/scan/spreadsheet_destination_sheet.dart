import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/inventory_context.dart';
import '../../core/place_session.dart';

typedef ImportDestination = ({ApiClient api, String name, String? id});

/// Popping the sheet with a destination is the user's final save action.
class SpreadsheetDestinationSheet extends StatefulWidget {
  const SpreadsheetDestinationSheet({
    super.key,
    required this.api,
    required this.filename,
    required this.location,
    this.spaceId,
    this.shareId,
  });
  final ApiClient api;
  final String filename, location;
  final String? spaceId, shareId;
  @override
  State<SpreadsheetDestinationSheet> createState() => _DestinationState();
}

class _DestinationState extends State<SpreadsheetDestinationSheet> {
  late final name = TextEditingController(
    text: widget.filename
        .replaceFirst(RegExp(r'\.[^.]+$'), '')
        .replaceAll(RegExp(r'[_-]+'), ' '),
  );
  final choices = <Map<String, dynamic>>[];
  Map<String, dynamic>? choice;
  bool creating = false, canCreate = false, loading = true, saving = false;
  String? error;
  String? get world =>
      widget.api.inventoryContext == null ? widget.api.worldKey : null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = widget.api;
      api.assertCurrentContext();
      final rows = <Map<String, dynamic>>[];
      bool allow = false;
      if (widget.shareId != null) {
        rows.add({'id': widget.spaceId, 'name': widget.location});
      } else if (world != null) {
        final path = '/worlds/${Uri.encodeComponent(world!)}';
        final results = await Future.wait([
          api.collaboration('$path/spaces'),
          api.collaboration('$path/directory'),
        ]);
        if (results.any((r) => r['world'] != world)) {
          throw const FormatException(
            'The organization changed. Reopen the import.',
          );
        }
        allow = results[1]['can_create_space'] == true;
        for (final group in placeRows(results[0]['inventories'])) {
          if (group['can_edit'] != true) continue;
          for (final space in placeRows(group['spaces'])) {
            rows.add({
              ...space,
              'inventory_id': group['inventory_id'],
              'organization_id': group['organization_id'],
            });
          }
        }
      } else {
        allow = api.canEdit;
        if (allow) rows.addAll(await api.listSpaces());
      }
      api.assertCurrentContext();
      if (!mounted) return;
      choices
        ..clear()
        ..addAll(rows);
      choice = rows
          .where(
            (r) => widget.spaceId != null
                ? r['id'] == widget.spaceId
                : r['name'] == widget.location,
          )
          .firstOrNull;
      canCreate = allow;
      creating = rows.isEmpty && allow;
    } catch (e) {
      if (mounted) error = describeError(e).$1;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final api = widget.api;
      api.assertCurrentContext();
      var space = choice;
      if (creating) {
        final value = name.text.trim();
        if (value.isEmpty) return;
        space = world == null
            ? await api.createSpace(name: value)
            : Map<String, dynamic>.from(
                (await api.collaboration(
                      '/worlds/${Uri.encodeComponent(world!)}/spaces',
                      method: 'POST',
                      data: {'name': value},
                    ))['space']
                    as Map,
              );
        if (space['id'] is! String) {
          throw const FormatException(
            'Space creation could not be confirmed. Reopen the destination picker.',
          );
        }
        if (!mounted) return;
        // If resolving the inventory fails, retry this Space instead of creating another.
        choices.add(space);
        choice = space;
        creating = false;
      }
      if (space == null) return;
      ApiClient destination = api;
      if (world != null) {
        final id = space['inventory_id'] as String;
        final result = await api.collaboration(
          '/inventories/${Uri.encodeComponent(id)}',
        );
        api.assertCurrentContext();
        final inventory = InventoryContext.fromJson(
          Map<String, dynamic>.from(result['inventory'] as Map),
          accountId: api.accountId!,
          expectedInventory: id,
        );
        if (!inventory.canEdit ||
            inventory.organizationId != space['organization_id'] ||
            (world != 'personal' && inventory.organizationId != world)) {
          throw const FormatException(
            'Choose an editable Space in this organization.',
          );
        }
        destination = ApiClient.forInventory(
          api,
          inventory,
          isCurrent: () {
            api.assertCurrentContext();
            return true;
          },
        );
      }
      if (space['id'] == null && widget.shareId == null) {
        throw const FormatException('Select a Space with a valid destination.');
      }
      destination.assertCurrentContext();
      if (mounted) {
        Navigator.pop<ImportDestination>(context, (
          api: destination,
          name: space['name'] as String,
          id: space['id'] as String?,
        ));
      }
    } catch (e) {
      if (mounted) setState(() => error = describeError(e).$1);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Save spreadsheet to a Space',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(widget.filename, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (loading) const LinearProgressIndicator(),
            if (!loading)
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (canCreate)
                      ListTile(
                        leading: const Icon(Icons.add),
                        title: const Text('Create new Space'),
                        selected: creating,
                        onTap: saving
                            ? null
                            : () => setState(() => creating = true),
                      ),
                    if (creating)
                      TextField(
                        controller: name,
                        maxLength: 100,
                        enabled: !saving,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Space name',
                        ),
                      ),
                    for (final row in choices)
                      ListTile(
                        title: Text(row['name'] as String),
                        trailing: !creating && identical(row, choice)
                            ? const Icon(Icons.check)
                            : null,
                        onTap: saving
                            ? null
                            : () => setState(() {
                                creating = false;
                                choice = row;
                              }),
                      ),
                    if (choices.isEmpty && !canCreate && error == null)
                      const Text(
                        'You need edit access to a Space to import this file.',
                      ),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (error != null && choices.isEmpty && !canCreate)
                      TextButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
            FilledButton(
              onPressed:
                  loading ||
                      saving ||
                      (creating ? name.text.trim().isEmpty : choice == null)
                  ? null
                  : _save,
              child: Text(saving ? 'Preparing…' : 'Save'),
            ),
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    ),
  );
}
