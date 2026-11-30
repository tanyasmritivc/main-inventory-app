import 'package:flutter/material.dart';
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
    required this.spaceId,
    required this.spaceName,
    this.loadTemplates = LabelLibrary.load,
  });
  final Future<LabelLibrary> Function({String? account}) loadTemplates;
  final ApiClient api;
  final String spaceId, spaceName;
  @override
  State<SpaceLabelsPage> createState() => _SpaceLabelsState();
}

class _SpaceLabelsState extends State<SpaceLabelsPage> {
  static const channel = MethodChannel('com.findez.app/item-labels');
  List<InventoryItem>? items;
  final selected = <String>{};
  bool busy = false;
  Map<String, Object>? paper = LabelPaperSettings.initial;
  String? error, printerError;
  String get endpoint =>
      '/organizations/${widget.api.inventoryContext?.organizationId}/label-printer';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<List<InventoryItem>> readItems() async {
    final result = await widget.api.searchItems(query: '');
    widget.api.assertCurrentContext();
    return result.items.where((i) => i.spaceId == widget.spaceId).toList();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final rows = await readItems();
      if (mounted) {
        setState(() {
          items = rows;
          selected.removeWhere((id) => !rows.any((i) => i.itemId == id));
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

  LabelContent content(InventoryItem i) => LabelContent.item(
    i,
    widget.spaceName,
    Uri.https('findez.ai', '/inventory', {
      if (widget.api.inventoryContext != null)
        'inventory': widget.api.inventoryContext!.inventoryId,
      'item': i.itemId,
    }).toString(),
  );
  Future<void> design() async {
    final rows = items ?? [];
    final sample =
        rows.where((i) => selected.contains(i.itemId)).firstOrNull ??
        rows.firstOrNull;
    await editLabel(
      context,
      sample == null
          ? LabelContent(
              'findez://space/${Uri.encodeComponent(widget.spaceName)}',
              {'name': 'Item name', 'space': widget.spaceName},
            )
          : content(sample),
      [
        labelTarget('space', '${widget.spaceName} · entire Space', [
          'space:${widget.spaceId}',
        ]),
        if (selected.isNotEmpty)
          labelTarget(
            'items',
            'Selected items (${selected.length})',
            selected.map((id) => 'item:$id'),
          ),
      ],
    );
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

      final chosen = rows.where((i) => selected.contains(i.itemId)).toList();
      if (chosen.length != selected.length) {
        setState(() {
          items = rows;
          selected.retainAll(chosen.map((i) => i.itemId));
          error = 'This Space changed. Review the selection before printing.';
        });
        return;
      }
      final library = await widget.loadTemplates(
        account: widget.api.inventoryContext?.accountId,
      );
      if (!mounted) return;
      widget.api.assertCurrentContext();
      final custom = chosen.any(
        (i) => library.layout(i.itemId, widget.spaceId) != null,
      );
      final designs = [
        for (final i in chosen)
          (
            library.layout(i.itemId, widget.spaceId) ?? defaultPrintLayout,
            content(i),
          ),
      ];
      if (Platform.isAndroid) {
        await Printing.layoutPdf(
          name: '${widget.spaceName} labels',
          onLayout: (page) => labelDocument(designs, format, sheet: page),
        );
        return;
      }
      final args = {
        if (custom) 'document': await labelDocument(designs, format),
        'space': widget.spaceName,
        'printer_id': printerId,
        ...format,
        'labels': [
          for (final i in chosen)
            {'name': i.displayName, 'url': content(i).url},
        ],
      };
      widget.api.assertCurrentContext();
      final choice = await channel.invokeMapMethod<String, dynamic>(
        'print',
        args,
      );
      if (choice == null ||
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
    final all = rows.isNotEmpty && selected.length == rows.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Print labels')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.spaceName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        if (rows.isNotEmpty)
                          LabelPaperSettings(
                            enabled: !busy,
                            onChanged: (v) => setState(() => paper = v),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: busy ? null : design,
                            child: const Text('Label template maker'),
                          ),
                        ),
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
                          const Text('This Space has no items to label.'),
                        if (rows.isNotEmpty)
                          CheckboxListTile(
                            title: const Text('Entire Space'),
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
                                        rows.map((i) => i.itemId),
                                      );
                                    }
                                  }),
                          ),
                      ],
                    );
                  }
                  final item = rows[index - 1];
                  return CheckboxListTile(
                    title: Text(item.displayName),
                    value: selected.contains(item.itemId),
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            if (v == true) {
                              selected.add(item.itemId);
                            } else {
                              selected.remove(item.itemId);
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
                  onPressed: busy || selected.isEmpty || paper == null
                      ? null
                      : printSelection,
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
