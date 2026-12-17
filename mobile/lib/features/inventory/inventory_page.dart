import '../world/native_bottom_tabs.dart';
import '../../core/ui/native_presentation.dart';
import 'inventory_item_thumbnail.dart';
import '../../core/inventory_context.dart' show spaceIdentifier;
import 'item_variants.dart';
import '../world/inventory_inbox.dart';
import '../world/user_context.dart';
import 'package:mobile/core/notification_visit.dart';
import '../../core/ui/scroll_glass.dart';
import '../chat/inventory_chat_button.dart';
import '../../core/account_refresh.dart';
import '../../core/ui/native_menu_button.dart';
import '../../core/ui/liquid_surface.dart';
import '../review/review_queue_page.dart';
import '../workspaces/resource_removal.dart';
import 'package:mobile/core/private_image.dart';
import '../notifications/notification_bell.dart';
import 'package:mobile/core/ui/glass_control.dart';
import 'dart:async';
import '../world/organization_orders.dart';
import '../profile/account_button.dart';
import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/app_theme.dart';
import '../../core/inventory_cache.dart';
import '../../core/low_stock_prefs.dart';
import '../../core/restock_plan.dart';
import '../../core/ui/restock_status.dart';
import '../../core/low_stock_notifications.dart';
import '../../core/pro_status.dart';
import '../../core/upgrade_sheet.dart';
import '../../core/ui/app_colors.dart';
import '../../core/ui/content_loading.dart';
import '../../core/ui/glass_fab.dart';
import '../sharing/share_space_sheet.dart';
import 'bin_label_sheet.dart';
import 'space_labels_page.dart';
import 'item_detail_sheet.dart';
import 'item_editor_sheet.dart';
import 'item_sort.dart';
import 'space_icon_picker.dart';
import '../scan/upload_photo_flow.dart';
import '../scan/space_barcode_flow.dart';
import '../scan/import_sheet_page.dart';
import '../scan/bom_readiness_page.dart';
import '../scan/project_kits_page.dart';
import '../checkout/checkout_page.dart';
import '../shopping/shopping_list_page.dart';
import '../sharing/shared_inventory_page.dart';
import '../sharing/space_members_page.dart';
import '../showcase/tutorial_controller.dart';
import 'package:mobile/core/ui/app_text.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    required this.api,
    required this.refreshToken,
    this.initialQuery,
    this.openAddItem = false,
    this.visit,
    this.showAppBar = true,
    this.onRegisterJoinSpace,
    this.onRegisterOpenAssistDestination,
    this.onSpaceDeleted,
  });

  final ApiClient api;
  final int refreshToken;
  final String? initialQuery;
  final NotificationVisit? visit;
  final bool openAddItem;
  final bool showAppBar;
  final ValueChanged<String>? onSpaceDeleted;
  final void Function(VoidCallback)? onRegisterJoinSpace;
  final void Function(Future<void> Function(Map<String, dynamic>))?
  onRegisterOpenAssistDestination;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class LocationItemsPage extends StatefulWidget {
  const LocationItemsPage({
    super.key,
    required this.api,
    required this.location,
    required this.items,
    required this.thresholds,
    required this.allItems,
    this.spaceId,
    this.readOnly = false,
    this.openLowQuantity = false,
    this.onRootTab,
    this.onAskAssistant,
    this.onAlertSaved,
  });

  final ApiClient api;
  final String location;
  final List<InventoryItem> items;
  final Map<String, int> thresholds;
  final List<InventoryItem> allItems;
  final String? spaceId;
  final bool readOnly, openLowQuantity;
  final ValueChanged<int>? onRootTab;
  final ValueChanged<String>? onAskAssistant;
  final VoidCallback? onAlertSaved;

  @override
  State<LocationItemsPage> createState() => _LocationItemsPageState();
}

