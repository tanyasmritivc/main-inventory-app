import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/ui/app_text.dart';
import '../../core/ui/native_presentation.dart';
import '../../core/inventory_context.dart';
import '../../core/place_session.dart';
import '../../core/spreadsheet_file.dart';

class ImportDestination {
  const ImportDestination(this.api, this.name, this.space, this.world);
  final ApiClient api;
  final String name;
  final Map<String, dynamic>? space;
  final String? world;

  Future<({ApiClient api, String name, String spaceId})> resolve() async {
    api.assertCurrentContext();
    final target =
        space ??
        (world == null
            ? await api.createSpace(name: name)
            : Map<String, dynamic>.from(
                (await api.collaboration(
                      '/worlds/${Uri.encodeComponent(world!)}/spaces',
                      method: 'POST',
                      data: {'name': name},
                    ))['space']
                    as Map,
              ));
    api.assertCurrentContext();
    final targetName = target['name'] as String;
    if (world == null) {
      return (api: api, name: targetName, spaceId: spaceIdentifier(target));
    }
    final id = target['inventory_id'] as String;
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
        inventory.organizationId != target['organization_id'] ||
        (world != 'personal' && inventory.organizationId != world)) {
      throw const FormatException('Choose an editable space.');
    }
    return (
      api: ApiClient.forInventory(
        api,
        inventory,
        isCurrent: () {
          api.assertCurrentContext();
          return true;
        },
      ),
      name: targetName,
      spaceId: spaceIdentifier(target),
    );
  }
}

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
  String? get world => api.inventoryContext == null ? api.worldKey : null;
  static const maxNameLength = 100;

  // The API counts Unicode code points. Keep composed characters intact when shortening the suggestion.
  static String _suggestName(String file) {
    final stem = file.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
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

  Future<(List<Map<String, dynamic>>, bool)> _options() async {
    api.assertCurrentContext();
    final rows = <Map<String, dynamic>>[];
    bool allow = false;
    if (shareId != null) {
      rows.add({'id': spaceId, 'name': location});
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
            'inventory_name': group['name'],
          });
        }
      }
    } else {
      allow = api.canEdit;
      if (allow) rows.addAll(await api.listSpaces());
    }
    api.assertCurrentContext();
    return (rows, allow);
  }

  Future<ImportDestination?> showNative(BuildContext context) async {
    final displayName = spreadsheetDisplayName(filename);
    var spaces = <Map<String, dynamic>>[];
    var allowCreate = false;
    final result = await NativePresentation.show(
      context,
      model: {
        'kind': 'spreadsheetDestination',
        'load': true,
        'filename': displayName,
        'suggestion': _suggestName(displayName),
        'maxLength': maxNameLength,
      },
      onAction: (id, _) async {
        try {
          (spaces, allowCreate) = await _options();
          return {
            'spaces': [
              for (final row in spaces)
                {'name': row['name'], 'detail': _spaceDetail(row, spaces)},
            ],
            'canCreate': allowCreate,
          };
        } catch (_) {
          return {'loadFailed': true};
        }
      },
    );
    if (result == null) return null;
    if (result['error'] != null) {
      throw StateError('Could not open the space picker.');
    }
    api.assertCurrentContext();
    final index = result['index'];
    if (index is int && index >= 0 && index < spaces.length) {
      final row = spaces[index];
      return ImportDestination(api, row['name'] as String, row, world);
    }
    final name = (result['name'] as String?)?.trim() ?? '';
    if (!allowCreate || name.isEmpty || name.runes.length > maxNameLength) {
      throw const FormatException('Choose a valid space.');
    }
    final matches = spaces.where(
      (s) => (s['name'] as String).trim().toLowerCase() == name.toLowerCase(),
    );
    final existing = matches.singleOrNull;
    if (existing == null && matches.isNotEmpty) {
      throw const FormatException('Choose the existing space.');
    }
    return ImportDestination(
      api,
      existing?['name'] as String? ?? name,
      existing,
      world,
    );
  }

  @override
  State<SpreadsheetDestinationSheet> createState() => _DestinationState();
}

