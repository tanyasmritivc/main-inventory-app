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
    required this.spaceName,
    this.loadTemplates = LabelLibrary.load,
  });
  final Future<LabelLibrary> Function({String? account}) loadTemplates;
  final ApiClient api;
  final String? spaceId;
  final String spaceName;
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
  final selected = <String>{};
  bool busy = false;
  LabelLibrary? library;
  String jobLayout = '';
  PaperSettings? paper;
  String query = '';
  final search = FocusNode();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String? error, printerError;
  String get endpoint =>
      '/organizations/${widget.api.inventoryContext?.organizationId}/label-printer';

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
      widget.spaceId == null
          ? widget.api.listSpaces()
          : Future.value(<Map<String, dynamic>>[]),
    ).wait;
    widget.api.assertCurrentContext();
    final spaceIds = {
      for (final s in spaces)
        if (s['id'] is String && s['name'] is String)
          (s['name'] as String).trim().toLowerCase(): s['id'] as String,
    };
    String? spaceOf(InventoryItem i) =>
        i.spaceId ?? spaceIds[i.location.trim().toLowerCase()];
    if (spaceMode) {
      final grouped = <String, List<InventoryItem>>{};
      for (final i in result.items) {
        final id = spaceOf(i);
        if (id != null) (grouped[id] ??= []).add(i);
      }
      return [
        for (final s in spaces)
          if (s['id'] is String && s['name'] is String)
            _LabelRow(
              s['id'],
              s['id'],
              s['name'],
              LabelContent(labelUrl('space', s['name']), {
                'name': s['name'],
                'space': s['name'],
                'quantity': '${grouped[s['id']]?.length ?? 0}',
              }),
              [
                s['name'],
                for (final i in grouped[s['id']] ?? <InventoryItem>[])
                  i.category,
              ].join(' '),
            ),
      ];
    }
    return [
      for (final i in result.items)
        if (widget.spaceId == null || i.spaceId == widget.spaceId)
          _LabelRow(
            i.itemId,
            spaceOf(i),
            i.displayName,
            LabelContent.item(
              i,
              widget.spaceId != null ? widget.spaceName : i.location,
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
        widget.loadTemplates(account: widget.api.inventoryContext?.accountId),
      ).wait;
      widget.api.assertCurrentContext();
      if (mounted) {
        setState(() {
          library = layouts;
          if (layouts.record(jobLayout) == null) jobLayout = '';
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

  Future<String?> preferredPrinterId() async {
    if (widget.api.inventoryContext?.organizationId == null) return null;
    try {
      final result = await widget.api.collaboration(endpoint);
      return result['printer']?['printer_id'] as String?;
    } catch (_) {
      // AirPrint still offers the device's printers when the preference is offline.
      return null;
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
    final targetName = widget.spaceId != null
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
      previewArea: labelPreviewArea(paper),
      active: jobLayout.isNotEmpty
          ? jobLayout
          : library?.assigned(
              selected.isEmpty ? null : sample?.itemId,
              sample?.spaceId ?? widget.spaceId,
            )?['id'],
    );
    if (next != null && mounted) {
      setState(() {
        library = next;
        if (next.assignmentChanged || next.printTemplateId != null) {
          jobLayout = next.printTemplateId ?? '';
        }
      });
      if (next.printTemplateId != null) await choosePrinter();
    }
  }

  LabelMap? designFor(_LabelRow? item) =>
      library?.record(jobLayout)?['layout'] as LabelMap? ??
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

  Future<void> choosePrinter() async {
    final result = await chooseLabelPaper(
      context,
      layoutHeight: (designFor(sample)?['height'] as num? ?? 200).toDouble(),
      previous: paper,
      hasItems: selected.isNotEmpty,
    );
    if (!mounted || result == null) return;
    setState(() => paper = result);
    if (selected.isEmpty) {
      search.requestFocus();
      return;
    }
    await printSelection();
  }

  Future<void> printSelection() async {
    final format = paper;
    if (busy || selected.isEmpty || format == null) return;
    setState(() {
      busy = true;
      error = null;
      printerError = null;
    });
    try {
      widget.api.assertCurrentContext();
      final (rows, printerId) = await (readItems(), preferredPrinterId()).wait;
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
        account: widget.api.inventoryContext?.accountId,
      );
      if (!mounted) return;
      widget.api.assertCurrentContext();
      final override = library.record(jobLayout);
      if (jobLayout.isNotEmpty && override == null) {
        setState(() {
          this.library = library;
          jobLayout = '';
          error =
              'This template is unavailable. Choose a layout and print again.';
        });
        return;
      }
      final custom =
          override != null ||
          chosen.any((i) => library.layout(i.itemId, i.spaceId) != null);
      final designs = [
        for (final i in chosen)
          (
            (override?['layout'] as LabelMap?) ??
                library.layout(i.itemId, i.spaceId) ??
                defaultPrintLayout,
            i.content,
          ),
      ];
      if (Platform.isAndroid || format['paper'] == 'auto') {
        final completed = await Printing.layoutPdf(
          name: '${widget.spaceName} labels',
          format: labelPageFormat(format),
          onLayout: (page) => labelDocument(designs, format, sheet: page),
        );
        if (completed) await rememberLabelStock(format);
        return;
      }
      final args = {
        if (widget.spaceId == null ||
            custom ||
            format.containsKey('sheet_size') ||
            format.containsKey('profile_id'))
          'document': await labelDocument(designs, format),
        'space': widget.spaceName,
        'printer_id': printerId,
        ...format,
        'labels': [
          for (final i in chosen) {'name': i.title, 'url': i.content.url},
        ],
      };
      widget.api.assertCurrentContext();
      final choice = await channel.invokeMapMethod<String, dynamic>(
        'print',
        args,
      );
      if (choice != null) await rememberLabelStock(format);
      if (choice == null ||
          choice['printer_id'] == null ||
          choice['printer_id'] == printerId ||
          !mounted ||
          widget.api.inventoryContext?.organizationId == null) {
        return;
      }
      widget.api.assertCurrentContext();
      try {
        await widget.api.collaboration(endpoint, method: 'PUT', data: choice);
      } catch (_) {
        if (mounted) {
          setState(
            () => printerError =
                'The printer choice could not be saved for the team.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is PlatformException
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
    final selectable = widget.spaceId == null ? visible : rows;
    final all =
        selectable.isNotEmpty &&
        selectable.every((i) => selected.contains(i.id));
    final assignments = {
      for (final row in rows.where((i) => selected.contains(i.id)))
        library?.assigned(row.itemId, row.spaceId)?['name'] ??
            'Standard layout',
    };
    if (assignments.isEmpty) {
      assignments.add(
        library?.assigned(null, widget.spaceId)?['name'] ?? 'Standard layout',
      );
    }
    final summary = assignments.length == 1
        ? assignments.first
        : 'Mixed layouts';
    return Scaffold(
      appBar: AppBar(title: const Text('Print labels')),
      body: SafeArea(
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
                        Text(
                          widget.spaceName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (widget.spaceId == null)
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
                                      query = '';
                                      items = null;
                                    });
                                    load();
                                  },
                          ),
                        const SizedBox(height: 12),
                        if (library?.templates.isNotEmpty == true &&
                            rows.isNotEmpty)
                          InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Layout for this print',
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: jobLayout,
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      'Assigned · $summary',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  for (final t in library!.templates)
                                    DropdownMenuItem(
                                      value: t['id'] as String,
                                      child: Text(
                                        t['name'] as String,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: busy
                                    ? null
                                    : (id) =>
                                          setState(() => jobLayout = id ?? ''),
                              ),
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: busy ? null : design,
                            child: const Text('Label template maker'),
                          ),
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
                                      400 /
                                      (designFor(sample)?['height'] as num? ??
                                          200),
                                  child: CustomPaint(
                                    painter: LabelPainter(
                                      designFor(sample) ?? defaultPrintLayout,
                                      sample!.content,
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
                        if (printerError != null) Text(printerError!),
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
                            widget.spaceId != null
                                ? 'This Space has no items to label.'
                                : 'No labels available.',
                          ),
                        if (rows.isNotEmpty)
                          CheckboxListTile(
                            title: Text(
                              widget.spaceId == null
                                  ? 'Select all'
                                  : 'Entire Space',
                            ),
                            subtitle: Text(
                              '${selected.length} of ${rows.length} selected',
                            ),
                            value: all,
                            onChanged: busy
                                ? null
                                : (v) => setState(() {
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
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy || selected.isEmpty ? null : choosePrinter,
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
