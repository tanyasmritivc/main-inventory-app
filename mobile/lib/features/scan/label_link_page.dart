import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/inventory_cache.dart';
import '../../core/inventory_context.dart';
import '../../core/label_link.dart';
import '../../core/ui/utility_page.dart';
import '../inventory/space_directory.dart';
import '../world/inventory_object.dart';
import 'open_scanned_item.dart';

class LabelLinkPage extends StatefulWidget {
  const LabelLinkPage({
    super.key,
    required this.link,
    required this.api,
    this.onItemUpdated,
    this.permission = 'edit',
  });
  final LabelLink link;
  final ApiClient api;
  final VoidCallback? onItemUpdated;
  final String permission;
  @override
  State<LabelLinkPage> createState() => _LabelLinkPageState();
}

class _LabelLinkPageState extends State<LabelLinkPage> {
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (!mounted) return;
    final link = widget.link;
    var api = widget.api;
    try {
      api.assertCurrentContext();
      final inventory = link.inventory;
      if (inventory != null) {
        final result = await api.collaboration(
          '/inventories/${Uri.encodeComponent(inventory)}',
        );
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        api.assertCurrentContext();
        final selection = InventoryContext.fromJson(
          Map<String, dynamic>.from(result['inventory'] as Map),
          accountId: api.accountId!,
          expectedInventory: inventory,
        );
        api = ApiClient.forInventory(api, selection, isCurrent: () => mounted);
      }
      if (link.item != null) {
        await openScannedItem(
          context,
          api,
          link.item!,
          permission: widget.permission,
          onItemUpdated: () {
            InventoryCache.clear();
            widget.onItemUpdated?.call();
          },
        );
      } else {
        final spaces = await api.listSpaces();
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        api.assertCurrentContext();
        final matches = spaces.where((s) => s['name'] == link.space);
        if (matches.length != 1) {
          throw const AskRequestException(
            'This Space is unavailable in this account.',
          );
        }
        await openDirectorySpace(context, api, matches.single);
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (reason) {
      if (mounted) setState(() => error = describeError(reason).$1);
    }
  }

  @override
  Widget build(BuildContext context) => UtilityPage(
    title: 'Scanned label',
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 72, 24, 32),
      children: [
        if (error == null)
          const Center(child: CircularProgressIndicator.adaptive())
        else
          const Center(child: InventoryObject('bin', 108)),
        const SizedBox(height: 16),
        Text(
          error == null ? 'Opening label…' : 'This label isn’t available',
          style: Theme.of(context).textTheme.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(error ?? 'Checking you have access', textAlign: TextAlign.center),
        if (error != null) ...[
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              if (error == null) return;
              setState(() => error = null);
              _open();
            },
            child: const Text('Try again'),
          ),
          TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Close'),
          ),
        ],
      ],
    ),
  );
}
