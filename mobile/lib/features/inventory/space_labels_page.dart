import '../../core/ui/utility_page.dart';
import '../../core/inventory_context.dart' show spaceIdentifier;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';
import 'label_paper.dart';
import 'label_templates.dart';
import 'dart:io';
import 'package:printing/printing.dart';

class SpaceLabelsPage extends StatefulWidget {
  const SpaceLabelsPage({
    super.key,
    required this.api,
    this.spaceId,
    this.locationOnly = false,
    required this.spaceName,
    this.loadTemplates = LabelLibrary.load,
  });
  final Future<LabelLibrary> Function({String? account}) loadTemplates;
  final ApiClient api;
  final String? spaceId;
  final String spaceName;
  final bool locationOnly;
  @override
  State<SpaceLabelsPage> createState() => _SpaceLabelsState();
}

class _LabelRow {
  const _LabelRow(
    this.id,
    this.spaceId,
    this.title,
    this.content,
    this.searchText, {
    this.partNumber = '',
    this.itemId,
  });
  final String id, title, searchText, partNumber;
  final String? spaceId, itemId;
  final LabelContent content;
}

class _SpaceLabelsState extends State<SpaceLabelsPage> {
  static const channel = MethodChannel('com.findez.app/item-labels');
  List<_LabelRow>? items;
  bool spaceMode = false;
  bool get scopedToSpace => widget.spaceId != null || widget.locationOnly;
  final selected = <String>{};
  bool busy = false;
  LabelLibrary? library;
  String? pendingTemplate, savedId;
  bool selectionHint = false;
  String query = '';
  final search = FocusNode();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  String labelUrl(String key, String value) =>
      Uri.https('findez.ai', '/inventory', {
        if (widget.api.inventoryContext != null)
          'inventory': widget.api.inventoryContext!.inventoryId,
        key: value,
      }).toString();

