import 'space_icon_picker.dart';
import '../../core/inventory_context.dart';
export '../../core/inventory_context.dart' show spaceIdentifier;
import '../world/user_context.dart';
import '../world/inventory_object.dart';
import '../../core/app_theme.dart';
import '../../core/private_image.dart';
import '../../core/ui/utility_page.dart';
import '../chat/inventory_chat_button.dart';
import '../../core/ui/content_loading.dart';
import 'space_texture.dart';
import '../../core/ui/native_presentation.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/inventory_cache.dart';
import '../../core/low_stock_prefs.dart';
import '../notifications/notification_bell.dart';
import '../workspaces/resource_removal.dart';
import '../world/world_style.dart';
import 'inventory_page.dart';

Future<void> openDirectorySpace(
  BuildContext context,
  ApiClient? api,
  Map<String, dynamic> space, {
  Future<ApiClient> Function()? resolveApi,
  ValueChanged<int>? onRootTab,
  ValueChanged<String>? onAskAssistant,
}) async {
  assert(api != null || resolveApi != null);
  final presentation = UserContext.of(context);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => presentation.wrap(
        _DirectorySpacePage(
          api: api,
          space: space,
          resolveApi: resolveApi,
          onRootTab: onRootTab,
          onAskAssistant: onAskAssistant,
        ),
      ),
    ),
  );
}

class _DirectorySpacePage extends StatefulWidget {
  const _DirectorySpacePage({
    required this.api,
    required this.space,
    this.resolveApi,
    this.onRootTab,
    this.onAskAssistant,
  });
  final ApiClient? api;
  final ValueChanged<int>? onRootTab;
  final ValueChanged<String>? onAskAssistant;
  final Future<ApiClient> Function()? resolveApi;
  final Map<String, dynamic> space;
  @override
  State<_DirectorySpacePage> createState() => _DirectorySpacePageState();
}

class _DirectorySpacePageState extends State<_DirectorySpacePage> {
  late Future<Widget> _page = _load();
  Future<Widget> _load() async {
    final api = widget.api ?? await widget.resolveApi!();
    if (!mounted) return const SizedBox.shrink();
    api.assertCurrentContext();
    final result = await api.searchItems(query: '');
    final thresholds = await LowStockPrefs.loadAll();
    if (!mounted) return const SizedBox.shrink();
    api.assertCurrentContext();
    final name = widget.space['name'].toString();
    final id = spaceIdentifier(widget.space);
    return WorldStyle(
      child: LocationItemsPage(
        api: api,
        location: name,
        spaceId: id.isEmpty ? null : id,
        items: result.items
            .where((item) => item.belongsToSpace(id, name))
            .toList(),
        allItems: result.items,
        thresholds: thresholds,
        readOnly: !api.canEdit,
        onRootTab: widget.onRootTab,
        onAskAssistant: widget.onAskAssistant,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _page,
    builder: (context, snapshot) {
      if (snapshot.hasData) return snapshot.data!;
      return Scaffold(
        appBar: AppBar(title: Text(widget.space['name'].toString())),
        body: snapshot.hasError
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(describeError(snapshot.error!).$1),
                      TextButton(
                        onPressed: () => setState(() => _page = _load()),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : const ContentLoading(label: 'Loading items...'),
      );
    },
  );
}

/// Shared manual creation flow; the caller resolves an authorized inventory first.
Future<bool> createDirectorySpace(BuildContext context, ApiClient api) async {
  api.assertCurrentContext();
  if (!api.canEdit) return false;
  final name = await _askSpaceName(context);
  if (!context.mounted || name == null) return false;
  api.assertCurrentContext();
  await api.createSpace(name: name);
  api.assertCurrentContext();
  InventoryCache.clear();
  return true;
}

Future<Map<String, dynamic>?> createOrganizationSpace(
  BuildContext context,
  ApiClient api,
  String world,
) async {
  api.assertCurrentContext();
  final name = await _askSpaceName(context);
  if (!context.mounted || name == null) return null;
  api.assertCurrentContext();
  final saved = await api.collaboration(
    '/worlds/${Uri.encodeComponent(world)}/spaces',
    method: 'POST',
    data: {'name': name},
  );
  api.assertCurrentContext();
  final space = saved['space'];
  if (space is! Map || space['id'] == null) {
    throw const FormatException(
      'Saving could not be confirmed. Refresh Spaces before retrying.',
    );
  }
  InventoryCache.clear();
  return Map<String, dynamic>.from(space);
}

/// Both organization and inventory directories use the same scoped Space actions.
class SpaceDirectoryTile extends StatefulWidget {
  const SpaceDirectoryTile({
    super.key,
    required this.space,
    required this.subtitle,
    this.preview,
    this.onRootTab,
    this.onAskAssistant,
    required this.accountId,
    required this.resolveApi,
    required this.onChanged,
  });
  static const rowGap = 10.0;
  // A standard two-line ListTile plus the vertical content insets.
  static const placeholderHeight = 96.0;

  static Widget placeholder(BuildContext context, int row) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    const palettes = [
      SpaceTexturePalette.plum,
      SpaceTexturePalette.terracotta,
      SpaceTexturePalette.sage,
      SpaceTexturePalette.plum,
    ];
    Widget bar(double width, double height, Color color) => Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      ),
    );
    return SizedBox(
      height: placeholderHeight,
      child: _SpaceCard(
        fill: dark ? Colors.transparent : Colors.white,
        outline: dark ? const Color(0xff262626) : const Color(0xffe5e5ea),
        leading: Opacity(
          opacity: .45,
          child: SpaceTexture.swatch(palettes[row]),
        ),
        title: bar(
          const [112.0, 92.0, 128.0, 104.0][row],
          12,
          dark ? const Color(0xff242424) : const Color(0xffe4e4e9),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: bar(
            const [64.0, 52.0, 60.0, 56.0][row],
            10,
            dark ? const Color(0xff1a1a1a) : const Color(0xffefeff3),
          ),
        ),
        trailing: IconButton(
          onPressed: null,
          disabledColor: dark
              ? const Color(0xff333333)
              : const Color(0xffc7c7cc),
          icon: const Icon(CupertinoIcons.ellipsis),
        ),
      ),
    );
  }

