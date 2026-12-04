import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/inventory_context.dart';
import '../../core/place_session.dart';
import '../../core/spreadsheet_file.dart';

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
  static const maxNameLength = 100;
  late final filename = spreadsheetDisplayName(widget.filename);
  late final name = TextEditingController(text: _suggestName(filename));

  // The API counts Unicode code points. Keep composed characters intact when shortening the suggestion.
  String _suggestName(String file) {
    final stem = file
        .replaceFirst(RegExp(r'\.[^.]+$'), '')
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .trim();
    final result = StringBuffer();
    var length = 0;
    for (final character in stem.characters) {
      length += character.runes.length;
      if (length > maxNameLength) break;
      result.write(character);
    }
    return result.toString().trim().isEmpty
        ? 'Spreadsheet'
        : result.toString().trim();
  }

  bool get nameTooLong => name.text.trim().runes.length > maxNameLength;
  bool get validName => name.text.trim().isNotEmpty && !nameTooLong;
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
    if (saving || (creating && !validName)) return;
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return PopScope(
      canPop: !saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(top: 20),
                  children: [
                    Text('Save to Space', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (loading) const LinearProgressIndicator(),
                    if (!loading) ...[
                      if (canCreate && choices.isNotEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.add),
                          title: const Text('Create new Space'),
                          trailing: creating ? const Icon(Icons.check) : null,
                          onTap: saving
                              ? null
                              : () => setState(() => creating = true),
                        ),
                      if (creating)
                        TextField(
                          controller: name,
                          enabled: !saving,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() => error = null),
                          decoration: InputDecoration(
                            labelText: 'New Space name',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            errorText: nameTooLong
                                ? 'Use 100 characters or fewer.'
                                : null,
                          ),
                        ),
                      for (final row in choices)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(row['name'] as String),
                          trailing: !creating && identical(row, choice)
                              ? const Icon(Icons.check)
                              : null,
                          onTap: saving
                              ? null
                              : () => setState(() {
                                  creating = false;
                                  choice = row;
                                  error = null;
                                }),
                        ),
                      if (choices.isEmpty && !canCreate && error == null)
                        const Text(
                          'You need edit access to a Space to import this file.',
                        ),
                      if (error != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      if (error != null && choices.isEmpty && !canCreate)
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.onSurface,
                        foregroundColor: colors.surface,
                      ),
                      onPressed:
                          loading ||
                              saving ||
                              (creating ? !validName : choice == null)
                          ? null
                          : _save,
                      child: Text(saving ? 'Preparing…' : 'Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