  Future<List<_LabelRow>> readItems() async {
    final (result, spaces) = await (
      widget.api.searchItems(query: ''),
      !scopedToSpace
          ? widget.api.listSpaces()
          : Future.value(<Map<String, dynamic>>[]),
    ).wait;
    widget.api.assertCurrentContext();
    final namesById = {
      for (final space in spaces)
        if (spaceIdentifier(space).isNotEmpty && space['name'] is String)
          spaceIdentifier(space): space['name'] as String,
    };
    final idsByName = {
      for (final entry in namesById.entries)
        entry.value.trim().toLowerCase(): entry.key,
    };
    String? spaceOf(InventoryItem i) =>
        i.spaceId ??
        (scopedToSpace
            ? widget.spaceId
            : idsByName[i.location.trim().toLowerCase()]);
    if (spaceMode) {
      final grouped = <String, List<InventoryItem>>{};
      for (final i in result.items) {
        final id = spaceOf(i);
        if (id != null) (grouped[id] ??= []).add(i);
      }
      return [
        for (final space in namesById.entries)
          _LabelRow(
            space.key,
            space.key,
            space.value,
            LabelContent(labelUrl('space', space.value), {
              'name': space.value,
              'space': space.value,
              'quantity': '${grouped[space.key]?.length ?? 0}',
            }),
            [
              space.value,
              for (final i in grouped[space.key] ?? <InventoryItem>[])
                i.category,
            ].join(' '),
          ),
      ];
    }
    return [
      for (final i in result.items)
        if (!scopedToSpace ||
            i.belongsToSpace(widget.spaceId, widget.spaceName))
          _LabelRow(
            i.itemId,
            spaceOf(i),
            i.displayName,
            LabelContent.item(
              i,
              scopedToSpace ? widget.spaceName : i.location,
              labelUrl('item', i.itemId),
            ),
            [
              i.name,
              i.displayName,
              i.partNumber,
              i.location,
              i.barcode,
              i.brand,
              i.category,
              i.subcategory,
              ...?i.tags,
            ].whereType<String>().join(' '),
            partNumber: i.partNumber ?? '',
            itemId: i.itemId,
          ),
    ];
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final (rows, layouts) = await (
        readItems(),
        widget.loadTemplates(
          account:
              widget.api.inventoryContext?.accountId ?? widget.api.accountId,
        ),
      ).wait;
      widget.api.assertCurrentContext();
      if (mounted) {
        setState(() {
          library = layouts;
          if (layouts.record(pendingTemplate) == null) pendingTemplate = null;
          items = rows;
          selected.removeWhere((id) => !rows.any((i) => i.id == id));
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          items = null;
          error = describeError(e).$1;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> design() async {
    final rows = items ?? [];
    final sample =
        rows.where((i) => selected.contains(i.id)).firstOrNull ??
        rows.firstOrNull;
    final chosen = rows.where((i) => selected.contains(i.id)).toList();
    final targetSpace =
        widget.spaceId ??
        (!spaceMode &&
                chosen.isNotEmpty &&
                chosen.every((i) => i.spaceId == chosen.first.spaceId)
            ? chosen.first.spaceId
            : null);
    final targetName = scopedToSpace
        ? widget.spaceName
        : sample?.content.values['space'];
    final next = await editLabel(
      context,
      sample == null
          ? LabelContent(
              'findez://space/${Uri.encodeComponent(widget.spaceName)}',
              {'name': 'Item name', 'space': widget.spaceName},
            )
          : sample.content,
      [
        if (selected.isNotEmpty)
          labelTarget(
            'items',
            'Selected ${spaceMode ? 'Spaces' : 'items'} (${selected.length})',
            selected.map((id) => '${spaceMode ? 'space' : 'item'}:$id'),
          ),
        if (targetSpace != null)
          labelTarget('space', '$targetName · entire Space', [
            'space:$targetSpace',
          ]),
      ],
      samples: rows
          .where((i) => selected.isEmpty || selected.contains(i.id))
          .map((i) => i.content)
          .toList(),
      active:
          pendingTemplate ??
          library?.assigned(
            selected.isEmpty ? null : sample?.itemId,
            selected.isEmpty ? widget.spaceId : sample?.spaceId,
          )?['id'],
    );
    if (next != null && mounted) {
      setState(() {
        library = next;
        if (next.assignmentChanged || next.printTemplateId != null) {
          savedId = next.printTemplateId;
          pendingTemplate = selected.isEmpty && targetSpace == null
              ? savedId
              : null;
        }
      });
      if (next.printTemplateId != null && selected.isEmpty) {
        search.requestFocus();
      }
    }
  }

  LabelMap? designFor(_LabelRow? item) =>
      library?.record(pendingTemplate)?['layout'] as LabelMap? ??
      library?.layout(item?.itemId, item?.spaceId ?? widget.spaceId);
  _LabelRow? get sample =>
      items?.where((i) => selected.contains(i.id)).firstOrNull ??
      items?.firstOrNull;
  Future<void> saveLabel() async {
    final row = sample;
    if (row == null || busy) return;
    setState(() => busy = true);
    try {
      final png = await renderLabelPng(
        designFor(row) ?? defaultPrintLayout,
        row.content,
      );
      if (!mounted) return;
      await FilePicker.platform.saveFile(
        dialogTitle: 'Save label',
        fileName:
            '${row.title.replaceAll(RegExp(r'[^a-zA-Z0-9 ._-]'), '_')}.png',
        bytes: png,
      );
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save this label. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> printSelection() async {
    if (busy) return;
    if (selected.isEmpty) {
      setState(() => selectionHint = true);
      return;
    }
    setState(() {
      busy = true;
      error = null;
      selectionHint = false;
    });
    try {
      widget.api.assertCurrentContext();
      final rows = await readItems();
      if (!mounted) return;

      final chosen = rows.where((i) => selected.contains(i.id)).toList();
      if (chosen.length != selected.length) {
        setState(() {
          items = rows;
          selected.retainAll(chosen.map((i) => i.id));
          error = 'This Space changed. Review the selection before printing.';
        });
        return;
      }
      final library = await widget.loadTemplates(
        account: widget.api.inventoryContext?.accountId ?? widget.api.accountId,
      );
      if (!mounted) return;
      widget.api.assertCurrentContext();
      LabelMap? template(LabelLibrary? lib, _LabelRow row) =>
          lib?.record(pendingTemplate) ??
          lib?.assigned(row.itemId, row.spaceId);
      if (chosen.any((row) {
        final old = template(this.library, row), next = template(library, row);
        return old?['id'] != next?['id'] ||
            old?['revision'] != next?['revision'];
      })) {
        setState(() {
          this.library = library;
          if (library.record(pendingTemplate) == null) pendingTemplate = null;
          error =
              'The saved layout changed. Review the updated preview and print again.';
        });
        return;
      }
      final stock = LabelStock.forBatch(
        chosen.map((row) => template(library, row)?['layout'] as LabelMap?),
      );
      final designs = [
        for (final row in chosen)
          (
            (template(library, row)?['layout'] as LabelMap?) ??
                defaultPrintLayout,
            row.content,
          ),
      ];
      final document = await labelDocument(designs, stock);
      if (!mounted) return;
      widget.api.assertCurrentContext();
      final bool completed;
      if (Platform.isAndroid) {
        completed = await Printing.layoutPdf(
          name: '${widget.spaceName} labels',
          format: stock.page,
          dynamicLayout: false,
          onLayout: (_) async => document,
        );
      } else {
        final result = await channel.invokeMapMethod<String, dynamic>('print', {
          ...stock.settings,
          'document': document,
          'space': widget.spaceName,
          'labels': [
            for (final row in chosen)
              {'name': row.title, 'url': row.content.url},
          ],
        });
        completed = result != null;
      }
      if (completed) {
        await rememberLabelStock(
          stock.settings,
          widget.api.inventoryContext?.accountId ?? widget.api.accountId,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : e is PlatformException
              ? e.message ?? 'Printing is unavailable.'
              : describeError(e).$1,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = items ?? [];
    final words = query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty);
    final visible = rows.where((i) {
      final text = i.searchText.toLowerCase();
      final part = i.partNumber.toLowerCase().replaceAll(
        RegExp('[^a-z0-9]'),
        '',
      );
      return words.every((w) {
        final compact = w.replaceAll(RegExp('[^a-z0-9]'), '');
        return text.contains(w) ||
            (compact.isNotEmpty && part.contains(compact));
      });
    }).toList();
    final selectable = !scopedToSpace ? visible : rows;
    final all =
        selectable.isNotEmpty &&
        selectable.every((i) => selected.contains(i.id));
    final displayTemplate =
        library?.record(pendingTemplate) ??
        library?.assigned(
          selected.isEmpty ? null : sample?.itemId,
          selected.isEmpty ? widget.spaceId : sample?.spaceId,
        );
    final previewLayout = designFor(sample);
    final previewStock = LabelStock.fromLayout(
      previewLayout ??
          rows
              .where((r) => selected.contains(r.id))
              .map(designFor)
              .whereType<LabelMap>()
              .firstOrNull,
    );
    return UtilityPage(
      title: 'Print labels',
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: visible.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const UtilityHeading('Print labels'),
                        Text(
                          widget.spaceName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (!scopedToSpace)
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Items')),
                              ButtonSegment(value: true, label: Text('Spaces')),
                            ],
                            selected: {spaceMode},
                            onSelectionChanged: busy
                                ? null
                                : (v) {
                                    setState(() {
                                      spaceMode = v.single;
                                      selected.clear();
                                      savedId = pendingTemplate = null;
                                      selectionHint = false;
                                      query = '';
                                      items = null;
                                    });
                                    load();
                                  },
                          ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: busy ? null : design,
                            child: const Text('Label template maker'),
                          ),
                        ),
                        if (savedId != null &&
                            savedId == displayTemplate?['id'])
                          SavedLabelStatus(
                            LabelStock.fromLayout(displayTemplate?['layout']),
                          ),
                        if (selected.isNotEmpty)
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(selected.clear),
                                child: const Text('Clear'),
                              ),
                              if (selected.length == 1)
                                TextButton(
                                  onPressed: busy || library == null
                                      ? null
                                      : saveLabel,
                                  child: const Text('Save label'),
                                ),
                            ],
                          ),
                        if (selected.isNotEmpty && sample != null)
                          ExpansionTile(
                            title: const Text('Preview label'),
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 200,
                                ),
                                child: AspectRatio(
                                  aspectRatio:
                                      previewStock.width / previewStock.height,
                                  child: CustomPaint(
                                    painter: LabelPainter(
                                      previewLayout ?? defaultPrintLayout,
                                      sample!.content,
                                      stock: previewStock,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (rows.isNotEmpty)
                          TextField(
                            key: ValueKey(spaceMode),
                            focusNode: search,
                            decoration: InputDecoration(
                              labelText: spaceMode
                                  ? 'Search Spaces'
                                  : 'Search by name or part number',
                              prefixIcon: Icon(Icons.search),
                            ),
                            onChanged: (v) => setState(() => query = v),
                          ),
                        if (rows.isNotEmpty && visible.isEmpty)
                          const Text('No items match your search.'),
                        if (busy) const LinearProgressIndicator(),
                        if (error != null) ...[
                          Text(error!),
                          TextButton(
                            onPressed: busy ? null : load,
                            child: const Text('Refresh'),
                          ),
                        ],
                        if (!busy && items != null && rows.isEmpty)
                          Text(
                            scopedToSpace
                                ? 'This Space has no items to label.'
                                : 'No labels available.',
                          ),
                        if (rows.isNotEmpty)
                          CheckboxListTile(
                            title: Text(
                              !scopedToSpace ? 'Select all' : 'Entire Space',
                            ),
                            subtitle: Text(
                              '${selected.length} of ${rows.length} selected',
                            ),
                            value: all,
                            onChanged: busy
                                ? null
                                : (v) => setState(() {
                                    selectionHint = false;
                                    selected.clear();
                                    if (v == true) {
                                      selected.addAll(
                                        selectable.map((i) => i.id),
                                      );
                                    }
                                  }),
                          ),
                      ],
                    );
                  }
                  final item = visible[index - 1];
                  return CheckboxListTile(
                    title: Text(item.title),
                    value: selected.contains(item.id),
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            selectionHint = false;
                            if (v == true) {
                              selected.add(item.id);
                            } else {
                              selected.remove(item.id);
                            }
                          }),
                  );
                },
              ),
            ),
            if (selectionHint && selected.isEmpty)
              Text(
                spaceMode ? 'Select a Space first.' : 'Select an item first.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy || library == null ? null : printSelection,
                  icon: const Icon(Icons.print),
                  label: Text(
                    selected.isEmpty
                        ? 'Print labels'
                        : 'Print ${selected.length} ${selected.length == 1 ? "label" : "labels"}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