class _DestinationState extends State<SpreadsheetDestinationSheet> {
  late final filename = spreadsheetDisplayName(widget.filename);
  late final name = TextEditingController(
    text: SpreadsheetDestinationSheet._suggestName(filename),
  );
  bool get nameTooLong =>
      name.text.trim().runes.length > SpreadsheetDestinationSheet.maxNameLength;
  bool get validName => name.text.trim().isNotEmpty && !nameTooLong;
  final choices = <Map<String, dynamic>>[];
  Map<String, dynamic>? choice;
  bool creating = false, canCreate = false, loading = true;
  String? error;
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
      final (rows, allow) = await widget._options();
      if (!mounted) return;
      choices
        ..clear()
        ..addAll(rows);
      choice = null;
      canCreate = allow;
      creating = rows.isEmpty && allow;
    } catch (e) {
      if (mounted) error = "Couldn't load spaces. Try again.";
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _save() {
    Map<String, dynamic>? selected = choice;
    if (creating) {
      final key = name.text.trim().toLowerCase();
      final matches = choices.where(
        (s) => (s['name'] as String).trim().toLowerCase() == key,
      );
      if (matches.length > 1) {
        setState(() {
          creating = false;
          choice = null;
          error = 'Select the existing space you want to use.';
        });
        return;
      }
      selected = matches.firstOrNull;
    }
    final label = selected?['name'] as String? ?? name.text.trim();
    Navigator.pop(
      context,
      ImportDestination(widget.api, label, selected, widget.world),
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? const Color(0xff0a0a0b) : Colors.white;
    final muted = light ? const Color(0xff6e6e73) : const Color(0xffa1a1a1);
    final canSave = !loading && (creating ? validName : choice != null);
    final panel = Material(
      color: light
          ? Colors.white.withValues(alpha: .92)
          : const Color(0xff1e1e1e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(36),
        side: BorderSide(
          color: light
              ? Colors.black.withValues(alpha: .06)
              : const Color(0x12ffffff),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: light
                      ? Colors.black.withValues(alpha: .18)
                      : Colors.white.withAlpha(56),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppText(
                          'Save to a space',
                          style: TextStyle(
                            color: ink,
                            fontSize: 20,
                            fontWeight: AppTypography.medium,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: CircleAvatar(
                          radius: 16,
                          backgroundColor: light
                              ? Colors.black.withValues(alpha: .06)
                              : const Color(0x1affffff),
                          child: Icon(
                            Icons.close,
                            size: 16,
                            color: light
                                ? const Color(0xff3c3c43)
                                : const Color(0xffc7c7cc),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppText(
                    'Where should this file go?',
                    style: TextStyle(color: muted, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: light
                            ? Colors.black.withValues(alpha: .045)
                            : const Color(0xff1c1c1e),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.insert_drive_file_outlined,
                            size: 15,
                            color: muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: AppText(
                              filename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppText(
                    'Sheet quantities replace the counts of matching items in this space. Blank counts keep the current quantity.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 12),
                  if (loading)
                    const LinearProgressIndicator()
                  else ...[
                    for (final row in choices)
                      _SpaceOption(
                        title: row['name'] as String,
                        subtitle: _spaceDetail(row, choices),
                        selected: !creating && identical(choice, row),
                        onTap: () => setState(() {
                          choice = row;
                          creating = false;
                          error = null;
                        }),
                      ),
                    if (canCreate)
                      _SpaceOption(
                        title: '+ New space',
                        subtitle: choices.isEmpty
                            ? 'Your first space'
                            : 'Create a space for this file',
                        selected: creating,
                        onTap: () => setState(() {
                          creating = true;
                          error = null;
                        }),
                      ),
                    if (creating)
                      TextField(
                        controller: name,
                        onChanged: (_) => setState(() => error = null),
                        textInputAction: TextInputAction.done,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(color: ink),
                        decoration: InputDecoration(
                          labelText: 'Space name',
                          labelStyle: TextStyle(color: muted),
                          filled: true,
                          fillColor: light
                              ? Colors.black.withValues(alpha: .045)
                              : const Color(0xff292929),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          errorText: nameTooLong
                              ? 'Use 100 characters or fewer.'
                              : null,
                        ),
                      ),
                    if (choices.isEmpty && !canCreate && error == null)
                      AppText(
                        'You need edit access to a space to import this file.',
                        style: TextStyle(color: muted),
                      ),
                    if (error != null)
                      Semantics(
                        liveRegion: true,
                        child: AppText(error!, style: TextStyle(color: ink)),
                      ),
                    if (error != null && choices.isEmpty && !canCreate)
                      TextButton(
                        onPressed: _load,
                        child: const AppText('Retry'),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: canSave ? _save : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                backgroundColor: ink,
                foregroundColor: light ? Colors.white : Colors.black,
                disabledBackgroundColor: light
                    ? const Color(0xffe5e5ea)
                    : const Color(0xff363636),
                disabledForegroundColor: muted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const AppText(
                'Save to space',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: AppTypography.regular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: light
            ? ClipRRect(
                borderRadius: BorderRadius.circular(36),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                  child: panel,
                ),
              )
            : panel,
      ),
    );
  }
}

class _SpaceOption extends StatelessWidget {
  const _SpaceOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = light ? const Color(0xff0a0a0b) : Colors.white;
    final radius = BorderRadius.circular(18);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: light
              ? Colors.black.withValues(alpha: .045)
              : const Color(0x12ffffff),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? ink.withAlpha(138) : Colors.transparent,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? ink : ink.withAlpha(97),
                      ),
                    ),
                    child: selected
                        ? CircleAvatar(radius: 5, backgroundColor: ink)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          title,
                          style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: AppTypography.medium,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          AppText(
                            subtitle,
                            style: TextStyle(
                              color: light
                                  ? const Color(0xff6e6e73)
                                  : const Color(0xffa1a1a1),
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _spaceDetail(
  Map<String, dynamic> row,
  List<Map<String, dynamic>> spaces,
) => [
  if (row['inventory_name'] is String &&
      spaces.where((s) => s['name'] == row['name']).length > 1)
    row['inventory_name'],
  if (row['item_count'] is num)
    "${row['item_count']} ${row['item_count'] == 1 ? 'item' : 'items'}",
].join(' · ');
