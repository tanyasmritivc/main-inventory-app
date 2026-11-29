import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';

class SpaceLabelsPage extends StatefulWidget {
  const SpaceLabelsPage({
    super.key,
    required this.api,
    required this.spaceId,
    required this.spaceName,
  });
  final ApiClient api;
  final String spaceId, spaceName;
  @override
  State<SpaceLabelsPage> createState() => _SpaceLabelsState();
}

class _SpaceLabelsState extends State<SpaceLabelsPage> {
  static const channel = MethodChannel('com.findez.app/item-labels');
  List<InventoryItem>? items;
  final selected = <String>{};
  Map<String, dynamic>? printer;
  bool busy = false;
  String? error, printerError;
  String get endpoint =>
      '/organizations/${widget.api.inventoryContext!.organizationId}/label-printer';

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

  Future<void> readPrinter() async {
    final result = await widget.api.collaboration(endpoint);
    widget.api.assertCurrentContext();
    if (mounted) {
      setState(() {
        printer = result['printer'] as Map<String, dynamic>?;
        printerError = null;
      });
    }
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
      try {
        await readPrinter();
      } catch (_) {
        if (mounted) {
          setState(() {
            printer = null;
            printerError =
                'Could not load the team printer. Choose one in AirPrint.';
          });
        }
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

  Future<void> action({required bool printJob}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      widget.api.assertCurrentContext();
      try {
        await readPrinter();
      } catch (_) {
        if (!mounted) return;
        setState(() {
          printer = null;
          printerError =
              'Team preference unavailable. Choose a printer in AirPrint.';
        });
      }
      if (!mounted) return;
      final args = <String, dynamic>{
        'printer_id': printer?['printer_id'],
        'space': widget.spaceName,
      };
      if (printJob) {
        final rows = await readItems();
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
        args['labels'] = [
          for (final i in chosen)
            {
              'name': i.displayName,
              'url': Uri.https('findez.ai', '/inventory', {
                'inventory': widget.api.inventoryContext!.inventoryId,
                'item': i.itemId,
              }).toString(),
            },
        ];
      }
      widget.api.assertCurrentContext();
      final choice = await channel.invokeMapMethod<String, dynamic>(
        printJob ? 'print' : 'choose',
        args,
      );
      if (choice == null || !mounted) return;
      widget.api.assertCurrentContext();
      try {
        final saved = await widget.api.collaboration(
          endpoint,
          method: 'PUT',
          data: choice,
        );
        widget.api.assertCurrentContext();
        if (mounted) {
          setState(() {
            printer = saved['printer'];
            printerError = null;
          });
        }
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
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.print_outlined),
                            title: Text(printer?['name'] ?? 'Choose printer'),
                            subtitle: const Text('Organization printer'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: busy ? null : () => action(printJob: false),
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
                  onPressed: busy || selected.isEmpty
                      ? null
                      : () => action(printJob: true),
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