  final Map<String, dynamic> space;
  final String subtitle;
  final SpacePreview? preview;
  final ValueChanged<int>? onRootTab;
  final ValueChanged<String>? onAskAssistant;
  final String? Function() accountId;
  final Future<ApiClient> Function() resolveApi;
  final Future<void> Function() onChanged;
  @override
  State<SpaceDirectoryTile> createState() => _SpaceDirectoryTileState();
}

class _SpaceDirectoryTileState extends State<SpaceDirectoryTile> {
  final _anchor = GlobalKey();
  final _icon = GlobalKey<SpaceIconButtonState>();
  bool _busy = false;
  String get name => widget.space['name'].toString();
  String get id => spaceIdentifier(widget.space);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeError(error).$1)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(ApiClient api) async {
    await openDirectorySpace(
      context,
      api,
      widget.space,
      onRootTab: widget.onRootTab,
      onAskAssistant: widget.onAskAssistant,
    );
    if (mounted) await widget.onChanged();
  }

  Future<void> _menu(ApiClient api) async {
    final box = _anchor.currentContext!.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final choice = usesNativePresentation
        ? showNativeChoices(
            context,
            title: name,
            rows: [
              {'id': 'open', 'title': 'Open Space', 'symbol': 'folder'},
              if (api.canEdit && id.isNotEmpty)
                {'id': 'rename', 'title': 'Rename', 'symbol': 'pencil'},
              if (id.isNotEmpty)
                {'id': 'icon', 'title': 'Choose icon', 'symbol': 'photo'},
              if (api.canDeleteSpace && id.isNotEmpty)
                {
                  'id': 'delete',
                  'title': 'Delete Space',
                  'symbol': 'trash',
                  'destructive': true,
                },
            ],
          )
        : showMenu<String>(
            context: context,
            position: RelativeRect.fromRect(
              origin & box.size,
              Offset.zero & overlay.size,
            ),
            items: [
              const PopupMenuItem(
                value: 'open',
                child: _MenuLabel(CupertinoIcons.folder_open, 'Open Space'),
              ),
              if (api.canEdit && id.isNotEmpty)
                const PopupMenuItem(
                  value: 'rename',
                  child: _MenuLabel(CupertinoIcons.pencil, 'Rename'),
                ),
              if (id.isNotEmpty)
                const PopupMenuItem(
                  value: 'icon',
                  child: _MenuLabel(CupertinoIcons.photo, 'Choose icon'),
                ),
              if (api.canDeleteSpace && id.isNotEmpty) ...[
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'delete',
                  child: _MenuLabel(
                    CupertinoIcons.trash,
                    'Delete Space',
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          );
    final action = await choice;
    if (!mounted || action == null) return;
    api.assertCurrentContext();
    if (action == 'open') {
      await _open(api);
    } else if (action == 'icon') {
      await _icon.currentState?.chooseIcon();
    } else if (action == 'rename') {
      final newName = await _askSpaceName(context, name: name);
      if (!mounted || newName == null || newName == name) return;
      api.assertCurrentContext();
      await api.renameSpace(spaceId: id, name: newName);
      api.assertCurrentContext();
      InventoryCache.clear();
      if (mounted) await widget.onChanged();
    } else if (action == 'delete') {
      final changed = await confirmResourceRemoval(
        context,
        api,
        kind: 'space',
        id: id,
        name: name,
      );
      if (!mounted || !changed) return;
      api.assertCurrentContext();
      await widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.space['image_url'];
    final low = widget.space['low_stock_count'] ?? widget.preview?.low;
    final count = widget.space['item_count'];
    final countLabel = count is num && count.isFinite && count >= 0
        ? '$count ${count == 1 ? 'item' : 'items'}'
        : 'Item count unavailable';
    final units =
        widget.preview?.units ??
        widget.space['unit_count'] ??
        (count == 0 ? 0 : null);
    final photos = <String>{
      if (photo is String && photo.isNotEmpty) photo,
      ...?widget.preview?.photos,
    }.toList();
    final badges = [
      if (low is num && low > 0) '$low running low',
      if (widget.subtitle.isNotEmpty) widget.subtitle,
      if (widget.space['is_shared'] == true) 'Shared',
    ];
    Widget bin() => InventoryObject('bin', 60, kit: widget.preview?.bin);
    Widget image(String url) => PrivateImage(
      url,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => bin(),
    );
    return _SpaceCard(
      outlineKey: ValueKey('space-outline-$id'),
      leading: SizedBox.square(
        dimension: 60,
        child: SpaceIconButton(
          key: _icon,
          spaceId: id,
          spaceName: name,
          accountId: widget.accountId,
          automaticArtwork: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: photos.length >= 4
                ? Column(
                    children: [
                      for (final start in [0, 2])
                        Expanded(
                          child: Row(
                            children: [
                              for (final url in photos.skip(start).take(2))
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(.5),
                                    child: image(url),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  )
                : photos.isEmpty
                ? bin()
                : image(photos.first),
          ),
        ),
      ),
      title: Text(name, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              countLabel,
              if (units is num) '$units ${units == 1 ? 'unit' : 'units'}',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary(context),
            ),
          ),
          if (badges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 3,
                children: [
                  for (final badge in badges)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.surface2(context),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          badge,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: badge.endsWith('running low')
                                    ? (AppTheme.isDark(context)
                                          ? const Color(0xffefbf78)
                                          : const Color(0xff855008))
                                    : AppTheme.textSecondary(context),
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      trailing: IconButton(
        key: _anchor,
        tooltip: 'Options for $name',
        onPressed: _busy
            ? null
            : () => _run(() async {
                final api = await widget.resolveApi();
                if (!mounted) return;
                api.assertCurrentContext();
                await _menu(api);
              }),
        icon: const Icon(CupertinoIcons.ellipsis),
      ),
      onTap: _busy
          ? null
          : () => _run(() async {
              // Show the destination immediately, while its authorized data is resolved.
              await openDirectorySpace(
                context,
                null,
                widget.space,
                resolveApi: widget.resolveApi,
                onRootTab: widget.onRootTab,
                onAskAssistant: widget.onAskAssistant,
              );
              if (mounted) await widget.onChanged();
            }),
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const _SpaceCard({
    this.outlineKey,
    this.outline,
    this.fill,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
  final Key? outlineKey;
  final Color? outline;
  final Color? fill;
  final Widget leading, title, subtitle, trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    key: outlineKey,
    color: fill ?? AppTheme.surface(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: outline ?? AppTheme.border(context)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 3), subtitle],
              ),
            ),
            trailing,
          ],
        ),
      ),
    ),
  );
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.icon, this.label, {this.color});
  final IconData icon;
  final String label;
  final Color? color;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 21, color: color),
      const SizedBox(width: 14),
      Flexible(
        child: Text(label, style: TextStyle(color: color)),
      ),
    ],
  );
}

