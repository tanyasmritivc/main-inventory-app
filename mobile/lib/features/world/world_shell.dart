import '../announcements/announcement_host.dart';
import '../../core/ui/scroll_glass.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/content_loading.dart';
import 'package:dio/dio.dart';
import '../../core/account_refresh.dart';
import 'native_bottom_tabs.dart';
import 'first_space.dart';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'organization_orders.dart';
import '../inventory/space_labels_page.dart';
import 'retained_tab_transition.dart';
import '../notifications/notification_bell.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import '../../core/ui/liquid_surface.dart';
import 'world_style.dart';
import 'findez_world_page.dart';
import '../inventory/space_directory.dart';
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/chat_source.dart';
import '../../core/api_error.dart';
import '../../core/inventory_context.dart';
import '../../core/place_session.dart';
import '../../core/profile_store.dart';
import '../../core/low_stock_prefs.dart';
import '../../core/ui/member_avatar.dart';
import '../../core/ui/native_menu_button.dart';
import '../chat/chat_page.dart';
import '../inventory/inventory_page.dart';
import '../inventory/item_detail_sheet.dart';
import '../../core/ask_answer.dart';
import '../profile/account_menu.dart';
import '../workspaces/organization_pill.dart';
import '../workspaces/hierarchy_page.dart';
import '../scan/import_sheet_page.dart';
import '../scan/space_barcode_flow.dart';
import '../review/review_queue_page.dart';
import '../home/home_page.dart';
import '../documents/documents_page.dart';
import '../checkout/checkout_page.dart';
import '../scan/project_kits_page.dart';

/// Organization is a knowledge boundary; inventory clients remain explicit for writes.
class WorldShell extends StatefulWidget {
  const WorldShell({
    super.key,
    required this.session,
    this.initialChatSource,
    this.onInitialChatReady,
  });
  final PlaceSession session;
  final ChatSource? initialChatSource;
  final VoidCallback? onInitialChatReady;
  @override
  State<WorldShell> createState() => _WorldShellState();
}

class _WorldShellState extends State<WorldShell> {
  late final AccountRefresh _accountRefresh;
  late ApiClient _chatApi;
  late ProfileStore _profile;
  String _world = '';
  int _tab = 0, _revision = 0;
  bool _chatFocused = false;
  bool Function()? _chatIdle;
  int _activeOperations = 0;
  bool _loadedNavigation = false;
  VoidCallback? _history, _scan;
  Map<String, dynamic>? _directory;
  List<Map<String, dynamic>>? _spaceGroups;
  Object? _spacesError;
  Object? _error;
  int _loadGeneration = 0;
  final _search = TextEditingController();
  bool _searchingSpaces = false;
  bool _creatingSpace = false;
  @override
  void initState() {
    super.initState();
    _accountRefresh = AccountRefresh(
      refresh: _load,
      isActive: () =>
          mounted &&
          (ModalRoute.of(context)?.isCurrent ?? true) &&
          (_loadedNavigation &&
              !widget.session.loading &&
              !_creatingSpace &&
              !_chatFocused),
    );
    _profile = ProfileStore(api: widget.session.api)
      ..addListener(_profileChanged);
    unawaited(_profile.load());
    widget.session.addListener(_changed);
    _selectWorld();
  }

  void _profileChanged() {
    if (mounted) setState(() {});
  }

  void _changed() {
    if (!mounted) return;
    if ((widget.session.organizationId ?? 'personal') != _world ||
        (!_loadedNavigation &&
            widget.session.navigationReady &&
            !widget.session.loading)) {
      _selectWorld();
    }
    setState(() {});
  }