class _LocationItemsPageState extends State<LocationItemsPage>
    with TickerProviderStateMixin {
  void _askFindEZ(String query) {
    widget.api.assertCurrentContext();
    final open = widget.onAskAssistant;
    if (open != null) {
      open(query);
      return;
    }
    InventoryChatButton(
      api: widget.api,
      spaceId: widget.spaceId,
      spaceName: _location,
    ).open(context, initialMessage: query);
  }

  late final AccountRefresh _accountRefresh;
  late String _location;
  String? _syncError;
  bool get _canEdit => !widget.readOnly && widget.api.canEdit;
  bool _removed = false;
  Map<String, String>? _borrowers;
  int _checkoutGeneration = 0;
  late List<InventoryItem> _items;
  late Map<String, int> _thresholds;
  bool _changed = false;
  bool _fabOpen = false;
  late final AnimationController _fabController;
  late final CurvedAnimation _fabAnimation;
  late final TextEditingController _joinCodeCtrl;
  String _selectedCategory = 'All';
  final _spaceScrollKey = GlobalKey<NestedScrollViewState>();
  final _expandedVariants = <(String, String), bool>{};
  String _spaceSearchQuery = '';

  late final TabController _spaceTabs;
  bool _onReviewPage = false;
  bool _showLowQuantity = false;
  late final TextEditingController _spaceSearchController;
  ItemSortOption _sortOption = ItemSortOption.nameAZ;

  @override
  void dispose() {
    _spaceTabs.dispose();
    _accountRefresh.dispose();
    _fabAnimation.dispose();
    _fabController.dispose();
    _joinCodeCtrl.dispose();
    _spaceSearchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _location = widget.location;
    _onReviewPage = _showLowQuantity = widget.openLowQuantity;
    _spaceTabs =
        TabController(
          length: 2,
          initialIndex: _onReviewPage ? 1 : 0,
          vsync: this,
        )..addListener(() {
          final reviewing = _spaceTabs.index == 1;
          if (mounted && _onReviewPage != reviewing) {
            FocusScope.of(context).unfocus();
            setState(() => _onReviewPage = reviewing);
          }
        });
    _accountRefresh = AccountRefresh(
      refresh: _refreshSpace,
      isActive: () =>
          mounted && (ModalRoute.of(context)?.isCurrent ?? true) && (!_fabOpen),
    );
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _fabAnimation = CurvedAnimation(
      parent: _fabController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _joinCodeCtrl = TextEditingController();
    _spaceSearchController = TextEditingController();
    loadSortPref().then((v) {
      if (mounted) setState(() => _sortOption = v);
    });
    _items = List<InventoryItem>.from(widget.items)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _thresholds = Map<String, int>.from(widget.thresholds);
    unawaited(_loadCheckouts());
  }

  Future<void> _loadCheckouts() async {
    if (!mounted || widget.api.inventoryContext == null) return;
    final generation = ++_checkoutGeneration;
    try {
      final active = await widget.api.getActiveCheckouts();
      if (!mounted || generation != _checkoutGeneration) return;
      widget.api.assertCurrentContext();
      final borrowers = <String, String>{};
      for (final line in active) {
        final details = line['items'];
        final id =
            line['item_id'] ?? (details is Map ? details['item_id'] : null);
        if (id is String) {
          borrowers[id] = line['checked_out_by']?.toString() ?? '';
        }
      }
      setState(() => _borrowers = borrowers);
    } catch (_) {
      if (mounted && generation == _checkoutGeneration && _borrowers != null) {
        setState(() => _borrowers = null);
      }
    }
  }

  Future<void> _refreshSpace() async {
    try {
      final spaces = await widget.api.listSpaces();
      if (!mounted) return;
      final matches = spaces.where(
        (space) => widget.spaceId != null
            ? spaceIdentifier(space) == widget.spaceId
            : space['name'] == _location,
      );
      if (matches.isEmpty && widget.spaceId != null) {
        setState(() {
          _removed = true;
          _items = [];
        });
        return;
      }
      final name = matches.firstOrNull?['name']?.toString() ?? _location;
      final result = await widget.api.searchItems(query: '');
      if (!mounted) return;
      setState(() {
        _location = name;
        _syncError = null;
        _items = result.items
            .where((item) => item.belongsToSpace(widget.spaceId, name))
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _syncError = describeError(error).$1;
        if (error is dio.DioException &&
            [401, 403, 404, 410].contains(error.response?.statusCode)) {
          _removed = true;
          _items = [];
        }
      });
    }
  }

  int _totalCount() {
    return _items.fold<int>(
      0,
      (acc, it) => acc + (it.quantity <= 0 ? 0 : it.quantity),
    );
  }

  Future<void> _editItem(InventoryItem item) async {
    _showProductInfo(context, item);
  }

  Future<void> _deleteItem(InventoryItem item) async {
    if (!widget.api.canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('You have view-only access to this inventory.'),
        ),
      );
      return;
    }
    final ok = await showAppConfirmation(
      context,
      title: 'Delete item?',
      message: item.name,
    );
    if (!ok || !mounted) return;
    try {
      await widget.api.deleteItem(itemId: item.itemId);
      await LowStockPrefs.setThreshold(itemId: item.itemId, threshold: null);
      if (!mounted) return;
      setState(() {
        _items = _items.where((e) => e.itemId != item.itemId).toList();
        final next = Map<String, int>.from(_thresholds);
        next.remove(item.itemId);
        _thresholds = next;
        _changed = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: AppText('Item deleted')));
    } on dio.DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(e).$1)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(e).$1)));
    }
  }

  Widget _buildItemRow(InventoryItem item, {String? variant}) {
    final isLow = _isLowQuantity(item);
    final borrower = _borrowers?[item.itemId];
    final imageUrl = (item.imageUrl ?? '').trim();
    // Short row swipes keep their item actions. A swipe across the row
    // towards the adjacent page should navigate even when Dismissible wins
    // the horizontal gesture arena before the surrounding TabBarView.
    Offset? dragStart;
    bool crossedPage = false;
    return Listener(
      onPointerDown: (event) {
        dragStart = event.position;
        crossedPage = false;
      },
      onPointerUp: (event) {
        final start = dragStart;
        if (start == null) return;
        final delta = event.position - start;
        crossedPage =
            delta.dx.abs() >= MediaQuery.sizeOf(context).width * .55 &&
            delta.dx.abs() > delta.dy.abs();
      },
      child: Dismissible(
        key: ValueKey(item.itemId),
        direction: !_canEdit
            ? DismissDirection.none
            : DismissDirection.horizontal,
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 16),
          color: AppTheme.adaptive(context, AppColors.swipe),
          child: const Icon(Icons.edit_outlined),
        ),
        secondaryBackground: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 16),
          color: AppTheme.adaptive(context, const Color(0x1AFF3B30)),
          child: Icon(
            Icons.delete_outline,
            color: AppTheme.foreground(context, AppColors.danger),
          ),
        ),
        confirmDismiss: (direction) async {
          final targetPage = direction == DismissDirection.endToStart ? 1 : 0;
          if (crossedPage && _spaceTabs.index != targetPage) {
            _spaceTabs.animateTo(targetPage);
            return false;
          }
          if (direction == DismissDirection.startToEnd) {
            await _editItem(item);
            return false;
          }
          if (direction == DismissDirection.endToStart) {
            await _deleteItem(item);
            return false;
          }
          return false;
        },
        child: InkWell(
          onTap: () => _showProductInfo(context, item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                if (variant == null) ...[
                  InventoryItemThumbnail(imageUrl),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        variant ?? item.displayName,
                        style: TextStyle(
                          color: AppTheme.foreground(context, Colors.white),
                          fontSize: 15,
                          fontWeight: AppTypography.medium,
                        ),
                      ),
                      if (borrower != null)
                        Text(
                          borrower.isEmpty
                              ? 'Checked out'
                              : 'Out with $borrower',
                          style: TextStyle(color: inventoryBlue(context)),
                        ),
                      if (variant == null && item.category.isNotEmpty)
                        AppText(
                          [if (variant == null) item.category].join(' · '),
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isLow || item.quantity == 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      item.quantity == 0 ? 'Out' : 'Low',
                      style: TextStyle(
                        fontWeight: AppTypography.regular,
                        color: item.quantity == 0
                            ? (AppTheme.isDark(context)
                                  ? const Color(0xffff8a80)
                                  : const Color(0xffc2362f))
                            : (AppTheme.isDark(context)
                                  ? const Color(0xfff0b45c)
                                  : const Color(0xff9a5b10)),
                      ),
                    ),
                  ),
                Semantics(
                  label: 'Quantity ${item.quantity}',
                  child: Text(
                    '${item.quantity}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _joinSpaceDialog() async {
    _joinCodeCtrl.clear();
    String? error;
    await showDialog(
      useRootNavigator: false,
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (_, setDlgState) => AlertDialog(
          backgroundColor: AppTheme.surface2(context),
          title: AppText(
            'Join a Space',
            style: TextStyle(color: AppTheme.foreground(context, Colors.white)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _joinCodeCtrl,
                autofocus: true,
                maxLength: 6,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                style: AppTypography.bodyStyleOf(
                  context,
                  TextStyle(
                    color: AppTheme.foreground(context, Colors.white),
                    fontSize: 20,
                    letterSpacing: 0,
                  ),
                ),
                decoration: InputDecoration(
                  hintText: '6-character code',
                  hintStyle: AppTypography.bodyStyleOf(
                    context,
                    TextStyle(
                      color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                    ),
                  ),
                  counterStyle: AppTypography.bodyStyleOf(
                    context,
                    TextStyle(
                      color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                    ),
                  ),
                ),
              ),
              if (error != null)
                AppText(
                  error!,
                  style: TextStyle(
                    color: AppTheme.foreground(context, Color(0xFFFF453A)),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: const AppText('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final code = _joinCodeCtrl.text.trim().toUpperCase();
                if (code.length != 6) {
                  setDlgState(() => error = 'Enter a 6-character code.');
                  return;
                }
                try {
                  await widget.api.joinShare(code);
                  if (dlgCtx.mounted) Navigator.pop(dlgCtx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: AppText(
                          'Joined! Check Joined Spaces to view.',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  setDlgState(() => error = 'Invalid code or already joined.');
                }
              },
              child: const AppText('Join'),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _sortedCategoryPills() {
    final catSet = <String>{};
    for (final it in widget.allItems) {
      if (it.spaceId != widget.spaceId) continue;
      final c = it.category.trim().isEmpty
          ? 'Uncategorized'
          : it.category.trim();
      catSet.add(c);
    }
    final sorted = catSet.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['All', ...sorted];
  }

  bool _isLowQuantity(InventoryItem item) =>
      item.quantity <=
      ((item.reorderEnabled
              ? item.reorderThreshold
              : _thresholds[item.itemId]) ??
          0);

  void _onCategoryPillTapped(String cat) {
    setState(() => _selectedCategory = cat);
    final scroll = _spaceScrollKey.currentState;
    if (scroll != null && scroll.innerController.hasClients) {
      scroll.innerController.jumpTo(0);
    }
  }

  void _showProductInfo(BuildContext context, InventoryItem item) {
    final existingThr = _thresholds[item.itemId];
    showItemDetailSheet(
      context,
      item: item,
      api: widget.api,
      permission: !_canEdit ? 'view' : 'edit',
      initialThreshold: existingThr,
      onAskAssistant: widget.onAskAssistant,
      onDelete: _canEdit ? _deleteItem : null,
      spaceName: _location,
      onItemUpdated: (updated) {
        if (!mounted) return;
        final index = _items.indexWhere(
          (entry) => entry.itemId == updated.itemId,
        );
        if (index == -1) return;
        setState(() {
          _items[index] = updated;
          _changed = true;
        });
      },
      onThresholdChanged: (threshold) {
        if (threshold != null) widget.onAlertSaved?.call();
        if (!mounted) return;
        final next = Map<String, int>.from(_thresholds);
        if (threshold == null) {
          next.remove(item.itemId);
        } else {
          next[item.itemId] = threshold;
        }
        setState(() => _thresholds = next);
      },
    ).then((_) => _loadCheckouts());
  }

  Future<void> _uploadImage() async {
    await runUploadPhotoFlow(
      context: context,
      api: widget.api,
      preselectedSpace: _location,
      permission: !_canEdit ? 'view' : 'edit',
      preselectedSpaceId: widget.spaceId,
      onItemsSaved: () async {
        if (!mounted) return;
        _changed = true;
        try {
          final reload = await widget.api.searchItems(query: '');
          final locationItems =
              reload.items
                  .where((i) => i.belongsToSpace(widget.spaceId, _location))
                  .toList()
                ..sort(
                  (a, b) =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                );
          if (!mounted) return;
          setState(() {
            _items = locationItems;
          });
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AppText('Items saved, but the list could not refresh.'),
            ),
          );
        }
      },
    );
  }

  bool get _hasOrderSpace =>
      widget.spaceId?.isNotEmpty == true &&
      widget.api.inventoryContext?.organizationId != null;

  Future<void> _openOrders({bool importing = false}) async {
    if (!_hasOrderSpace) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => OrganizationOrders(
          api: widget.api,
          organizationId: widget.api.inventoryContext!.organizationId!,
          spaceId: widget.spaceId,
          spaceName: _location,
          startImport: importing,
        ),
      ),
    );
  }

  Future<void> _importSpreadsheet() async {
    final imported = await Navigator.of(context).push<bool>(
      ImportSheetPage(
        pickOnOpen: true,
        api: widget.api,
        location: _location,
        spaceId: widget.spaceId,
      ).route(),
    );
    if (imported != true) return;

    _changed = true;
    try {
      final reload = await widget.api.searchItems(query: '');
      final locationItems =
          reload.items
              .where((item) => item.belongsToSpace(widget.spaceId, _location))
              .toList()
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
      if (!mounted) return;
      setState(() {
        _items = locationItems;
      });
    } catch (error) {
      debugPrint('[Inventory] refresh after spreadsheet import failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Import finished, but the list could not refresh.'),
        ),
      );
    }
  }

  void _openBuildReadiness() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BomReadinessPage(api: widget.api, location: _location),
    ),
  );

  void _openProjectKits() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ProjectKitsPage(api: widget.api, location: _location),
    ),
  );

  Future<void> _scanBarcode() async {
    await runSpaceBarcodeFlow(
      context: context,
      api: widget.api,
      preselectedSpace: _location,
      permission: !_canEdit ? 'view' : 'edit',
      onItemsSaved: () async {
        if (!mounted) return;
        _changed = true;
        final reload = await widget.api.searchItems(query: '');
        final locationItems =
            reload.items
                .where((i) => i.belongsToSpace(widget.spaceId, _location))
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );
        if (!mounted) return;
        setState(() {
          _items = locationItems;
        });
      },
    );
  }

  Widget _buildGroupedList() {
    final matches = _items
        .where(
          (item) =>
              (_selectedCategory == 'All' ||
                  (item.category.trim().isEmpty
                          ? 'Uncategorized'
                          : item.category) ==
                      _selectedCategory) &&
              item.searchScore(_spaceSearchQuery) > 0,
        )
        .toList();
    sortInventoryItems(matches, _sortOption);
    final groups = groupVariants(matches);
    if (groups.isEmpty && _spaceSearchQuery.isNotEmpty) {
      return const SliverToBoxAdapter(
        child: Center(child: Text('No items match your search')),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      sliver: SliverList.builder(
        itemCount: groups.length,
        itemBuilder: (context, index) {
          final group = groups[index], rows = group.items;
          final key = (rows.first.category, group.name);
          final open =
              _expandedVariants[key] ??
              (index == 0 || _spaceSearchQuery.isNotEmpty);
          if (rows.length == 1) {
            return Card(
              margin: const EdgeInsets.only(bottom: 9),
              color: AppTheme.surface(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildItemRow(rows.single),
            );
          }
          final low = rows.where(_isLowQuantity).length;
          return Card(
            margin: const EdgeInsets.only(bottom: 9),
            color: AppTheme.surface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: InventoryItemThumbnail(
                    rows
                            .firstWhere(
                              (i) => i.imageUrl?.isNotEmpty == true,
                              orElse: () => rows.first,
                            )
                            .imageUrl ??
                        '',
                  ),
                  title: Text(group.name),
                  subtitle: Text(
                    '${rows.length} sizes · ${rows.fold<int>(0, (n, i) => n + i.quantity)} on hand${low > 0 ? ' · $low low' : ''}',
                  ),
                  trailing: Icon(open ? Icons.expand_less : Icons.expand_more),
                  onTap: () => setState(() => _expandedVariants[key] = !open),
                ),
                if (open)
                  for (final row in rows)
                    _buildItemRow(row, variant: variantParts(row.name)?.$2),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_removed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Space unavailable')),
        body: const Center(
          child: Text('This Space was deleted or is no longer available.'),
        ),
      );
    }

    final topInset = MediaQuery.paddingOf(context).top;
    final hasRootTabs = usesNativeBottomTabs && widget.onRootTab != null;
    return Scaffold(
      extendBody: true,
      bottomNavigationBar:
          hasRootTabs && MediaQuery.viewInsetsOf(context).bottom == 0
          ? ScrollGlass(
              top: false,
              tint: false,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: NativeBottomTabs(
                    selected: 1,
                    notifyReselection: true,
                    onScan: _canEdit ? _showSpaceAdd : null,
                    onSelected: (index) {
                      Navigator.of(context).pop(_changed);
                      widget.onRootTab!(index);
                    },
                  ),
                ),
              ),
            )
          : IgnorePointer(
              child: ScrollGlass(
                top: false,
                child: SizedBox(
                  height: 24 + MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ),
      backgroundColor: AppTheme.bg(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: SafeArea(
              top: false,
              bottom: false,
              child: _spaceScrollIndicator(
                NestedScrollView(
                  key: _spaceScrollKey,
                  headerSliverBuilder: (_, _) => [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: topInset),
                          _buildSpaceAppBar(),
                          _buildItemsHeader(context),
                          _tabControls(review: _onReviewPage),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                  body: TabBarView(
                    controller: _spaceTabs,
                    physics: _fabOpen
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    children: [
                      _buildItemsPage(context),
                      _buildSpaceReviewPage(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ScrollGlass(
                tint: false,
                child: SizedBox(height: topInset + 6),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: hasRootTabs || _onReviewPage || !_canEdit
          ? null
          : _buildSpeedDial(),
    );
  }

  // The header and results have separate scroll positions but represent one
  // document. Report their combined extent to a single fading iOS indicator.
  Widget _spaceScrollIndicator(Widget child) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return child;
    return PrimaryScrollController.none(
      child: CupertinoScrollbar(
        thickness: 2.5,
        child: Builder(
          builder: (indicatorContext) =>
              NotificationListener<ScrollNotification>(
                onNotification: (event) {
                  if (event.metrics.axis != Axis.vertical) return false;
                  final nested = _spaceScrollKey.currentState;
                  final outer = nested?.outerController.positions.singleOrNull;
                  final inner = nested?.innerController.positions.singleOrNull;
                  if (outer == null ||
                      inner == null ||
                      !outer.hasContentDimensions ||
                      !inner.hasContentDimensions) {
                    return false;
                  }
                  final metrics = outer.copyWith(
                    pixels: outer.pixels + inner.pixels,
                    minScrollExtent:
                        outer.minScrollExtent + inner.minScrollExtent,
                    maxScrollExtent:
                        outer.maxScrollExtent + inner.maxScrollExtent,
                  );
                  if (event is ScrollUpdateNotification ||
                      event is OverscrollNotification) {
                    ScrollUpdateNotification(
                      metrics: metrics,
                      context: indicatorContext,
                    ).dispatch(indicatorContext);
                    return true;
                  }
                  if (event is ScrollEndNotification) {
                    ScrollEndNotification(
                      metrics: metrics,
                      context: indicatorContext,
                    ).dispatch(indicatorContext);
                    return true;
                  }
                  return false;
                },
                child: child,
              ),
        ),
      ),
    );
  }

  Widget _buildSpaceAppBar() {
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NotificationBell(api: widget.api, nativeToolbar: true),
        if (_canEdit && usesNativeBottomTabs && widget.onRootTab != null) ...[
          if (usesNativePresentation)
            NativeToolbarButton(
              symbol: 'plus',
              glass: false,
              label: 'Add to Space',
              onPressed: _showSpaceAdd,
            )
          else
            LiquidIconButton(
              tooltip: 'Add to Space',
              icon: CupertinoIcons.plus,
              onPressed: _showSpaceAdd,
            ),
        ],
        AppMenuButton(
          glass: false,
          label: 'Space options',
          onSelected: _onFabItemTap,
          items: [
            if (_hasOrderSpace) const AppMenuItem('Orders', 'Orders', 'cart'),
            const AppMenuItem('Project Kits', 'Projects', 'folder'),
            if (_hasOrderSpace && _canEdit)
              const AppMenuItem(
                'Import orders',
                'Import orders',
                'square.and.arrow.down',
              ),
            if (_canEdit)
              const AppMenuItem(
                'Import Spreadsheet',
                'Import Spreadsheet',
                'tablecells',
              ),
            if (_canEdit &&
                (widget.api.inventoryContext == null ||
                    widget.api.inventoryContext!.isPersonal))
              const AppMenuItem(
                'Share Space',
                'Share Space',
                'square.and.arrow.up',
              ),
            if (widget.api.inventoryContext == null)
              const AppMenuItem(
                'Join Space',
                'Join Space',
                'person.badge.plus',
              ),
            if (widget.spaceId != null)
              const AppMenuItem(
                'Print item labels',
                'Print item labels',
                'printer',
              ),
            const AppMenuItem('Print Bin Label', 'Print Bin Label', 'qrcode'),
            if (widget.api.inventoryContext == null ||
                widget.api.inventoryContext!.isPersonal)
              const AppMenuItem('Members', 'Members', 'person.2'),
          ],
        ),
      ],
    );
    final bar = AppBar(
      primary: false,
      toolbarHeight: 48,
      actionsPadding: const EdgeInsetsDirectional.only(end: 10),
      leading: BackButton(onPressed: () => Navigator.of(context).pop(_changed)),
      actions: [
        if (usesNativePresentation)
          SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: UiKitView(
                      key: ValueKey(Theme.of(context).brightness),
                      viewType: 'com.findez.app/toolbar-capsule',
                      creationParams:
                          Theme.of(context).brightness == Brightness.dark,
                      creationParamsCodec: const StandardMessageCodec(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: controls,
                ),
              ],
            ),
          )
        else
          controls,
      ],
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    );
    return SizedBox(height: bar.preferredSize.height, child: bar);
  }

  Widget _buildItemsHeader(BuildContext context) {
    final itemCount = _items.length;
    final units = _totalCount();
    final low = _items.where(_isLowQuantity).length;
    final checkedOut = _items
        .where((item) => _borrowers?.containsKey(item.itemId) == true)
        .length;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InventoryTitle(
            _location,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$itemCount ${itemCount == 1 ? "item" : "items"} · '
                '$units ${units == 1 ? "unit" : "units"}${_canEdit ? '' : ' · View only'}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (low > 0)
                TextButton(
                  style: TextButton.styleFrom(
                    textStyle: Theme.of(context).textTheme.bodySmall,
                  ),
                  onPressed: () {
                    setState(() => _showLowQuantity = true);
                    _spaceTabs.animateTo(1);
                  },
                  child: Text('$low running low'),
                ),
              if (checkedOut > 0)
                Text(
                  '$checkedOut checked out',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_syncError != null) Text(_syncError!),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<int>(
              groupValue: _onReviewPage ? 1 : 0,
              backgroundColor: AppTheme.surface2(context),
              thumbColor: AppTheme.surface(context),
              onValueChanged: (value) {
                if (value != null) _spaceTabs.animateTo(value);
              },
              children: {
                for (final entry in const {
                  0: 'All items',
                  1: 'Needs attention',
                }.entries)
                  entry.key: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabControls({required bool review}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (review)
            _buildReviewSelector()
          else ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _spaceSearchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(CupertinoIcons.search, size: 17),
                      filled: true,
                      fillColor: AppTheme.surface2(context),
                      hintText: 'Search items',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      hintStyle: Theme.of(context).textTheme.bodySmall,
                      border: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: (q) => setState(() => _spaceSearchQuery = q),
                    onSubmitted: (q) {
                      FocusScope.of(context).unfocus();
                      if (widget.api.inventoryContext != null &&
                          RegExp(
                            r'^(where|which|what|who|how|when|can|do|does|is|are)\b|\?$',
                            caseSensitive: false,
                          ).hasMatch(q.trim())) {
                        _askFindEZ(q.trim());
                      }
                    },
                  ),
                ),
                if (widget.api.inventoryContext != null)
                  if (usesNativePresentation)
                    NativeToolbarButton(
                      label: 'Ask FindEZ',
                      symbol: 'bubble.left',
                      symbolSize: 16,
                      glass: false,
                      onPressed: () =>
                          _askFindEZ(_spaceSearchController.text.trim()),
                    )
                  else
                    IconButton(
                      tooltip: 'Ask FindEZ',
                      icon: const Icon(CupertinoIcons.chat_bubble, size: 17),
                      onPressed: () =>
                          _askFindEZ(_spaceSearchController.text.trim()),
                    ),
                IconButton(
                  tooltip: 'Sort and filter',
                  icon: const Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: 20,
                  ),
                  onPressed: _showFilters,
                ),
              ],
            ),
            if (_selectedCategory != 'All')
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  label: Text(_selectedCategory),
                  onDeleted: () => _onCategoryPillTapped('All'),
                  deleteButtonTooltipMessage: 'Clear category',
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: StatefulBuilder(
              builder: (context, update) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sort and filter',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  DropdownButton<ItemSortOption>(
                    value: _sortOption,
                    isExpanded: true,
                    items: [
                      for (final opt in ItemSortOption.values)
                        DropdownMenuItem(
                          value: opt,
                          child: Text(itemSortLabel(opt)),
                        ),
                    ],
                    onChanged: (opt) {
                      if (opt == null) return;
                      setState(() => _sortOption = opt);
                      update(() {});
                      unawaited(saveSortPref(opt));
                    },
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final cat in _sortedCategoryPills())
                        ChoiceChip(
                          label: Text(cat),
                          selected: _selectedCategory == cat,
                          onSelected: (_) {
                            _onCategoryPillTapped(cat);
                            update(() {});
                          },
                        ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(sheet),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemsPage(BuildContext context) => Stack(
    children: [
      Container(
        color: AppTheme.bg(context),
        child: CustomScrollView(
          key: const PageStorageKey('space-items'),
          primary: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            // Empty state or items list
            if (_items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const InventoryObject('bin', 68),
                      const SizedBox(height: 12),
                      AppText(
                        'This space is empty',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      AppText(
                        _canEdit
                            ? 'Add ${UserContext.of(context).noun} here when you are ready.'
                            : 'This Space has no ${UserContext.of(context).noun} yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (_canEdit) ...[
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _uploadImage,
                              icon: const Icon(CupertinoIcons.camera),
                              label: const AppText('Scan photo'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _addItemToSpace,
                              icon: const Icon(CupertinoIcons.plus),
                              label: const AppText('Add Item'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              _buildGroupedList(),
          ],
        ),
      ),
      // Dark scrim overlay
      AnimatedOpacity(
        opacity: _fabOpen ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !_fabOpen,
          child: GestureDetector(
            onTap: () {
              setState(() => _fabOpen = false);
              _fabController.value = 0;
            },
            child: Container(
              color: AppTheme.adaptive(
                context,
                Colors.black.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Future<void> _addItemToSpace() async {
    if (!_canEdit) return;
    final api = widget.api;
    final locations = {
      _location,
      ...widget.allItems
          .map((item) => item.location.trim())
          .where((name) => name.isNotEmpty),
    };
    final result = await showModalBottomSheet<ItemEditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemEditorSheet(
        initialLocation: _location,
        availableLocations: locations.toList()..sort(),
      ),
    );
    if (result == null || !mounted || !_canEdit || widget.api != api) return;
    String feedback;
    try {
      final item = await api.addItem(item: result.add);
      _changed = true;
      feedback = 'Item added';
      if (result.threshold != null) {
        try {
          await LowStockPrefs.setThreshold(
            itemId: item.itemId,
            threshold: result.threshold,
            api: api,
          );
        } catch (_) {
          feedback = 'Item added. Open its details to set the low-stock alert.';
        }
      }
      if (mounted) await _refreshSpace();
    } catch (_) {
      feedback =
          'Could not confirm the save. Refresh this Space before trying again.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(feedback)));
    }
  }

  Future<void> _showSpaceAdd() async {
    if (!_canEdit) return;
    if (!usesNativePresentation) {
      _toggleFab();
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    final choice = await showNativeChoices(
      context,
      title: 'Add to $_location',
      rows: [
        {'id': 'Add Item', 'title': 'Add item', 'symbol': 'plus'},
        {'id': 'Scan Photo', 'title': 'Scan photo', 'symbol': 'camera'},
        {
          'id': 'Scan Barcode',
          'title': 'Scan barcode',
          'symbol': 'barcode.viewfinder',
        },
        {
          'id': 'Import Spreadsheet',
          'title': 'Import a sheet',
          'symbol': 'tablecells',
        },
        if (_hasOrderSpace)
          {'id': 'Import orders', 'title': 'Import orders', 'symbol': 'cart'},
      ],
    );
    if (mounted && choice != null) _onFabItemTap(choice);
  }

  void _toggleFab() {
    if (!_fabOpen) unawaited(HapticFeedback.lightImpact());
    setState(() => _fabOpen = !_fabOpen);
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _fabController.value = _fabOpen ? 1 : 0;
    } else if (_fabOpen) {
      _fabController.forward();
    } else {
      _fabController.reverse();
    }
  }

  Widget _buildSpeedDial() {
    final items = [
      if (_hasOrderSpace)
        const _FabItem(
          icon: Icons.receipt_long_outlined,
          label: 'Import orders',
        ),
      const _FabItem(icon: Icons.add, label: 'Add Item'),
      const _FabItem(icon: Icons.camera_alt_outlined, label: 'Scan Photo'),
      _FabItem(icon: Icons.qr_code_scanner, label: 'Scan Barcode'),
      _FabItem(icon: Icons.table_chart_outlined, label: 'Import Spreadsheet'),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Speed dial items (visible when open)
        IgnorePointer(
          ignoring: !_fabOpen,
          child: FadeTransition(
            opacity: _fabAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .06),
                end: Offset.zero,
              ).animate(_fabAnimation),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: items.map(_buildFabItemTile).toList(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        GlassFab(
          key: TutorialController.spaceDetailFabKey,
          onPressed: _toggleFab,
        ),
      ],
    );
  }

  Widget _buildFabItemTile(_FabItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 4),
      child: Material(
        color: AppTheme.adaptive(context, AppColors.surface2),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _onFabItemTap(item.label),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.adaptiveBorder(context, AppColors.border),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  color: AppTheme.foreground(context, Colors.white),
                  size: 16,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: AppText(
                    item.label,
                    style: TextStyle(
                      color: AppTheme.foreground(context, Colors.white),
                      fontSize: 14,
                      fontWeight: AppTypography.medium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onFabItemTap(String label) {
    setState(() => _fabOpen = false);
    _fabController.value = 0;
    switch (label) {
      case 'Add Item':
        unawaited(_addItemToSpace());
      case 'Scan Photo':
        unawaited(_uploadImage());
      case 'Print item labels':
        if (widget.spaceId != null) {
          Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => SpaceLabelsPage(
                api: widget.api,
                spaceId: widget.spaceId!,
                spaceName: _location,
              ),
            ),
          );
        }
      case 'Orders':
        unawaited(_openOrders());
      case 'Import orders':
        unawaited(_openOrders(importing: true));
      case 'Import Spreadsheet':
        unawaited(_importSpreadsheet());
      case 'Build Readiness':
        _openBuildReadiness();
      case 'Project Kits':
        _openProjectKits();
      case 'Scan Barcode':
        unawaited(_scanBarcode());
      case 'Share Space':
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => DraggableScrollableSheet(
            initialChildSize: 0.65,
            maxChildSize: 0.92,
            minChildSize: 0.4,
            builder: (_, _) => ShareSpaceSheet(
              spaceName: _location,
              teamId: widget.api.teamId,
              api: widget.api,
            ),
          ),
        );
      case 'Join Space':
        unawaited(_joinSpaceDialog());
      case 'Print Bin Label':
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => BinLabelSheet(
            inventoryId: widget.api.inventoryContext?.inventoryId,
            spaceName: _location,
            spaceId: widget.spaceId,
            items: _items,
          ),
        );
      case 'Members':
        unawaited(() async {
          try {
            final shares = await widget.api.getMyShares();
            dynamic match;
            for (final s in shares) {
              if ((s['share_name'] ?? '').toString().toLowerCase() ==
                  _location.toLowerCase()) {
                match = s;
                break;
              }
            }
            if (match != null && mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SpaceMembersPage(
                    shareId: match['share_id'].toString(),
                    spaceName: _location,
                    api: widget.api,
                  ),
                ),
              );
              return;
            }
          } catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: AppText('Couldn’t load space members. Try again.'),
                ),
              );
            }
            return;
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: AppText("This space isn't shared yet")),
            );
          }
        }());
    }
  }

  Widget _buildSpaceReviewPage() {
    final lowItems = _showLowQuantity
        ? _items.where(_isLowQuantity).toList()
        : const <InventoryItem>[];
    return _showLowQuantity
        ? CustomScrollView(
            key: const PageStorageKey('space-low-quantity'),
            slivers: [
              if (lowItems.isNotEmpty && _canEdit)
                SliverToBoxAdapter(
                  child: TextButton.icon(
                    onPressed: () => planRestock(context, widget.api, {
                      for (final item in lowItems)
                        item.itemId:
                            ((_thresholds[item.itemId] ?? item.quantity) +
                                    1 -
                                    item.quantity)
                                .clamp(1, 100000),
                    }),
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: const Text('Add low items to restock plan'),
                  ),
                ),
              if (lowItems.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text('No low-quantity items in this Space'),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList.separated(
                    itemCount: lowItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) => _buildItemRow(lowItems[index]),
                  ),
                ),
            ],
          )
        : ReviewQueuePage(
            embedded: true,
            key: ValueKey(_location),
            api: widget.api,
            location: _location,
            onInventoryMutated: () {
              _changed = true;
              unawaited(_refreshSpace());
            },
          );
  }

  Widget _buildReviewSelector() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('Review')),
        ButtonSegment(value: true, label: Text('Low quantity')),
      ],
      selected: {_showLowQuantity},
      onSelectionChanged: (value) =>
          setState(() => _showLowQuantity = value.single),
    ),
  );
}

class _FabItem {
  const _FabItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

class _InventoryPageState extends State<InventoryPage>
    with WidgetsBindingObserver {
  late final AccountRefresh _accountRefresh;
  late final TextEditingController _search;
  final ValueNotifier<String> _query = ValueNotifier('');
  final ValueNotifier<List<InventoryItem>> _rows = ValueNotifier(const []);
  final ValueNotifier<bool> _aiSearching = ValueNotifier(false);
  final ValueNotifier<Map<String, int>> _thresholds = ValueNotifier(const {});
  RestockPlan _restockPlan = const RestockPlan({});
  bool _restockReady = false;
  bool _restockFailed = false;

  final ValueNotifier<String> _category = ValueNotifier('All');

  bool _loading = true;
  bool _hasLoadedItems = false;
  String? _itemsOwner;
  Future<void>? _itemsLoad;
  int _itemsReadGeneration = 0;
  bool _openingLocation = false;
  String? _error;
  List<InventoryItem> _items = const [];
  List<Map<String, dynamic>> _joinedShares = [];
  String? _joinedSharesError;
  List<Map<String, dynamic>> _myShares = [];
  List<Map<String, dynamic>> _spaces = const [];
  bool _spacesError = false;

  Timer? _debounce;
  String? _lastAiExpandedFor;

  late final TextEditingController _createSpaceCtrl;
  late final TextEditingController _joinCodeCtrl;
  late final TextEditingController _renameSpaceCtrl;

  @override
  void initState() {
    super.initState();
    _accountRefresh = AccountRefresh(
      refresh: () async {
        await Future.wait([
          _loadItems(),
          _loadSpaces(),
          _loadMyShares(),
          _loadJoinedShares(),
        ]);
      },
      isActive: () =>
          mounted && (ModalRoute.of(context)?.isCurrent ?? true) && (!_loading),
    );
    WidgetsBinding.instance.addObserver(this);
    RestockPrefs.changes.addListener(_restockChanged);
    _search = TextEditingController();
    _createSpaceCtrl = TextEditingController();
    _joinCodeCtrl = TextEditingController();
    _renameSpaceCtrl = TextEditingController();

    final initial = (widget.initialQuery ?? '').trim();
    if (initial.isNotEmpty) {
      _search.text = initial;
      _query.value = initial;
    }
    unawaited(
      Future.wait([
        _loadItems(),
        _loadMyShares(),
        _loadJoinedShares(),
        _loadSpaces(),
      ]),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.openAddItem) unawaited(_addItem());
      widget.onRegisterJoinSpace?.call(() => _joinSpaceDialog(context));
      widget.onRegisterOpenAssistDestination?.call(_openAssistDestination);
    });
  }

  Future<void> _openAssistDestination(Map<String, dynamic> hint) async {
    if (!mounted) return;
    if ((hint['type'] ?? '').toString() == 'project_kit') {
      final kitId = (hint['id'] ?? '').toString().trim();
      if (kitId.isEmpty) return;
      final detail = await widget.api.getProjectKit(kitId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ProjectKitDetailPage(api: widget.api, initial: detail),
        ),
      );
      return;
    }

    final shareId = (hint['share_id'] ?? '').toString().trim();
    final spaceName = (hint['space_name'] ?? hint['name'] ?? 'Unsorted')
        .toString();
    if (shareId.isNotEmpty) {
      final owned = _myShares.where(
        (share) => (share['share_id'] ?? '').toString() == shareId,
      );
      if (owned.isNotEmpty) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SharedInventoryPage(
              shareId: shareId,
              shareName: spaceName,
              permission: 'edit',
              api: widget.api,
            ),
          ),
        );
        return;
      }
      final joined = _joinedShares.where((membership) {
        final share =
            (membership['team_shares'] as Map<String, dynamic>?) ?? const {};
        return (share['share_id'] ?? membership['share_id']).toString() ==
            shareId;
      });
      if (joined.isNotEmpty) {
        await _openSharedSpace(joined.first);
        return;
      }
    }
    await _openLocation(
      location: spaceName,
      thresholds: await LowStockPrefs.loadAll(),
      spaceId: hint['space_id']?.toString(),
    );
  }

  Future<void> _leaveJoinedSpace({
    required String shareId,
    required String name,
  }) async {
    final confirmed = await showDialog<bool>(
      useRootNavigator: false,
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Leave Space?'),
        content: AppText(
          'You will lose access to “$name”. The owner’s Space and items will not be changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: AppText(
              'Leave Space',
              style: TextStyle(
                color: AppTheme.foreground(context, AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.leaveShare(shareId: shareId);
      await _loadJoinedShares();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText('Left “$name”')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasLoadedItems && !_loading && _itemsLoad == null) {
      unawaited(
        Future.wait([
          _loadItems(),
          _loadMyShares(),
          _loadJoinedShares(),
          _loadSpaces(),
        ]),
      );
    }
  }

  Map<String, List<InventoryItem>> _groupByLocation(List<InventoryItem> items) {
    final groups = <String, List<InventoryItem>>{};
    for (final it in items) {
      final loc = it.location.trim().isEmpty ? 'Unsorted' : it.location.trim();
      (groups[loc] ??= <InventoryItem>[]).add(it);
    }
    return groups;
  }

  Future<void> _openLocation({
    required String location,
    required Map<String, int> thresholds,
    String? spaceId,
  }) async {
    if (!mounted || _openingLocation) return;
    _openingLocation = true;
    final owner = Supabase.instance.client.auth.currentUser?.id;
    try {
      // Registration makes navigation available before the cold inventory read
      // finishes. Never snapshot that uninitialized list into a Space route.
      if (_itemsLoad != null ||
          !_hasLoadedItems ||
          _itemsOwner != owner ||
          _error != null) {
        await _loadItems();
      }
      if (!mounted || Supabase.instance.client.auth.currentUser?.id != owner) {
        return;
      }
      if (_error != null || !_hasLoadedItems || _itemsOwner != owner) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Could not load this Space. Please try again.'),
          ),
        );
        return;
      }
      await _showLocation(
        location: location,
        thresholds: thresholds,
        spaceId: spaceId,
      );
    } finally {
      _openingLocation = false;
    }
  }

  Future<void> _showLocation({
    required String location,
    required Map<String, int> thresholds,
    String? spaceId,
  }) async {
    if (!mounted) return;
    final loc = location.trim().isEmpty ? 'Unsorted' : location.trim();

    // If this space has an active share owned by the current user, open the
    // full workspace view instead of the simple location detail view.
    Map<String, dynamic>? matchedShare;
    for (final s in _myShares) {
      if ((s['share_name'] ?? '').toString().trim().toLowerCase() ==
          loc.toLowerCase()) {
        matchedShare = s;
        break;
      }
    }
    if (matchedShare != null && spaceId == null) {
      final shareId = (matchedShare['share_id'] ?? '').toString();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SharedInventoryPage(
            shareId: shareId,
            shareName: loc,
            permission: 'edit',
            api: widget.api,
          ),
        ),
      );
      await _loadItems();
      return;
    }

    final String? resolvedSpaceId =
        spaceId ??
        ((loc == 'Unsorted')
            ? null
            : (_spaces.firstWhere(
                    (s) =>
                        (s['name'] as String? ?? '').toLowerCase() ==
                        loc.toLowerCase(),
                    orElse: () => const <String, dynamic>{},
                  )['id']
                  as String?));
    // A Home Space opens its complete inventory, independent of Find's filter.
    final source = spaceId == null ? _baseItemsForSelectedCategory() : _items;
    final items = source.where((it) => it.spaceId == resolvedSpaceId).toList();

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LocationItemsPage(
          api: widget.api,
          location: loc,
          items: items,
          thresholds: thresholds,
          allItems: _items,
          spaceId: resolvedSpaceId,
          readOnly: !widget.api.canEdit,
        ),
      ),
    );
    if (changed == true) {
      await _loadItems();
    }
  }

  Future<void> _openSharedSpace(Map<String, dynamic> share) async {
    final ts = (share['team_shares'] as Map<String, dynamic>?) ?? {};
    final shareId = (ts['share_id'] ?? share['share_id']) as String?;
    final shareName = (ts['share_name'] ?? 'Shared Space') as String;
    final permission = (ts['permission'] ?? 'view') as String;
    if (shareId == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SharedInventoryPage(
          shareId: shareId,
          shareName: shareName,
          permission: permission,
          api: widget.api,
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant InventoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadItems();
      unawaited(_loadSpaces());
    }
  }

  @override
  void dispose() {
    _accountRefresh.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _search.dispose();
    _createSpaceCtrl.dispose();
    _joinCodeCtrl.dispose();
    _renameSpaceCtrl.dispose();
    _query.dispose();
    _rows.dispose();
    _aiSearching.dispose();
    RestockPrefs.changes.removeListener(_restockChanged);
    _thresholds.dispose();
    _category.dispose();
    super.dispose();
  }

  List<InventoryItem> _baseItemsForSelectedCategory() {
    final selected = _category.value;
    if (selected == 'All') return _items;
    final target = selected.trim().toLowerCase();
    return _items
        .where((it) => it.category.trim().toLowerCase() == target)
        .toList();
  }

  int _lowStockCount() => _items
      .where((i) => _restockPlan.needsBuying(i.itemId, i.quantity))
      .length;
  int _onOrderCount() =>
      _items.where((i) => _restockPlan.onOrder(i.itemId)).length;
  void _restockChanged() => unawaited(_refreshRestock());
  Future<void> _refreshRestock() async {
    final account = RestockPrefs.accountKey;
    try {
      final plan = await RestockPrefs.load();
      if (!mounted || account != RestockPrefs.accountKey) return;
      setState(() {
        _restockPlan = plan;
        _restockReady = true;
        _restockFailed = false;
      });
      _thresholds.value = plan.thresholds;
      unawaited(
        LowStockNotifications.evaluate(
          api: widget.api,
          _items
              .map(
                (item) => LowStockCandidate(
                  itemId: item.itemId,
                  name: item.name,
                  quantity: item.quantity,
                  threshold: plan.thresholds[item.itemId] ?? -1,
                  spaceName: item.location,
                ),
              )
              .toList(),
        ).catchError((Object error) {
          if (!mounted || account != RestockPrefs.accountKey) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              // A long error at accessibility text sizes must not be pushed
              // above the inventory action button and off the screen.
              behavior: SnackBarBehavior.fixed,
              content: AppText(
                'Could not refresh restock notifications. Your purchase plan is saved.',
              ),
            ),
          );
        }),
      );
    } catch (_) {
      if (!mounted || account != RestockPrefs.accountKey) return;
      setState(() {
        _restockReady = false;
        _restockFailed = true;
      });
    }
  }

  Future<void> _openRestock() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ShoppingListPage(api: widget.api)),
    );
    if (mounted) await _loadItems();
  }

  Future<void> _loadItems() {
    final running = _itemsLoad;
    if (running != null) return running;
    late final Future<void> request;
    request = _fetchItems().whenComplete(() {
      if (identical(_itemsLoad, request)) _itemsLoad = null;
    });
    _itemsLoad = request;
    return request;
  }

  Future<void> _fetchItems() async {
    if (!mounted) return;
    final generation = ++_itemsReadGeneration;
    final owner = Supabase.instance.client.auth.currentUser?.id;
    bool current() =>
        mounted &&
        generation == _itemsReadGeneration &&
        Supabase.instance.client.auth.currentUser?.id == owner;
    final t0 = DateTime.now().millisecondsSinceEpoch;
    debugPrint(
      '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems start',
    );
    setState(() {
      _loading = !_hasLoadedItems;
      _error = null;
    });

    try {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] calling searchItems...',
      );
      final result = await widget.api
          .searchItems(query: '')
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () =>
                throw TimeoutException('searchItems timed out after 20s'),
          );
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] searchItems returned ${result.items.length} items (${DateTime.now().millisecondsSinceEpoch - t0}ms)',
      );
      if (!current()) {
        return;
      }
      setState(() {
        _items = result.items;
        _hasLoadedItems = true;
        _itemsOwner = owner;
      });
      await _refreshRestock();
      if (!current()) {
        return;
      }
      _applyLocalSearch(_query.value);
    } on SessionExpiredException {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems: SessionExpiredException',
      );
      if (!current()) return;
      setState(() => _error = 'Session expired. Please sign in again.');
    } on TimeoutException catch (e) {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems: TimeoutException: $e',
      );
      if (!current()) return;
      setState(() => _error = 'connection');
    } on dio.DioException catch (e) {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems: DioException: ${e.response?.statusCode}',
      );
      if (!current()) return;
      if ([401, 403, 404, 410].contains(e.response?.statusCode)) {
        setState(() {
          _items = [];
          _spaces = [];
          _error = 'This inventory is no longer available.';
        });
        _rows.value = const [];
        return;
      }
      if (e.response?.statusCode == 429) {
        setState(
          () =>
              _error = 'Too many requests. Please wait a moment and try again.',
        );
        return;
      }
      setState(() => _error = 'connection');
    } catch (e) {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems: catch: $e',
      );
      if (!current()) return;
      setState(() => _error = 'connection');
    } finally {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadItems finally (total ${DateTime.now().millisecondsSinceEpoch - t0}ms)',
      );
      if (current()) setState(() => _loading = false);
    }
  }

  Future<bool> _loadSpaces() async {
    try {
      final spaces = await widget.api.listSpaces().timeout(
        const Duration(seconds: 90),
        onTimeout: () => throw TimeoutException('listSpaces timed out'),
      );
      if (mounted) {
        setState(() {
          _spaces = spaces;
          _spacesError = false;
        });
      }
      return true;
    } catch (e) {
      debugPrint('[Inventory] _loadSpaces error: $e');
      if (mounted) setState(() => _spacesError = true);
      return false;
    }
  }

  Future<void> _loadJoinedShares() async {
    if (widget.api.inventoryContext != null) return;
    if (!mounted) return;
    debugPrint(
      '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadJoinedShares start',
    );
    setState(() => _joinedSharesError = null);
    try {
      final shares = await widget.api.getJoinedShares();
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadJoinedShares returned ${shares.length} shares',
      );
      if (!mounted) return;
      final cast = shares.cast<Map<String, dynamic>>();
      setState(() => _joinedShares = cast);
    } catch (e) {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadJoinedShares error: ${describeError(e).$1}',
      );
      if (mounted) setState(() => _joinedSharesError = describeError(e).$1);
    }
  }

  Future<void> _loadMyShares() async {
    if (widget.api.inventoryContext != null &&
        !widget.api.inventoryContext!.isPersonal) {
      return;
    }
    debugPrint(
      '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadMyShares start',
    );
    try {
      final shares = await widget.api.getMyShares();
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadMyShares returned ${shares.length} shares',
      );
      if (!mounted) return;
      setState(() => _myShares = shares.cast<Map<String, dynamic>>());
    } catch (e) {
      debugPrint(
        '[Inventory][${DateTime.now().millisecondsSinceEpoch}] _loadMyShares error: $e',
      );
    }
  }

  List<InventoryItem> _smartLocalSearch(
    String rawQuery, {
    List<String> extraTerms = const [],
  }) {
    final base = _baseItemsForSelectedCategory();
    final q = rawQuery.trim();
    if (q.isEmpty) return base;

    final scored = <({InventoryItem item, int score})>[];
    for (final it in base) {
      var score = it.searchScore(q);
      if (score == 0) {
        for (final alternative in extraTerms) {
          final candidate = it.searchScore(alternative);
          if (candidate > 0) score = 1;
        }
      }
      if (score > 0) scored.add((item: it, score: score));
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.item.createdAt.compareTo(a.item.createdAt);
    });
    return scored.map((e) => e.item).toList();
  }

  Future<List<String>> _expandQueryWithAi(String query) async {
    final msg =
        'Expand this inventory search query into up to 8 related search terms (synonyms, categories, related items). '
        'Return ONLY JSON like {"terms":["term1","term2"]}. Query: "$query"';

    final out = await widget.api.aiCommand(message: msg);
    final text = out.assistantMessage.trim();
    if (text.isEmpty) return const [];

    try {
      final start = text.indexOf('{');
      final end = text.lastIndexOf('}');
      if (start != -1 && end != -1 && end > start) {
        final jsonStr = text.substring(start, end + 1);
        final obj = (json.decode(jsonStr) as Map).cast<String, dynamic>();
        final terms = obj['terms'];
        if (terms is List) {
          return terms
              .map((e) => e.toString())
              .where((t) => t.trim().isNotEmpty)
              .take(8)
              .toList();
        }
      }
    } catch (_) {
      // fall through
    }

    return text
        .replaceAll(RegExp(r'[^a-zA-Z0-9,\n\s-]'), '')
        .split(RegExp(r'[,\n]'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .take(8)
        .toList();
  }

  void _applyLocalSearch(String v) {
    final q = v.trim();
    _query.value = q;
    _aiSearching.value = false;
    _rows.value = _smartLocalSearch(q);

    _debounce?.cancel();
    if (q.isEmpty) {
      _lastAiExpandedFor = null;
      return;
    }

    if (_rows.value.length >= 4) return;
    if (_lastAiExpandedFor == q) return;

    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final active = _query.value;
      if (active != q || active.isEmpty) return;
      if (_rows.value.length >= 4) return;

      _aiSearching.value = true;
      try {
        final terms = await _expandQueryWithAi(active);
        if (!mounted) return;
        if (_query.value != active) return;
        _lastAiExpandedFor = active;
        _rows.value = _smartLocalSearch(active, extraTerms: terms);
      } on dio.DioException {
        // ignore; keep local results
      } catch (_) {
        // ignore; keep local results
      } finally {
        if (mounted && _query.value == active) _aiSearching.value = false;
      }
    });
  }

  Future<void> _addItem() async {
    if (!widget.api.canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('You have view-only access to this inventory.'),
        ),
      );
      return;
    }
    final created = await showModalBottomSheet<ItemEditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => ItemEditorSheet(
        visit: widget.visit,
        availableLocations: {
          ..._items.map(
            (i) => i.location.trim().isEmpty ? 'Unsorted' : i.location.trim(),
          ),
          ..._myShares
              .map((s) => (s['share_name'] ?? '').toString().trim())
              .where((n) => n.isNotEmpty),
        }.toList()..sort(),
      ),
    );
    if (created == null) return;

    try {
      final out = await widget.api.addItem(item: created.add);
      await LowStockPrefs.setThreshold(
        itemId: out.itemId,
        threshold: created.threshold,
        api: widget.api,
      );
      final next = Map<String, int>.from(_thresholds.value);
      if (created.threshold == null || created.threshold! <= 0) {
        next.remove(out.itemId);
      } else {
        next[out.itemId] = created.threshold!;
      }
      _thresholds.value = next;
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: AppText('Item added')));
      await _loadItems();
    } on dio.DioException catch (e) {
      if (!mounted) return;
      debugPrint(
        'FINDEZ addItem error: ${e.response?.statusCode} | ${e.response?.data} | ${e.message}',
      );
      if (e.response?.statusCode == 429) {
        if (!ProStatus.isPro) {
          final detail = e.response?.data?['detail'];
          final message = detail is Map
              ? detail['message'] as String?
              : 'You\'ve reached your free limit.';
          showUpgradeSheet(
            context,
            widget.api,
            reason: message ?? 'You\'ve reached your free limit.',
          );
        } else {
          debugPrint('FINDEZ: Pro user got 429 — backend bug');
          unawaited(ProStatus.refresh(widget.api));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AppText('Something went wrong. Please try again.'),
            ),
          );
        }
        return;
      }
      if (e.response?.statusCode == 403 &&
          widget.api.inventoryContext != null &&
          describeError(e).$2 != ErrorKind.planLimit) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText(describeError(e).$1)));
        return;
      }
      if (e.response?.statusCode == 403) {
        // Legacy unscoped item-limit behavior.
        if (!ProStatus.isPro) {
          showUpgradeSheet(
            context,
            widget.api,
            reason: 'You\'ve reached the free item limit.',
          );
        } else {
          debugPrint('FINDEZ: Pro user got 403 — backend bug');
          unawaited(ProStatus.refresh(widget.api));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AppText('Something went wrong. Please try again.'),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Connection issue. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _editItem(InventoryItem item) async {
    await showItemDetailSheet(
      context,
      item: item,
      api: widget.api,
      permission: widget.api.canEdit ? 'edit' : 'view',
      spaceName: item.location,
      initialThreshold: _thresholds.value[item.itemId],
    );
    if (mounted) await _loadItems();
  }

  Future<void> _deleteItem(InventoryItem item) async {
    if (!widget.api.canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('You have view-only access to this inventory.'),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      useRootNavigator: false,
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Delete item?'),
        content: AppText(item.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await widget.api.deleteItem(itemId: item.itemId);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: AppText('Deleted')));
      await _loadItems();
    } on dio.DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      if (status == 429) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Connection issue. Please try again.'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Connection issue. Please try again.'),
          ),
        );
      }
    }
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.wifi_off_outlined,
            color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
            size: 48,
          ),
          const SizedBox(height: 16),
          AppText(
            'Could not load inventory',
            style: TextStyle(
              color: AppTheme.foreground(context, Colors.white),
              fontSize: 16,
              fontWeight: AppTypography.medium,
            ),
          ),
          const SizedBox(height: 8),
          AppText(
            'Pull down to retry',
            style: TextStyle(
              color: AppTheme.foreground(context, Color(0x73FFFFFF)),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _loadItems,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0xFF171717)),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppTheme.adaptiveBorder(
                    context,
                    const Color(0x14FFFFFF),
                  ),
                ),
              ),
              child: AppText(
                'Retry',
                style: TextStyle(
                  color: AppTheme.foreground(context, Colors.white),
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpacesGrid(Map<String, int> thresholds) {
    final groups = _groupByLocation(_baseItemsForSelectedCategory());
    // Keep the approved default card height, but let accessibility text grow it.
    final minimumCardHeight = (MediaQuery.sizeOf(context).width - 64) / 3.35;
    final allSpaces = [..._spaces]
      ..sort(
        (a, b) => (a['name'] as String).toLowerCase().compareTo(
          (b['name'] as String).toLowerCase(),
        ),
      );
    return CustomScrollView(
      slivers: [
        if (allSpaces.isEmpty)
          SliverToBoxAdapter(
            child: _spacesError
                ? GestureDetector(
                    onTap: () => unawaited(_loadSpaces()),
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.adaptive(context, AppColors.surface),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.adaptiveBorder(
                            context,
                            AppColors.border,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wifi_off_outlined,
                            color: AppTheme.foreground(
                              context,
                              Color(0x73FFFFFF),
                            ),
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: AppText(
                              'Could not load spaces. Tap to retry.',
                              style: TextStyle(
                                color: AppTheme.foreground(
                                  context,
                                  Color(0x73FFFFFF),
                                ),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(context, AppColors.surface),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          AppColors.border,
                        ),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_box_outlined,
                          color: AppTheme.foreground(
                            context,
                            Color(0xFFF2F2F7),
                          ),
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: AppText(
                            'Create your first space to start organizing your inventory.',
                            style: TextStyle(
                              color: AppTheme.foreground(
                                context,
                                Colors.white70,
                              ),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 132),
          sliver: SliverList.separated(
            itemCount: allSpaces.length + (widget.api.canEdit ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == allSpaces.length) {
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _createSpace(context);
                  },
                  child: Container(
                    constraints: BoxConstraints(minHeight: minimumCardHeight),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: AppTheme.adaptive(context, AppColors.surface),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          AppColors.border,
                        ),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppTheme.foreground(
                            context,
                            Color(0xFFF2F2F7),
                          ),
                          size: 28,
                        ),
                        SizedBox(height: 10),
                        AppText(
                          'New Space',
                          style: TextStyle(
                            color: AppTheme.foreground(context, Colors.white),
                            fontSize: 14,
                            fontWeight: AppTypography.regular,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final space = allSpaces[index];
              final loc = space['name'] as String;
              final spaceId = space['id'] as String;
              final items = groups[loc] ?? const <InventoryItem>[];
              final lowStock = items
                  .where(
                    (it) => _restockPlan.needsBuying(it.itemId, it.quantity),
                  )
                  .length;
              final onOrder = items
                  .where((it) => _restockPlan.onOrder(it.itemId))
                  .length;
              return GestureDetector(
                key: index == 0 ? TutorialController.firstSpaceCardKey : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  unawaited(
                    _openLocation(location: loc, thresholds: thresholds),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: AppTheme.adaptive(context, AppColors.surface),
                        border: Border.all(
                          color: AppTheme.adaptiveBorder(
                            context,
                            AppColors.border,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 1,
                              color: AppTheme.border(context),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: minimumCardHeight - 24,
                              ),
                              child: Row(
                                children: [
                                  SpaceIconButton(
                                    key: ValueKey('space-icon-button-$spaceId'),
                                    spaceId: spaceId,
                                    spaceName: loc,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppText(
                                          loc,
                                          style: TextStyle(
                                            color: AppTheme.foreground(
                                              context,
                                              Colors.white,
                                            ),
                                            fontSize: 16,
                                            height: 1.2,
                                            fontWeight: AppTypography.medium,
                                            letterSpacing: 0,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 5),
                                        Wrap(
                                          children: [
                                            AppText(
                                              '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                                              style: TextStyle(
                                                color: AppTheme.foreground(
                                                  context,
                                                  Colors.white,
                                                ),
                                                fontSize: 12,
                                                fontWeight:
                                                    AppTypography.regular,
                                              ),
                                            ),
                                            if (onOrder > 0)
                                              AppText(
                                                '  |  $onOrder on order',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      RestockStatusColors.onOrder(
                                                        context,
                                                      ),
                                                ),
                                              ),
                                            if (lowStock > 0) ...[
                                              AppText(
                                                '  ·  ',
                                                style: TextStyle(
                                                  color: AppTheme.foreground(
                                                    context,
                                                    Color(0x40FFFFFF),
                                                  ),
                                                ),
                                              ),
                                              AppText(
                                                '$lowStock to buy',
                                                style: TextStyle(
                                                  color:
                                                      RestockStatusColors.toBuy(
                                                        context,
                                                      ),
                                                  fontSize: 12,
                                                  fontWeight:
                                                      AppTypography.regular,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (widget.api.canEdit &&
                                      (widget.api.inventoryContext == null ||
                                          widget
                                              .api
                                              .inventoryContext!
                                              .isPersonal))
                                    IconButton(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (_) =>
                                              DraggableScrollableSheet(
                                                initialChildSize: 0.65,
                                                maxChildSize: 0.92,
                                                minChildSize: 0.4,
                                                builder: (_, _) =>
                                                    ShareSpaceSheet(
                                                      spaceName: loc,
                                                      api: widget.api,
                                                    ),
                                              ),
                                        );
                                      },
                                      tooltip: 'Share space',
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints:
                                          const BoxConstraints.tightFor(
                                            width: 32,
                                            height: 32,
                                          ),
                                      icon: Icon(
                                        Icons.person_add_alt_1_rounded,
                                        color: AppTheme.foreground(
                                          context,
                                          Color(0x99FFFFFF),
                                        ),
                                        size: 18,
                                      ),
                                    ),
                                  if (widget.api.canEdit)
                                    IconButton(
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        _showSpaceMenu(context, loc, spaceId);
                                      },
                                      tooltip: 'Space options',
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints:
                                          const BoxConstraints.tightFor(
                                            width: 32,
                                            height: 32,
                                          ),
                                      icon: Icon(
                                        Icons.more_horiz,
                                        color: AppTheme.foreground(
                                          context,
                                          Color(0x60FFFFFF),
                                        ),
                                        size: 19,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_joinedSharesError != null && _joinedShares.isEmpty)
          SliverToBoxAdapter(
            child: GestureDetector(
              onTap: () => unawaited(_loadJoinedShares()),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.adaptive(context, AppColors.surface),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.adaptiveBorder(context, AppColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.refresh,
                      color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppText(
                        "Couldn't load joined spaces — tap to retry",
                        style: TextStyle(
                          color: AppTheme.foreground(
                            context,
                            Colors.white.withValues(alpha: 0.35),
                          ),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_joinedShares.isNotEmpty) ...<Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: AppText(
                'JOINED SPACES',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: AppTypography.regular,
                  color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate((context, i) {
              final share = _joinedShares[i];
              final ts = (share['team_shares'] as Map<String, dynamic>?) ?? {};
              final name = (ts['share_name'] ?? 'Shared Space') as String;
              final permission = (ts['permission'] ?? 'view') as String;
              final shareId = (ts['share_id'] ?? share['share_id']).toString();
              return GestureDetector(
                onTap: () => unawaited(_openSharedSpace(share)),
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.adaptive(context, AppColors.surface),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.adaptiveBorder(
                              context,
                              AppColors.border,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            SpaceIconButton(
                              key: ValueKey('share-icon-button-$shareId'),
                              namespace: 'share',
                              spaceId: shareId == 'null' ? '' : shareId,
                              spaceName: name,
                              fallbackIcon:
                                  CupertinoIcons.folder_badge_person_crop,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    name,
                                    style: TextStyle(
                                      color: AppTheme.foreground(
                                        context,
                                        Colors.white,
                                      ),
                                      fontSize: 16,
                                      fontWeight: AppTypography.medium,
                                      letterSpacing: 0,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  AppText(
                                    permission == 'edit'
                                        ? 'Can edit'
                                        : 'View only',
                                    style: TextStyle(
                                      color: AppTheme.foreground(
                                        context,
                                        Color(0x73FFFFFF),
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppMenuButton(
                              label: 'Space options',
                              onSelected: (value) {
                                if (value == 'share') {
                                  showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => SizedBox(
                                      height:
                                          MediaQuery.sizeOf(context).height *
                                          .72,
                                      child: ShareSpaceSheet(
                                        spaceName: name,
                                        shareId: shareId,
                                        api: widget.api,
                                      ),
                                    ),
                                  );
                                }
                                if (value == 'leave') {
                                  unawaited(
                                    _leaveJoinedSpace(
                                      shareId: shareId,
                                      name: name,
                                    ),
                                  );
                                }
                              },
                              items: const [
                                AppMenuItem(
                                  'share',
                                  'Share invitation link',
                                  'square.and.arrow.up',
                                ),
                                AppMenuItem(
                                  'leave',
                                  'Leave Space',
                                  'rectangle.portrait.and.arrow.right',
                                  destructive: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 52,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.adaptive(
                              context,
                              AppColors.surface2,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: AppText(
                            'Shared',
                            style: TextStyle(
                              color: AppTheme.foreground(
                                context,
                                AppColors.muted,
                              ),
                              fontSize: 9,
                              fontWeight: AppTypography.regular,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }, childCount: _joinedShares.length),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ],
    );
  }

  Future<void> _createSpace(BuildContext context) async {
    _createSpaceCtrl.clear();
    final name = await showDialog<String>(
      useRootNavigator: false,
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface2(context),
        title: AppText(
          'New Space',
          style: TextStyle(color: AppTheme.foreground(context, Colors.white)),
        ),
        content: TextField(
          controller: _createSpaceCtrl,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          style: AppTypography.bodyStyleOf(
            context,
            TextStyle(color: AppTheme.foreground(context, Colors.white)),
          ),
          decoration: InputDecoration(
            hintText: 'Space name',
            hintStyle: AppTypography.bodyStyleOf(
              context,
              TextStyle(color: AppTheme.foreground(context, Color(0x4DFFFFFF))),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, _createSpaceCtrl.text.trim()),
            child: const AppText('Create'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    if (!mounted || !context.mounted) return;
    try {
      await widget.api.createSpace(name: name);
    } on dio.DioException catch (e) {
      if (!mounted || !context.mounted) return;
      final status = e.response?.statusCode;
      if (status == 402 ||
          (status == 403 &&
              (widget.api.inventoryContext == null ||
                  describeError(e).$2 == ErrorKind.planLimit))) {
        if (!ProStatus.isPro) {
          showUpgradeSheet(
            context,
            widget.api,
            reason: 'You\'ve reached the free space limit.',
          );
        } else {
          unawaited(ProStatus.refresh(widget.api));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AppText('Something went wrong. Please try again.'),
            ),
          );
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Couldn’t create the space. Try again.'),
        ),
      );
      return;
    }
    await _loadSpaces();
    if (!mounted) return;
    await _openLocation(location: name, thresholds: _thresholds.value);
  }

  Future<void> _joinSpaceDialog(BuildContext context) async {
    _joinCodeCtrl.clear();
    String? error;
    await showDialog(
      useRootNavigator: false,
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (_, setDlgState) => Dialog(
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.adaptive(context, AppColors.surface2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.adaptiveBorder(context, AppColors.border),
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Join a Space',
                      style: TextStyle(
                        color: AppTheme.foreground(context, Colors.white),
                        fontSize: 17,
                        fontWeight: AppTypography.medium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _joinCodeCtrl,
                      autofocus: true,
                      maxLength: 6,
                      textCapitalization: TextCapitalization.characters,
                      style: AppTypography.bodyStyleOf(
                        context,
                        TextStyle(
                          color: AppTheme.foreground(context, Colors.white),
                          fontSize: 20,
                          letterSpacing: 0,
                        ),
                      ),
                      decoration: InputDecoration(
                        hintText: '6-character code',
                        hintStyle: AppTypography.bodyStyleOf(
                          context,
                          TextStyle(
                            color: AppTheme.foreground(
                              context,
                              Color(0x4DFFFFFF),
                            ),
                          ),
                        ),
                        counterStyle: AppTypography.bodyStyleOf(
                          context,
                          TextStyle(
                            color: AppTheme.foreground(
                              context,
                              Color(0x4DFFFFFF),
                            ),
                          ),
                        ),
                        filled: true,
                        fillColor: AppTheme.adaptive(
                          context,
                          AppColors.surface,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          borderSide: BorderSide(
                            color: AppTheme.adaptiveBorder(
                              context,
                              AppColors.border,
                            ),
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          borderSide: BorderSide(
                            color: AppTheme.adaptiveBorder(
                              context,
                              AppColors.border,
                            ),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          borderSide: BorderSide(
                            color: AppTheme.adaptive(
                              context,
                              Color(0xFFF2F2F7),
                            ),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 6),
                      AppText(
                        error!,
                        style: TextStyle(
                          color: AppTheme.foreground(
                            context,
                            Color(0xFFFF453A),
                          ),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(dlgCtx),
                          child: AppText(
                            'Cancel',
                            style: TextStyle(
                              color: AppTheme.foreground(
                                context,
                                Colors.white.withValues(alpha: 0.50),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () async {
                            final code = _joinCodeCtrl.text
                                .trim()
                                .toUpperCase();
                            if (code.length != 6) {
                              setDlgState(
                                () => error = 'Enter a 6-character code.',
                              );
                              return;
                            }
                            try {
                              await widget.api.joinShare(code);
                              if (dlgCtx.mounted) Navigator.pop(dlgCtx);
                              if (mounted) {
                                await _loadItems();
                                if (!mounted || !context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: AppText(
                                      'Joined! Check Joined Spaces to view.',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              setDlgState(
                                () => error = 'Invalid code or already joined.',
                              );
                            }
                          },
                          child: const AppText('Join'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSpaceMenu(
    BuildContext context,
    String loc,
    String spaceId,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: AppTheme.adaptive(context, Color(0xFF1C1C1E)),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.edit_outlined,
                  color: AppTheme.foreground(context, Colors.white),
                ),
                title: AppText(
                  'Rename',
                  style: TextStyle(
                    color: AppTheme.foreground(context, Colors.white),
                  ),
                ),
                onTap: () => Navigator.pop(context, 'rename'),
              ),
              if (widget.api.canDeleteSpace)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: AppTheme.foreground(context, Color(0xFFFF453A)),
                  ),
                  title: AppText(
                    'Delete Space',
                    style: TextStyle(
                      color: AppTheme.foreground(context, Color(0xFFFF453A)),
                    ),
                  ),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || !context.mounted) return;
    if (action == 'rename') {
      await _renameSpace(context, loc, spaceId);
    } else if (action == 'delete') {
      await _deleteSpace(context, loc, spaceId);
    }
  }

  Future<void> _renameSpace(
    BuildContext context,
    String oldName,
    String spaceId,
  ) async {
    _renameSpaceCtrl.text = oldName;
    final newName = await showDialog<String>(
      useRootNavigator: false,
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface2(context),
        title: AppText(
          'Rename Space',
          style: TextStyle(color: AppTheme.foreground(context, Colors.white)),
        ),
        content: TextField(
          controller: _renameSpaceCtrl,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          style: AppTypography.bodyStyleOf(
            context,
            TextStyle(color: AppTheme.foreground(context, Colors.white)),
          ),
          decoration: InputDecoration(
            hintStyle: AppTypography.bodyStyleOf(
              context,
              TextStyle(color: AppTheme.foreground(context, Color(0x4DFFFFFF))),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, _renameSpaceCtrl.text.trim()),
            child: const AppText('Save'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == oldName) return;
    if (!mounted || !context.mounted) return;
    try {
      await widget.api.renameSpace(spaceId: spaceId, name: newName);
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Couldn’t rename the space. Try again.'),
          ),
        );
      }
      return;
    }
    if (mounted) {
      final spacesOk = await _loadSpaces();
      await _loadItems();
      if (!spacesOk && mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const AppText(
              'Space renamed, but the view couldn’t refresh.',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () {
                unawaited(_loadSpaces());
                unawaited(_loadItems());
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteSpace(
    BuildContext context,
    String loc,
    String spaceId,
  ) async {
    if (!widget.api.canDeleteSpace) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText(
            'Only inventory owners and admins can delete a Space.',
          ),
        ),
      );
      return;
    }
    final owner = Supabase.instance.client.auth.currentUser?.id;
    final changed = await confirmResourceRemoval(
      context,
      widget.api,
      kind: 'space',
      id: spaceId,
      name: loc,
    );
    if (!changed ||
        !mounted ||
        Supabase.instance.client.auth.currentUser?.id != owner) {
      return;
    }
    _itemsReadGeneration++;
    _itemsLoad = null;
    InventoryCache.removeSpace(spaceId, contextKey: widget.api.cacheKey);
    widget.onSpaceDeleted?.call(spaceId);
    if (mounted) {
      await _loadSpaces();
      await _loadItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    final restockColor = !_restockReady
        ? AppTheme.textSecondary(context)
        : _lowStockCount() > 0
        ? RestockStatusColors.toBuy(context)
        : RestockStatusColors.onOrder(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              title: AppText(
                'My Inventory',
                style: TextStyle(
                  color: AppTheme.foreground(context, Colors.white),
                  fontSize: 20,
                  fontWeight: AppTypography.medium,
                  letterSpacing: 0,
                ),
              ),
              actions: [
                IconButton(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        color: AppTheme.foreground(context, Colors.white70),
                        size: 22,
                      ),
                      if (_lowStockCount() > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: AppTheme.action,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: AppText(
                                '${_lowStockCount() > 9 ? '9+' : _lowStockCount()}',
                                style: TextStyle(
                                  color: AppTheme.onAction,
                                  fontSize: 9,
                                  fontWeight: AppTypography.regular,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  tooltip: 'Restock planner',
                  onPressed: _openRestock,
                ),
                AppMenuButton(
                  label: 'Inventory options',
                  onSelected: (value) {
                    if (value == 'labels') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SpaceLabelsPage(
                            api: widget.api,
                            spaceName: 'Inventory',
                          ),
                        ),
                      );
                    } else if (value == 'checkout') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CheckoutPage(api: widget.api),
                        ),
                      );
                    } else if (value == 'join') {
                      _joinSpaceDialog(context);
                    } else if (value == 'refresh') {
                      _loadItems();
                    }
                  },
                  items: const [
                    AppMenuItem('labels', 'Print labels', 'printer'),
                    AppMenuItem(
                      'checkout',
                      'Check-Out Tracker',
                      'arrow.left.arrow.right',
                    ),
                    AppMenuItem('join', 'Join Space', 'person.badge.plus'),
                    AppMenuItem('refresh', 'Refresh', 'arrow.clockwise'),
                  ],
                ),
                AccountButton(api: widget.api),
              ],
            )
          : null,
      body: Container(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.5,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: TutorialController.inventorySearchKey,
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onChanged: _applyLocalSearch,
                          onSubmitted: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          decoration: const InputDecoration(
                            hintText: 'Search inventory',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          style: AppTypography.bodyStyleOf(context),
                        ),
                        const SizedBox(height: 12),
                        if (_restockFailed ||
                            _lowStockCount() > 0 ||
                            _onOrderCount() > 0)
                          GestureDetector(
                            onTap: _openRestock,
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(0, 0, 0, 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: restockColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: restockColor.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _restockReady &&
                                            _lowStockCount() == 0 &&
                                            _onOrderCount() > 0
                                        ? Icons.local_shipping_outlined
                                        : Icons.shopping_cart_outlined,
                                    color: restockColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: !_restockReady
                                        ? const AppText(
                                            'Restock planner could not refresh. Tap to retry.',
                                            style: TextStyle(fontSize: 13),
                                          )
                                        : RestockSummary(
                                            toBuy: _lowStockCount(),
                                            onOrder: _onOrderCount(),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: AppTypography.regular,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: restockColor,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _loading && _items.isEmpty
                      ? const ContentLoading(label: 'Loading inventory...')
                      : (_error != null && _items.isEmpty)
                      ? _buildErrorState()
                      : ValueListenableBuilder<Map<String, int>>(
                          valueListenable: _thresholds,
                          builder: (context, thresholds, _) {
                            return ValueListenableBuilder<String>(
                              valueListenable: _query,
                              builder: (context, q, _) {
                                final query = q.trim();
                                if (query.isEmpty) {
                                  return _buildSpacesGrid(thresholds);
                                }

                                return ValueListenableBuilder<bool>(
                                  valueListenable: _aiSearching,
                                  builder: (context, searching, _) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (searching)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              10,
                                              6,
                                              10,
                                              10,
                                            ),
                                            child: AppText(
                                              'Searching…',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: AppTheme.adaptive(
                                                      context,
                                                      Colors.white.withValues(
                                                        alpha: 0.55,
                                                      ),
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        Expanded(
                                          child:
                                              ValueListenableBuilder<
                                                List<InventoryItem>
                                              >(
                                                valueListenable: _rows,
                                                builder: (context, rows, _) {
                                                  if (rows.isEmpty) {
                                                    return Center(
                                                      child: AppText(
                                                        'No results.',
                                                        style: TextStyle(
                                                          color:
                                                              AppTheme.foreground(
                                                                context,
                                                                Colors.white
                                                                    .withValues(
                                                                      alpha:
                                                                          0.65,
                                                                    ),
                                                              ),
                                                        ),
                                                      ),
                                                    );
                                                  }

                                                  return _SearchResultsList(
                                                    rows: rows,
                                                    thresholds: thresholds,
                                                    readOnly:
                                                        !widget.api.canEdit,
                                                    onEdit: _editItem,
                                                    onDelete: _deleteItem,
                                                  );
                                                },
                                              ),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: InventoryChatButton(
        api: widget.api,
        primary: !widget.api.canEdit
            ? null
            : Padding(
                padding: EdgeInsets.only(bottom: widget.showAppBar ? 94 : 0),
                child: GlassFab(heroTag: 'fab_inventory', onPressed: _addItem),
              ),
      ),
    );
  }
}

class _SearchResultsList extends StatelessWidget {
  const _SearchResultsList({
    this.readOnly = false,
    required this.rows,
    required this.thresholds,
    required this.onEdit,
    required this.onDelete,
  });

  final List<InventoryItem> rows;
  final bool readOnly;
  final Map<String, int> thresholds;
  final Future<void> Function(InventoryItem item) onEdit;
  final Future<void> Function(InventoryItem item) onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: rows.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = rows[index];
        final threshold = thresholds[item.itemId];
        final isLow =
            (threshold != null && threshold >= 0 && item.quantity <= threshold);
        final imageUrl = (item.imageUrl ?? '').trim();
        return Dismissible(
          direction: readOnly
              ? DismissDirection.none
              : DismissDirection.horizontal,
          key: ValueKey(item.itemId),
          background: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 16),
            color: AppTheme.adaptive(context, AppColors.swipe),
            child: const Icon(Icons.edit_outlined),
          ),
          secondaryBackground: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 16),
            color: Theme.of(context).colorScheme.error.withValues(alpha: 0.15),
            child: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          confirmDismiss: (direction) async {
            if (direction == DismissDirection.startToEnd) {
              await onEdit(item);
              return false;
            }
            if (direction == DismissDirection.endToStart) {
              await onDelete(item);
              return false;
            }
            return false;
          },
          child: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            leading: imageUrl.isEmpty
                ? null
                : ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: PrivateImage(
                      imageUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
            title: AppText(item.displayName),
            subtitle: AppText(
              [
                if (item.displayDescription != null) item.displayDescription!,
                item.category,
                item.location,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.foreground(
                  context,
                  Colors.white.withValues(alpha: 0.60),
                ),
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLow) ...[
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppTheme.foreground(
                      context,
                      Colors.white.withValues(alpha: 0.70),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                AppText(
                  'Qty ${item.quantity}',
                  style: TextStyle(
                    fontFamily: 'CupertinoSystemText',
                    color: AppTheme.foreground(
                      context,
                      Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ],
            ),
            onTap: () => onEdit(item),
          ),
        );
      },
    );
  }
}

// ─── Barcode scanner page (reused inside LocationItemsPage) ──────────────────

class _InventoryBarcodeScannerPage extends StatefulWidget {
  const _InventoryBarcodeScannerPage();

  @override
  State<_InventoryBarcodeScannerPage> createState() =>
      _InventoryBarcodeScannerPageState();
}

class _InventoryBarcodeScannerPageState
    extends State<_InventoryBarcodeScannerPage> {
  MobileScannerController? _controller;
  bool _returned = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const <BarcodeFormat>[BarcodeFormat.all],
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: AppTheme.adaptive(context, Colors.black),
      appBar: AppBar(
        title: const AppText('Scan Barcode'),
        backgroundColor: AppTheme.adaptive(context, Colors.black),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: controller == null
          ? const SizedBox.shrink()
          : MobileScanner(
              controller: controller,
              onDetect: (capture) {
                if (_returned) return;
                final codes = capture.barcodes;
                if (codes.isEmpty) return;
                final raw = codes.first.rawValue;
                if (raw == null || raw.trim().isEmpty) return;
                _returned = true;
                Navigator.of(context).pop(raw.trim());
              },
            ),
    );
  }
}

// ─── Review extracted items before saving ────────────────────────────────────

class _ReviewExtractedSheet extends StatefulWidget {
  const _ReviewExtractedSheet({required this.items, required this.spaceName});

  final List<ExtractedInventoryItem> items;
  final String spaceName;

  @override
  State<_ReviewExtractedSheet> createState() => _ReviewExtractedSheetState();
}

class _ReviewExtractedSheetState extends State<_ReviewExtractedSheet> {
  late List<ExtractedInventoryItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List<ExtractedInventoryItem>.from(widget.items);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppText(
              'Review ${_items.length} extracted item${_items.length == 1 ? '' : 's'}',
              style: TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 17,
                fontWeight: AppTypography.medium,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppText(
              'Location: ${widget.spaceName}',
              style: TextStyle(
                color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _items.length,
              separatorBuilder: (_, _) => Divider(
                color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
                height: 1,
              ),
              itemBuilder: (_, i) {
                final it = _items[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: AppText(
                          it.name,
                          style: TextStyle(
                            color: AppTheme.foreground(context, Colors.white),
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppText(
                          it.category,
                          style: TextStyle(
                            color: AppTheme.foreground(
                              context,
                              Color(0x73FFFFFF),
                            ),
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppText(
                        '×${it.quantity}',
                        style: TextStyle(
                          color: AppTheme.foreground(
                            context,
                            Color(0x73FFFFFF),
                          ),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => setState(() => _items.removeAt(i)),
                        child: Icon(
                          Icons.close_rounded,
                          color: AppTheme.foreground(
                            context,
                            Color(0x4DFFFFFF),
                          ),
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: AppText(
                      'Cancel',
                      style: TextStyle(
                        color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _items.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_items),
                    style: GlassControl.buttonStyle(
                      context,
                      radius: 14,
                      base: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    child: AppText('Save All (${_items.length})'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Barcode confirm sheet ────────────────────────────────────────────────────

class _BarcodeConfirmSheet extends StatefulWidget {
  const _BarcodeConfirmSheet({
    required this.barcode,
    required this.lookup,
    required this.location,
  });

  final String barcode;
  final BarcodeLookupResult lookup;
  final String location;

  @override
  State<_BarcodeConfirmSheet> createState() => _BarcodeConfirmSheetState();
}

class _BarcodeConfirmSheetState extends State<_BarcodeConfirmSheet> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _quantity;
  late final TextEditingController _location;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.lookup.name ?? '');
    _category = TextEditingController(text: widget.lookup.category ?? '');
    _quantity = TextEditingController(text: '1');
    _location = TextEditingController(text: widget.location);
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _quantity.dispose();
    _location.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: AppTypography.bodyStyleOf(
      context,
      TextStyle(
        color: AppTheme.foreground(context, Color(0x33FFFFFF)),
        fontSize: 15,
      ),
    ),
    filled: true,
    fillColor: AppTheme.adaptive(context, const Color(0xFF171717)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
        width: 0.5,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
        width: 0.5,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: AppTheme.adaptiveBorder(context, Color(0x40FFFFFF)),
        width: 0.5,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
            width: 0.5,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 4),
          AppText(
            'Add Scanned Item',
            style: TextStyle(
              color: AppTheme.foreground(context, Colors.white),
              fontSize: 17,
              fontWeight: AppTypography.medium,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            autofocus: true,
            textInputAction: TextInputAction.next,
            style: AppTypography.bodyStyleOf(
              context,
              TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 15,
              ),
            ),
            decoration: _inputDec('Name'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _category,
            textInputAction: TextInputAction.next,
            style: AppTypography.bodyStyleOf(
              context,
              TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 15,
              ),
            ),
            decoration: _inputDec('Category'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _quantity,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            style: AppTypography.bodyStyleOf(
              context,
              TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 15,
              ),
            ),
            decoration: _inputDec('Quantity'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _location,
            readOnly: true,
            style: AppTypography.bodyStyleOf(
              context,
              TextStyle(
                color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                fontSize: 15,
              ),
            ),
            decoration: _inputDec('Location'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                final qty = int.tryParse(_quantity.text.trim()) ?? 1;
                Navigator.of(context).pop(
                  AddItemRequest(
                    name: _name.text.trim(),
                    category: _category.text.trim(),
                    quantity: qty,
                    location: widget.location,
                    barcode: widget.barcode,
                  ),
                );
              },
              style: GlassControl.buttonStyle(
                context,
                radius: 14,
                base: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              child: const AppText(
                'Save',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: AppTypography.regular,
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: AppText(
                'Cancel',
                style: TextStyle(
                  color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