Future<String?> _askSpaceName(BuildContext context, {String? name}) {
  if (usesNativePresentation) {
    return showNativeNamePrompt(
      context,
      title: name == null ? 'New Space' : 'Rename Space',
      placeholder: 'Space name',
      initial: name,
    );
  }
  return showDialog<String>(
    context: context,
    builder: (_) => _SpaceNameDialog(name: name),
  );
}

class _SpaceNameDialog extends StatefulWidget {
  const _SpaceNameDialog({this.name});
  final String? name;
  @override
  State<_SpaceNameDialog> createState() => _SpaceNameDialogState();
}

class _SpaceNameDialogState extends State<_SpaceNameDialog> {
  late final _text = TextEditingController(text: widget.name);
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    if (_text.text.trim().isNotEmpty) Navigator.pop(context, _text.text.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.name == null ? 'New Space' : 'Rename Space'),
    content: TextField(
      controller: _text,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Space name'),
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _save(),
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: _text.text.trim().isEmpty ? null : _save,
        child: const Text('Save'),
      ),
    ],
  );
}

/// Inventory entry is a Space directory, never the retired dashboard shell.
class InventorySpacesPage extends StatefulWidget {
  const InventorySpacesPage({
    super.key,
    required this.api,
    this.onBack,
    this.onAskAssistant,
  });
  final ApiClient api;
  final VoidCallback? onBack;
  final ValueChanged<String>? onAskAssistant;
  @override
  State<InventorySpacesPage> createState() => _InventorySpacesPageState();
}