  void _selectWorld() {
    _world = widget.session.organizationId ?? 'personal';
    final world = _world;
    _chatApi = ApiClient.forWorld(
      widget.session.api,
      world,
      isCurrent: () =>
          mounted &&
          _world == world &&
          widget.session.navigationReady &&
          !widget.session.loading &&
          widget.session.error == null &&
          widget.session.organizationId == (world == 'personal' ? null : world),
    );
    _directory = null;
    _spaceGroups = null;
    _spacesError = null;
    _error = null;
    _tab = 0;
    _chatFocused = false;
    _history = null;
    _focusFirstChat = null;
    _importFirstFile = null;
    _search.clear();
    _searchingSpaces = false;
    _loadedNavigation =
        widget.session.navigationReady && !widget.session.loading;
    if (_loadedNavigation) unawaited(_load());
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    try {
      final data = await _chatApi.collaboration('/worlds/$_world/directory');
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _directory = data;
          _error = null;
        });
        try {
          final spaces = await _chatApi.collaboration('/worlds/$_world/spaces');
          if (mounted && generation == _loadGeneration) {
            setState(() {
              _spaceGroups = placeRows(spaces['inventories']);
              _spacesError = null;
            });
          }
        } catch (error) {
          if (mounted && generation == _loadGeneration) {
            setState(() => _spacesError = error);
          }
        }
      }
    } catch (error) {
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _error = error;
          if (error is DioException &&
              [401, 403, 404, 410].contains(error.response?.statusCode)) {
            _directory = null;
            _spaceGroups = null;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _accountRefresh.dispose();
    _loadGeneration++;
    widget.session.removeListener(_changed);
    _profile.removeListener(_profileChanged);
    _profile.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => WorldStyle(child: page)));
    if (mounted) unawaited(_load());
  }

  Future<void> _openWorld() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const FindEZWorldPage()));
    if (!mounted) return;
    // Match the existing refresh after a real inventory edit.
    _revision++;
    await _load();
  }

  Future<ApiClient> _inventory(Map<String, dynamic> row) async {
    final world = _world;
    final data = await widget.session.api.collaboration(
      '/inventories/${row['inventory_id']}',
    );
    final inventory = InventoryContext.fromJson(
      Map<String, dynamic>.from(data['inventory'] as Map),
      accountId: widget.session.accountId,
      expectedInventory: row['inventory_id'],
      expectedWorkspace: row['workspace_id'],
    );
    if (inventory.organizationId !=
            (_directory?['organization']?['organization_id'] ??
                (world == 'personal' ? null : world)) ||
        !mounted ||
        world != _world) {
      throw const FormatException('The organization changed. Choose again.');
    }
    return ApiClient.forInventory(
      widget.session.api,
      inventory,
      isCurrent: () => mounted && _world == world,
    );
  }

  Future<({ApiClient api, Map<String, dynamic> space})?> _chooseSpace({
    bool writable = false,
  }) async {
    final choices = <Map<String, dynamic>>[
      for (final group in _spaceGroups ?? <Map<String, dynamic>>[])
        if (!writable || group['can_edit'] == true)
          for (final space in placeRows(group['spaces']))
            {'group': group, 'space': space},
    ];
    if (choices.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Create a Space first, or request edit access.'),
          ),
        );
      }
      return null;
    }
    final choice = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('Choose a Space')),
          for (final choice in choices)
            ListTile(
              title: Text(choice['space']['name'].toString()),
              onTap: () => Navigator.pop(context, choice),
            ),
        ],
      ),
    );
    if (choice == null || !mounted) return null;
    final api = await _inventory(choice['group']);
    if (!mounted) return null;
    return (api: api, space: Map<String, dynamic>.from(choice['space']));
  }

  Future<void> _guard(Future<void> Function() operation) async {
    _activeOperations++;
    try {
      await operation();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeError(error).$1)));
      }
    } finally {
      _activeOperations--;
    }
  }

  Future<void> _capture(String kind) => _guard(() async {
    final destination = await _chooseSpace(writable: true);
    if (destination == null || !mounted) return;
    final api = destination.api, space = destination.space;
    var saved = false;
    if (kind == 'spreadsheet') {
      saved =
          await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) =>
                  ImportSheetPage(api: api, location: space['name'].toString()),
            ),
          ) ==
          true;
    } else {
      await runSpaceBarcodeFlow(
        context: context,
        api: api,
        preselectedSpace: space['name'].toString(),
        onItemsSaved: () async {
          saved = true;
        },
      );
    }
    if (saved && mounted) {
      await _openSpace(api, space);
    }
    if (mounted) unawaited(_load());
  });
  Future<void> _account() async {
    await showAccountMenu(
      context,
      api: widget.session.api,
      profile: _profile,
      onOpenHistory: () => _history?.call(),
      onOpenWorld: _openWorld,
    );
    if (mounted) await _profile.load(force: true);
  }

  Future<void> _openChatResource(Map<String, dynamic> value) => _guard(
    () async {
      final link = AskResourceLink.parse(value);
      if (link == null) return;
      final world = _world;
      final data = await _chatApi.collaboration(
        '/worlds/$world/resources/${link.inventoryId}/${link.kind}/${link.id}',
      );
      if (!mounted || world != _world) return;
      final api = await _inventory(data);
      if (!mounted || world != _world) return;
      api.assertCurrentContext();
      final resource = Map<String, dynamic>.from(data['resource'] as Map);
      if (link.kind == 'inventory') {
        await _push(InventorySpacesPage(api: api));
      } else if (link.kind == 'project') {
        await _push(
          ProjectKitDetailPage(
            api: api,
            initial: ProjectKitDetail.fromJson(resource),
          ),
        );
      } else if (link.kind == 'space') {
        await _openSpace(api, resource);
      } else {
        final item = InventoryItem.fromJson(resource);
        await showItemDetailSheet(
          context,
          item: item,
          api: api,
          spaceName: item.location,
          permission: api.canEdit ? 'edit' : 'view',
          onItemUpdated: (_) => unawaited(_load()),
        );
      }
    },
  );

  Future<void> _openSpace(ApiClient api, Map<String, dynamic> space) async {
    final result = await api.searchItems(query: '');
    final thresholds = await LowStockPrefs.loadAll();
    if (!mounted) return;
    api.assertCurrentContext();
    final name = space['name'].toString();
    await _push(
      LocationItemsPage(
        api: api,
        location: name,
        items: result.items
            .where(
              (item) => item.spaceId != null
                  ? item.spaceId == space['id']
                  : item.location == name,
            )
            .toList(),
        allItems: result.items,
        thresholds: thresholds,
        spaceId: space['id']?.toString(),
        readOnly: !api.canEdit,
      ),
    );
  }

  Future<void> _newSpace() async {
    if (_creatingSpace) return;
    setState(() => _creatingSpace = true);
    try {
      await _guard(() async {
        if (_directory?['can_create_space'] != true) return;
        if (await createOrganizationSpace(context, _chatApi, _world)) {
          await _load();
        }
      });
    } finally {
      if (mounted) setState(() => _creatingSpace = false);
    }
  }

  VoidCallback? _focusFirstChat;
  Future<void> Function(PlatformFile)? _importFirstFile;

  bool get _firstSpace =>
      _directory?['has_items'] == false &&
      _error == null &&
      _spacesError == null &&
      _spaceGroups != null &&
      _spaceGroups!.every(
        (group) => group['spaces'] is List && (group['spaces'] as List).isEmpty,
      );

  Future<void> _startFirstSpace() => _guard(() async {
    final api = _chatApi;
    final action = await showFirstSpaceSheet(context);
    if (!mounted ||
        action == null ||
        !identical(api, _chatApi) ||
        !_firstSpace) {
      return;
    }
    api.assertCurrentContext();
    switch (action) {
      case FirstSpaceAction.extract:
        _openScan();
      case FirstSpaceAction.chat:
        setState(() => _tab = 0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(api, _chatApi)) _focusFirstChat?.call();
        });
      case FirstSpaceAction.spreadsheet:
        final picked = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['csv', 'xlsx', 'xls'],
          withReadStream: true,
        );
        if (!mounted ||
            picked == null ||
            picked.files.isEmpty ||
            !identical(api, _chatApi)) {
          return;
        }
        api.assertCurrentContext();
        setState(() => _tab = 0);
        await _importFirstFile?.call(picked.files.single);
    }
  });

  Widget _spaces(BuildContext context) {
    final error = _error ?? _spacesError;
    final query = _search.text.trim().toLowerCase();
    final rows = <Map<String, dynamic>>[];
    for (final group in _spaceGroups ?? <Map<String, dynamic>>[]) {
      for (final space in placeRows(group['spaces'])) {
        if (space['name'].toString().toLowerCase().contains(query)) {
          rows.add({'group': group, 'space': space});
        }
      }
    }
    final first = _firstSpace && !_searchingSpaces;
    final entries = <Widget>[
      if (_directory?['supports_supplier_orders'] == true &&
          widget.session.organizationId != null)
        ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('Orders'),
          onTap: () => _guard(() async {
            final session = widget.session;
            final org = _world;
            final account = session.api.accountId;
            final orders = OrganizationOrders(
              api: _chatApi,
              organizationId: org,
              chooseSpace: () => _chooseSpace(writable: true),
            );
            await Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => ListenableBuilder(
                  listenable: session,
                  builder: (_, _) =>
                      session.organizationId == org &&
                          session.api.accountId == account
                      ? orders
                      : const Scaffold(
                          body: Center(
                            child: Text('Organization changed. Reopen Orders.'),
                          ),
                        ),
                ),
              ),
            );
          }),
        ),
      if (_searchingSpaces)
        LiquidSurface(
          radius: 24,
          quiet: true,
          shadow: false,
          child: TextField(
            controller: _search,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search Spaces',
              prefixIcon: Icon(CupertinoIcons.search, size: 20),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
      if (_searchingSpaces) const SizedBox(height: 16),
      if (error != null)
        Column(
          children: [
            Text(describeError(error).$1),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        )
      else if (_spaceGroups == null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: ContentLoading(label: 'Loading Spaces...'),
        )
      else if (rows.isEmpty && !first)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            query.isNotEmpty
                ? 'No matching Spaces.'
                : 'Your world starts with one thing. Describe it in Ask or add a photo.',
          ),
        ),
      for (final row in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: SpaceDirectoryTile.rowGap),
          child: SpaceDirectoryTile(
            key: ValueKey(
              '${row['group']['inventory_id']}:${spaceIdentifier(row['space'])}',
            ),
            space: row['space'],
            subtitle: row['group']['can_edit'] == true ? '' : 'View only',
            resolveApi: () => _inventory(row['group']),
            onChanged: _load,
          ),
        ),
    ];
    return RefreshIndicator(
      onRefresh: _load,
      child: first
          ? Padding(
              // Keep the scrolling onboarding content above the floating New space button.
              padding: EdgeInsets.only(
                bottom: _directory?['can_create_space'] == true
                    ? math.max(
                        76,
                        MediaQuery.textScalerOf(context).scale(18) + 48,
                      )
                    : 18,
              ),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 82, 20, 0),
                children: [
                  ...entries,
                  FirstSpaceDirectory(onStart: _startFirstSpace),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 82, 20, 100),
              children: entries,
            ),
    );
  }

  Future<void> _tool(String kind) => _guard(() async {
    final destination = await _chooseSpace();
    if (destination == null || !mounted) return;
    final api = destination.api;
    if (kind == 'Projects') {
      await _push(
        ProjectKitsPage(
          api: api,
          location: destination.space['name'].toString(),
        ),
      );
      return;
    }
    final page = switch (kind) {
      'Review' => ReviewQueuePage(api: api),
      'Documents and notes' => DocumentsPage(api: api),
      'Lent items' => CheckoutPage(api: api),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Overview')),
        body: HomePage(
          api: api,
          onOpenAsk: (message) => _push(
            ChatPage(
              api: _chatApi,
              initialMessage: message,
              onOpenDestination: _openChatResource,
            ),
          ),
          onOpenReview: () => _push(ReviewQueuePage(api: api)),
          onOpenCheckouts: () => _push(CheckoutPage(api: api)),
          onOpenSpace: (_) =>
              _push(InventoryPage(api: api, refreshToken: _revision)),
        ),
      ),
    };
    await _push(page);
  });
  Future<void> _selectSpacesAction(String action) async {
    switch (action) {
      case 'labels':
        await _guard(() async {
          if (widget.session.organizationId == null) {
            await _push(
              SpaceLabelsPage(api: widget.session.api, spaceName: 'Inventory'),
            );
            return;
          }
          final choice = await _chooseSpace();
          if (choice != null && mounted) {
            await _push(
              SpaceLabelsPage(
                api: choice.api,
                spaceId: choice.space['id'].toString(),
                spaceName: choice.space['name'].toString(),
              ),
            );
          }
        });
      case 'documents':
        await _tool('Documents and notes');
      case 'people':
        await _push(
          HierarchyPage(
            api: widget.session.api,
            level: HierarchyLevel.organization,
            id: _directory?['organization']?['organization_id'],
            name: widget.session.organizationName,
            panel: HierarchyPanel.people,
            onOpenInventory: (_, _, _) async {},
          ),
        );
      case 'account':
        await _account();
    }
  }

  void _openScan() {
    setState(() => _tab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan?.call();
    });
  }

  @override
  Widget build(BuildContext context) => WorldStyle(
    ambient: _tab == 0,
    child: AnnouncementGate(
      isWelcomeSafe: () =>
          !_chatFocused &&
          !_creatingSpace &&
          !_searchingSpaces &&
          _activeOperations == 0,
      isSafe: () =>
          _loadedNavigation &&
          !widget.session.loading &&
          widget.session.error == null &&
          _directory != null &&
          _error == null &&
          !_profile.loading &&
          !_profile.failed &&
          _profile.profile.isNotEmpty &&
          !_chatFocused &&
          !_creatingSpace &&
          !_searchingSpaces &&
          _activeOperations == 0 &&
          _chatIdle?.call() == true,
      onCapture: _openScan,
      child: Builder(builder: _buildWorld),
    ),
  );

  Widget _tabHeader(BuildContext context, int index) {
    final leading = Align(
      heightFactor: 1,
      alignment: Alignment.centerLeft,
      child: index != 0
          ? Text(
              'Spaces',
              style: Theme.of(
                context,
              ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w600),
            )
          : OrganizationPill(
              api: widget.session.api,
              id: widget.session.organizationId,
              name: widget.session.organizationName,
              glass: true,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                letterSpacing: 0,
              ),
              onSelected: widget.session.selectOrganization,
            ),
    );
    final account = NotificationProfileButton(
      api: widget.session.api,
      onOpen: _account,
      avatar: MemberAvatar(
        name: _profile.name,
        photoUrl: _profile.photoUrl,
        size: 36,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Expanded(child: leading),
          if (index == 1) ...[
            IconButton(
              tooltip: _searchingSpaces
                  ? 'Close Space search'
                  : 'Search Spaces',
              icon: Icon(
                _searchingSpaces ? CupertinoIcons.xmark : CupertinoIcons.search,
                size: 22,
              ),
              onPressed: () => setState(() {
                _searchingSpaces = !_searchingSpaces;
                _search.clear();
              }),
            ),
            AppMenuButton(
              label: 'More Spaces options',
              items: [
                const AppMenuItem('labels', 'Print labels', 'printer'),
                const AppMenuItem(
                  'documents',
                  'Documents and notes',
                  'doc.text',
                ),
                const AppMenuItem('people', 'People', 'person.2'),
                const AppMenuItem('account', 'Account settings', 'gearshape'),
              ],
              onSelected: _selectSpacesAction,
            ),
          ],
          if (index == 0) account,
        ],
      ),
    );
  }

  Widget _buildWorld(BuildContext context) {
    if (!_loadedNavigation) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: widget.session.error == null
                ? const SkeletonPage(layout: SkeletonLayout.chat)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(describeError(widget.session.error!).$1),
                      TextButton(
                        onPressed: widget.session.restoreNavigation,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final focused = _tab == 0 && _chatFocused;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DecoratedBox(
        decoration: BoxDecoration(color: Colors.transparent),
        child: SafeArea(
          top: !focused,
          child: Column(
            children: [
              Expanded(
                key: const ValueKey('world-content'),
                child: RetainedTabTransition(
                  animate: false,
                  index: _tab,
                  children: [
                    Column(
                      children: [
                        if (!_chatFocused) _tabHeader(context, 0),
                        Expanded(
                          child: ChatPage(
                            key: ValueKey(_world),
                            api: _chatApi,
                            onInitialSourceReady: widget.onInitialChatReady,
                            initialSource: _world == 'personal'
                                ? widget.initialChatSource
                                : null,
                            inPageView: true,
                            worldHeading: _directory == null
                                ? 'Your physical world, remembered.'
                                : _directory?['has_items'] != true
                                ? 'Create your inventory world.'
                                : "Find what's in your world.",
                            onChatStateChanged: (value) {
                              if (mounted) setState(() => _chatFocused = value);
                            },
                            onFirstSpaceStart: _firstSpace
                                ? _startFirstSpace
                                : null,
                            registerFirstSpaceActions: (focus, importFile) {
                              _focusFirstChat = focus;
                              _importFirstFile = importFile;
                            },
                            onRegisterScan: (callback) => _scan = callback,
                            onRegisterAnnouncementIdle: (callback) =>
                                _chatIdle = callback,
                            onRegisterOpenHistory: (callback) {
                              _history = callback;
                            },
                            onBack: () {
                              if (mounted) setState(() => _chatFocused = false);
                            },
                            onCaptureAction: _capture,
                            onOpenDestination: _openChatResource,
                            onInventoryMutated: () {
                              _revision++;
                              unawaited(_load());
                            },
                          ),
                        ),
                      ],
                    ),
                    Stack(
                      children: [
                        Positioned.fill(child: _spaces(context)),
                        Align(
                          alignment: Alignment.topCenter,
                          child: ScrollGlass(
                            tint: false,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _tabHeader(context, 1),
                            ),
                          ),
                        ),
                        if (!keyboard &&
                            _directory?['can_create_space'] == true)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: 8,
                                bottom: 12,
                              ),
                              child: LiquidSurface(
                                radius: 28,
                                child: TextButton.icon(
                                  onPressed: _creatingSpace ? null : _newSpace,
                                  icon: const Icon(
                                    CupertinoIcons.plus,
                                    size: 19,
                                  ),
                                  label: Text(
                                    _creatingSpace
                                        ? 'Creating...'
                                        : 'New space',
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!focused && !keyboard)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: usesNativeBottomTabs
                        ? NativeBottomTabs(
                            key: ValueKey('world-tabs-$_world'),
                            selected: _tab,
                            onScan: _openScan,
                            onSelected: (index) => setState(() => _tab = index),
                          )
                        : LiquidSurface(
                            radius: 40,
                            quiet: true,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: SizedBox(
                                height: 48,
                                child: Stack(
                                  children: [
                                    AnimatedAlign(
                                      alignment: Alignment(
                                        (_tab * 2 - 1).toDouble(),
                                        0,
                                      ),
                                      duration: Duration(
                                        milliseconds:
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? 0
                                            : RetainedTabTransition
                                                  .duration
                                                  .inMilliseconds,
                                      ),
                                      curve: RetainedTabTransition.curve,
                                      child: FractionallySizedBox(
                                        widthFactor: 1 / 3,
                                        heightFactor: 1,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              28,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: dark
                                                  ? [
                                                      Colors.white.withValues(
                                                        alpha: .19,
                                                      ),
                                                      Colors.white.withValues(
                                                        alpha: .08,
                                                      ),
                                                    ]
                                                  : [
                                                      Colors.white.withValues(
                                                        alpha: .96,
                                                      ),
                                                      Colors.white.withValues(
                                                        alpha: .64,
                                                      ),
                                                    ],
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: dark ? .2 : .8,
                                              ),
                                              width: .6,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        for (final entry in [
                                          (
                                            0,
                                            CupertinoIcons.chat_bubble,
                                            CupertinoIcons.chat_bubble_fill,
                                            'Ask',
                                          ),
                                          (
                                            -1,
                                            CupertinoIcons.plus,
                                            CupertinoIcons.plus,
                                            'Add',
                                          ),
                                          (
                                            1,
                                            CupertinoIcons.square_grid_2x2,
                                            CupertinoIcons.square_grid_2x2_fill,
                                            'Spaces',
                                          ),
                                        ])
                                          Expanded(
                                            child: Semantics(
                                              selected: _tab == entry.$1,
                                              child: Tooltip(
                                                message: entry.$4,
                                                child: IconButton(
                                                  tooltip: null,
                                                  onPressed: entry.$1 == -1
                                                      ? _openScan
                                                      : () => setState(
                                                          () => _tab = entry.$1,
                                                        ),
                                                  style: IconButton.styleFrom(
                                                    minimumSize: const Size(
                                                      48,
                                                      48,
                                                    ),
                                                  ),
                                                  icon: Icon(
                                                    _tab == entry.$1
                                                        ? entry.$3
                                                        : entry.$2,
                                                    size: 23,
                                                    semanticLabel: entry.$4,
                                                  ),
                                                ),
                                              ),
                                            ),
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
            ],
          ),
        ),
      ),
    );
  }
}