class _InventorySpacesPageState extends State<InventorySpacesPage> {
  List<Map<String, dynamic>>? _spaces;
  Map<String, SpacePreview> _hints = {};
  Object? _error;
  String _query = '';
  int _generation = 0;
  bool _creating = false;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final rows = await widget.api.listSpaces();
      if (!mounted || generation != _generation) return;
      widget.api.assertCurrentContext();
      setState(() {
        _spaces = rows;
        _hints = widget.api.inventoryContext == null
            ? {}
            : UserContext.spaceHints(
                InventoryCache.forContext(widget.api.cacheKey),
                rows,
              );
        _error = null;
      });
      if (rows.any((s) => s['item_count'] != 0)) {
        try {
          final result = await widget.api.searchItems(query: '');
          final thresholds = await LowStockPrefs.loadAll();
          if (!mounted || generation != _generation) return;
          widget.api.assertCurrentContext();
          setState(
            () => _hints = UserContext.spaceHints(
              result.items,
              rows,
              thresholds: thresholds,
            ),
          );
        } catch (_) {
          // Item previews are optional. Keep the authorized directory available.
        }
      }
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    }
  }

  Future<void> _create() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final created = await createDirectorySpace(context, widget.api);
      if (mounted && created) await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeError(error).$1)));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => WorldStyle(
    child: Builder(
      builder: (context) {
        final inventory = widget.api.inventoryContext;
        final rows = (_spaces ?? [])
            .where(
              (row) => row['name'].toString().toLowerCase().contains(
                _query.toLowerCase(),
              ),
            )
            .toList();
        return UtilityPage(
          title: 'Spaces',
          onBack: widget.onBack,
          floatingActionButton: InventoryChatButton(api: widget.api),
          actions: [NotificationBell(api: widget.api)],
          body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              children: [
                const UtilityHeading('Spaces'),
                if (inventory != null)
                  Text(
                    inventory.label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search Spaces',
                    prefixIcon: Icon(CupertinoIcons.search),
                  ),
                ),
                if (_error != null) ...[
                  Text(describeError(_error!).$1),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ] else ...[
                  const SizedBox(height: 16),
                  if (_spaces == null)
                    const ContentLoading(label: 'Loading Spaces...')
                  else if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        _query.isEmpty
                            ? 'No Spaces yet.'
                            : 'No matching Spaces.',
                      ),
                    ),
                  for (final space in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SpaceDirectoryTile(
                        key: ValueKey(spaceIdentifier(space)),
                        space: space,
                        accountId: () => widget.api.accountId,
                        preview: _hints[spaceIdentifier(space)],
                        onAskAssistant: widget.onAskAssistant,
                        subtitle: '',
                        resolveApi: () async => widget.api,
                        onChanged: _load,
                      ),
                    ),
                ],
                if (widget.api.canEdit)
                  TextButton.icon(
                    onPressed: _creating || _spaces == null ? null : _create,
                    icon: const Icon(CupertinoIcons.plus),
                    label: const Text('New Space'),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
