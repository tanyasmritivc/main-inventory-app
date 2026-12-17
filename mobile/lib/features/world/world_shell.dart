import '../../core/ui/app_text.dart';
import 'space_choice_sheet.dart';
import '../../core/ui/utility_page.dart';
import '../../core/ui/navigation_motion.dart';
import '../../core/ui/native_presentation.dart';
import 'dart:typed_data';
import 'dart:convert';
import '../../core/inventory_cache.dart';
import '../../core/ui/scroll_edges.dart';
import 'user_context.dart';
import 'inventory_goals.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, UserAttributes;
import 'inventory_inbox.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../announcements/announcement_host.dart';
import '../../core/ui/scroll_glass.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/content_loading.dart';
import 'package:dio/dio.dart';
import '../../core/account_refresh.dart';
import 'native_bottom_tabs.dart';
import 'first_space.dart';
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
import 'package:flutter/services.dart' show HapticFeedback;
import '../../core/api_client.dart';
import '../../core/chat_source.dart';
import '../../core/api_error.dart';
import '../../core/inventory_context.dart';
import '../../core/place_session.dart';
import '../../core/profile_store.dart';
import '../../core/low_stock_prefs.dart';
import '../../core/ui/native_menu_button.dart';
import '../chat/chat_page.dart';
import '../inventory/inventory_page.dart';
import '../inventory/item_detail_sheet.dart';
import '../../core/ask_answer.dart';
import '../profile/account_menu.dart';
import '../workspaces/organization_pill.dart';
import '../workspaces/hierarchy_page.dart';
import '../../core/spreadsheet_receipt.dart';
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

class _WorldShellState extends State<WorldShell> with WidgetsBindingObserver {
  final _homeScroll = ScrollController(keepScrollOffset: false);
  ValueChanged<String>? _forgetChat;
  VoidCallback? _backFromChat;
  int _inboxRevision = 0;
  void _restoreHome() {
    if (_homeScroll.hasClients) _homeScroll.jumpTo(0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_chatFocused && _tab == 0) {
      _restoreHome();
      if (_loadedNavigation) unawaited(_load());
    }
  }

  void _selectTab(int index) {
    if (index != _tab) unawaited(HapticFeedback.selectionClick());
    if (index == 0) _restoreHome();
    setState(() => _tab = index);
    if (index == 1) unawaited(_loadSpacePreviews());
  }

  late final AccountRefresh _accountRefresh;
  late ApiClient _chatApi;
  late ProfileStore _profile;
  String _world = '';
  int _tab = 0, _revision = 0;
  final _inboxEdges = ScrollEdges();
  final _spaceEdges = ScrollEdges();
  bool _chatFocused = false;
  String? _assistantId;
  SharedPreferences? _inboxPrefs;
  String get _assistantKey => 'inbox-assistant:${_chatApi.accountId}:$_world';
  Map<String, dynamic>? _workspaceMetadata;

  Future<void> _savePreference(String field, Object? value) async {
    final scope = _chatApi;
    final auth = Supabase.instance.client.auth;
    final account = scope.accountId;
    if (account == null || auth.currentUser?.id != account) return;
    final key = 'findez_${field}_$_world';
    try {
      final result = await auth.updateUser(UserAttributes(data: {key: value}));
      if (mounted && identical(scope, _chatApi) && result.user?.id == account) {
        setState(() => _workspaceMetadata = result.user?.userMetadata);
      }
    } catch (_) {
      if (mounted && identical(scope, _chatApi)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not sync your workspace preference. Try again.',
            ),
          ),
        );
      }
    }
  }

  void _bindAssistant(String? id) {
    final prefs = _inboxPrefs;
    if (prefs == null || _chatApi.accountId == null) return;
    final clearReceipts =
        id == null || (_assistantId != null && _assistantId != id);
    if (clearReceipts) {
      _receipts = [];
      unawaited(prefs.remove('$_assistantKey:imports'));
    }
    setState(() {
      _assistantId = id;
    });
    unawaited(_savePreference('primary', id ?? ''));
    if (id == null) {
      unawaited(prefs.remove(_assistantKey));
    } else {
      unawaited(prefs.setString(_assistantKey, id));
    }
  }

  Future<bool> _openAssistant() async {
    final scope = _chatApi;
    final prefs = _inboxPrefs ?? await SharedPreferences.getInstance();
    if (!mounted || !identical(scope, _chatApi)) return false;
    _inboxPrefs = prefs;
    final opened = await _resumeChat?.call(_assistantId, true) ?? false;
    if (!mounted || !identical(scope, _chatApi) || !opened) return false;
    setState(() {
      _tab = 0;
      _chatFocused = true;
    });
    return true;
  }

  bool _welcome = false, _checkedWelcome = false;
  Set<String> _setup = {};
  List<ConversationSummary> _conversations = [];
  ConversationSummary? get _assistantChat =>
      _conversations.where((chat) => chat.id == _assistantId).firstOrNull;
  final _homeDrafts = <String, ({String id, int count})>{};
  List<InventoryItem> _lowItems = [];
  Map<String, ApiClient> _lowApis = {};
  Map<String, int> _lowThresholds = {};
  bool? _hasAlerts, _hasLoans;
  bool _multipleOrgMembers = false;
  bool get _sharesItems => _multipleOrgMembers || _sharingAnswer;
  bool get _sharingAnswer {
    final members = widget.session.organization?['member_count'];
    final answers = _contextAnswers();
    return answers['collaboration'] == 'others' ||
        const {'team', 'household', 'org'}.contains(answers['used_by']) ||
        members is num && members > 1;
  }

  List<SpreadsheetReceipt> _receipts = [];
  ValueChanged<String>? _sendSpaceQuestion;
  Future<bool> Function(String?, bool, [String?])? _resumeChat;

  Future<void> _loadInbox(ApiClient api) async {
    final generation = _loadGeneration;
    final revision = ++_inboxRevision;
    final owner = api.accountId;
    if (owner == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || !identical(api, _chatApi)) return;
    _inboxPrefs = prefs;
    _assistantId = prefs.getString(_assistantKey);
    _receipts = [
      for (final entry
          in prefs.getStringList('$_assistantKey:imports') ?? <String>[])
        SpreadsheetReceipt.fromJson(jsonDecode(entry) as Map<String, dynamic>),
    ];
    final world = _world;
    bool current() =>
        mounted &&
        identical(api, _chatApi) &&
        revision == _inboxRevision &&
        generation == _loadGeneration;
    Map<String, dynamic>? handoff;
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata;
    final primary = meta?['findez_primary_$world'];
    if (primary is String) _assistantId = primary.isEmpty ? null : primary;
    try {
      final goal = _contextAnswers()['main_need'] ?? 'setup';
      handoff = await api.collaboration(
        '/worlds/$world/continuity',
        query: {'goal': goal},
      );
      if (!current()) return;
      if (handoff['world'] == world) {
        final preferences = handoff['preferences'];
        if (preferences is Map<String, dynamic>) {
          _workspaceMetadata = {...?meta, ...preferences};
          final primary = preferences['findez_primary_$world'];
          if (primary is String) {
            _assistantId = primary.isEmpty ? null : primary;
          }
        }
        final value = handoff['recent_import'];
        if (value is Map<String, dynamic>) {
          final remote = SpreadsheetReceipt.fromJson(value);
          final duplicate = _receipts.any(
            (r) =>
                r.inventoryId == remote.inventoryId &&
                r.spaceId == remote.spaceId &&
                r.count == remote.count &&
                (r.timestamp - remote.timestamp).abs() < 60000,
          );
          if (!duplicate) {
            _receipts = [..._receipts, remote]
              ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
          }
        }
      }
    } catch (_) {
      if (!current()) return;
    }
    // Keep the existing Personal preference when upgrading from build 284.
    final key = _world == 'personal'
        ? 'inbox-welcome:$owner'
        : 'inbox-welcome:$owner:$_world';
    final first =
        !_checkedWelcome &&
        _assistantId == null &&
        _directory?['has_items'] == false &&
        !prefs.containsKey(key) &&
        widget.initialChatSource == null &&
        _tab == 0;
    setState(() {
      _checkedWelcome = true;
      _setup = (prefs.getStringList('inbox-steps:$owner:$_world') ?? [])
          .toSet();
      if (first) {
        _welcome = true;
        _chatFocused = true;
      }
    });
    if (first || _directory?['has_items'] == true) {
      await prefs.setBool(key, true);
    }
    try {
      final conversations = await api.listConversations();
      final last = conversations
          .where((chat) => chat.id == _assistantId)
          .firstOrNull;
      if (!mounted ||
          generation != _loadGeneration ||
          revision != _inboxRevision ||
          !identical(api, _chatApi)) {
        return;
      }
      if (last != null &&
          _workspaceMetadata != null &&
          !_workspaceMetadata!.containsKey('findez_primary_$world')) {
        unawaited(_savePreference('primary', last.id));
      }
      setState(() => _conversations = conversations);
      final ids = {
        if (last != null) last.id,
        ...conversations
            .where((c) => c.id != _assistantId)
            .take(2)
            .map((c) => c.id),
      };
      await Future.wait(
        ids.map((id) async {
          try {
            final detail = await api.getConversation(id);
            if (!current()) return;
            final captures = <String, Map<String, dynamic>>{};
            for (final m in detail.messages) {
              final c = m.answerContext?.chatCapture;
              final key = c?['id'];
              if (c == null || key is! String) continue;
              final previous = captures[key];
              if (previous == null ||
                  (previous['status'] != 'saved' &&
                      (m.id == key ||
                          c['status'] == 'saved' ||
                          (c['revision'] as int? ?? 0) >
                              (previous['revision'] as int? ?? 0)))) {
                captures[key] = c;
              }
            }
            final pending = captures.values.where(
              (c) =>
                  c['status'] == 'draft' &&
                  (c['items'] as List?)?.isNotEmpty == true,
            );
            setState(() {
              if (pending.isEmpty) {
                _homeDrafts.remove(id);
              } else {
                _homeDrafts[id] = (
                  id: pending.last['id'] as String,
                  count: pending.fold<int>(
                    0,
                    (sum, c) => sum + (c['items'] as List).length,
                  ),
                );
              }
            });
          } catch (_) {
            /* A failed detail read should not hide the chat row. */
          }
        }),
      );
    } catch (_) {
      // Chat history remains available with its own retry and error UI.
    }
  }

  Future<void> _deleteChat(ConversationSummary chat) async {
    final api = _chatApi;
    if (!await showAppConfirmation(
      context,
      title: 'Delete chat?',
      message: chat.title,
    )) {
      return;
    }
    if (!mounted || !identical(api, _chatApi)) return;
    await _guard(() async {
      api.assertCurrentContext();
      await api.deleteConversation(chat.id);
      if (!mounted || !identical(api, _chatApi)) return;
      api.assertCurrentContext();
      _forgetChat?.call(chat.id);
      if (_assistantId == chat.id) _bindAssistant(null);
      setState(() {
        _conversations = _conversations
            .where((row) => row.id != chat.id)
            .toList();
      });
      await _loadInbox(api);
    });
  }

  void _closeInboxChat() {
    FocusManager.instance.primaryFocus?.unfocus();
    _restoreHome();
    setState(() {
      _chatFocused = false;
      _welcome = false;
    });
    unawaited(_load());
  }

  Future<void> _markSetup(FirstSpaceAction action) =>
      _markSuggestion(action.name);

  Future<void> _markSuggestion(String action) async {
    final owner = _chatApi.accountId;
    if (owner == null || _setup.contains(action)) return;
    final key = 'inbox-steps:$owner:$_world';
    setState(() => _setup = {..._setup, action});
    final steps = _setup.toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, steps);
  }

  Future<void> _openStockSuggestion(StockSuggestion action) async {
    if (_activeOperations > 0) return;
    await _guard(() async {
      final scope = _chatApi;
      void markDone() {
        if (mounted && identical(scope, _chatApi)) {
          unawaited(_markSuggestion(action.name));
        }
      }

      if (action == StockSuggestion.beforeBuying) {
        await _push(
          ChatPage(
            api: scope,
            initialDraft: 'Do we already have ',
            onMessageSent: markDone,
            onOpenDestination: _openChatResource,
          ),
        );
        return;
      }
      final choice = await _chooseSpace(
        writable: action == StockSuggestion.lowStock,
      );
      if (choice == null || !mounted || !identical(scope, _chatApi)) return;
      if (action == StockSuggestion.loans) {
        await _push(CheckoutPage(api: choice.api, onLoaded: markDone));
      } else {
        await _openSpace(
          choice.api,
          choice.space,
          lowQuantity: true,
          onAlertSaved: markDone,
        );
      }
    });
  }

  void _startInboxAction(FirstSpaceAction action) async {
    switch (action) {
      case FirstSpaceAction.extract:
        _openScan();
      case FirstSpaceAction.spreadsheet:
        unawaited(_capture('spreadsheet'));
      case FirstSpaceAction.chat:
        if (!await _openAssistant()) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _chatFocused) _focusFirstChat?.call();
        });
    }
  }

  bool Function()? _chatIdle;
  int _activeOperations = 0;
  bool _loadedNavigation = false;
  Future<void> Function()? _history;
  VoidCallback? _scan;
  Future<void> _showHistory() async {
    final scope = _chatApi;
    await _history?.call();
    if (!mounted || !identical(scope, _chatApi)) return;
    _restoreHome();
    await _loadInbox(scope);
  }

  Map<String, dynamic>? _directory;
  List<Map<String, dynamic>>? _spaceGroups;
  final _spaceHints = <String, Map<String, SpacePreview>>{};
  String? _exampleItem;
  Object? _spacesError;
  Object? _error;
  int _loadGeneration = 0;
  final _search = TextEditingController();
  bool _searchingSpaces = false;
  bool _creatingSpace = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    _spaceHints.clear();
    _exampleItem = null;
    _spacesError = null;
    _error = null;
    _tab = 0;
    _chatFocused = world == 'personal' && widget.initialChatSource != null;
    _assistantId = null;
    _inboxPrefs = null;
    _workspaceMetadata = null;
    _welcome = false;
    _checkedWelcome = false;
    _setup = {};
    _conversations = [];

    _restoreHome();
    _forgetChat = null;
    _backFromChat = null;
    _resumeChat = null;
    _homeDrafts.clear();
    _multipleOrgMembers = false;
    _lowItems = [];
    _lowApis = {};
    _lowThresholds = {};
    _hasAlerts = _hasLoans = null;
    _receipts = [];
    _sendSpaceQuestion = null;
    _history = null;
    _focusFirstChat = null;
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
              _refreshSpaceHints();
              _spacesError = null;
            });
            unawaited(_loadSpacePreviews());
            unawaited(_loadInbox(_chatApi));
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
            _spaceHints.clear();
            _exampleItem = null;
            _conversations = [];
            _homeDrafts.clear();
            _lowItems = [];
            _lowApis = {};
            _lowThresholds = {};
            _hasAlerts = _hasLoans = null;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homeScroll.dispose();
    _accountRefresh.dispose();
    _loadGeneration++;
    widget.session.removeListener(_changed);
    _profile.removeListener(_profileChanged);
    _profile.dispose();
    _inboxEdges.dispose();
    _spaceEdges.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _userContext(WorldStyle(child: page)),
      ),
    );
    if (mounted) {
      _restoreHome();
      unawaited(_load());
    }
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
    final currentApi = _chatApi;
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
    final index = await showSpaceChoices(
      context,
      title: 'Choose a Space',
      choices: [
        for (final (i, row) in choices.indexed)
          (
            value: i,
            name: row['space']['name'].toString(),
            detail: row['group']['name'] as String?,
          ),
      ],
    );
    if (index == null || !mounted) return null;
    final choice = choices[index];
    if (!identical(currentApi, _chatApi)) return null;
    currentApi.assertCurrentContext();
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

  Future<void> _sampleInventory(BuildContext context) async {
    final api = _chatApi;
    final rows = UserContext.of(context).samples;
    final confirmed = await showAppConfirmation(
      context,
      title: 'Try sample stuff?',
      message: rows.map((r) => '${r.$1} × ${r.$2}').join('\n'),
      confirmLabel: 'Choose a Space',
      destructive: false,
    );
    if (!mounted || !confirmed || !identical(api, _chatApi)) return;
    api.assertCurrentContext();
    final csv = [
      'name,quantity',
      for (final row in rows) '${row.$1},${row.$2}',
    ].join('\n');
    await _capture('spreadsheet', sample: Uint8List.fromList(utf8.encode(csv)));
  }

  Future<void> _capture(String kind, {Uint8List? sample}) => _guard(() async {
    if (kind == 'spreadsheet') {
      final api = _chatApi;
      SpreadsheetReceipt? receipt;
      final saved = await Navigator.of(context).push<bool>(
        ImportSheetPage(
          api: api,
          pickOnOpen: sample == null,
          initialBytes: sample,
          initialFilename: sample == null
              ? null
              : 'FindEZ sample inventory.csv',
          onImported: (result) => receipt = result,
        ).route(),
      );
      if (saved == true && mounted && identical(api, _chatApi)) {
        if (receipt != null) {
          final prefs = _inboxPrefs ?? await SharedPreferences.getInstance();
          if (!mounted || !identical(api, _chatApi)) return;
          setState(() {
            _welcome = false;
            _receipts = [..._receipts, receipt!];
          });
          await prefs.setStringList(
            '$_assistantKey:imports',
            _receipts.map((r) => jsonEncode(r.toJson())).toList(),
          );
          if (!mounted || !identical(api, _chatApi)) return;
          await _openAssistant();
          if (!mounted || !identical(api, _chatApi)) return;
          await _markSetup(FirstSpaceAction.spreadsheet);
        }
        _revision++;
        await _load();
      }
      return;
    }
    final destination = await _chooseSpace(writable: true);
    if (destination == null || !mounted) return;
    final api = destination.api, space = destination.space;
    var saved = false;
    await runSpaceBarcodeFlow(
      context: context,
      api: api,
      preselectedSpace: space['name'].toString(),
      onItemsSaved: () async {
        saved = true;
      },
    );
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
      onOpenHistory: _showHistory,
      onOpenWorld: _openWorld,
    );
    if (mounted) {
      _restoreHome();
      await _profile.load(force: true);
    }
  }

  Future<void> _openChatResource(
    Map<String, dynamic> value,
  ) => _guard(() async {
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
      await _push(InventorySpacesPage(api: api, onAskAssistant: _askFromSpace));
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
        onAskAssistant: _askFromSpace,
        permission: api.canEdit ? 'edit' : 'view',
        onItemUpdated: (_) => unawaited(_load()),
      );
    }
  });

  Future<void> _openSpace(
    ApiClient api,
    Map<String, dynamic> space, {
    bool lowQuantity = false,
    VoidCallback? onAlertSaved,
  }) async {
    final result = await api.searchItems(query: '');
    final thresholds = await LowStockPrefs.loadAll();
    if (!mounted) return;
    api.assertCurrentContext();
    final name = space['name'].toString();
    final id = spaceIdentifier(space);
    await _push(
      LocationItemsPage(
        api: api,
        location: name,
        items: result.items
            .where((item) => item.belongsToSpace(id, name))
            .toList(),
        allItems: result.items,
        thresholds: thresholds,
        spaceId: id.isEmpty ? null : id,
        openLowQuantity: lowQuantity,
        onAskAssistant: _askFromSpace,
        onAlertSaved: onAlertSaved,
        readOnly: !api.canEdit,
      ),
    );
  }

  Future<void> _askFromSpace(String query) async {
    final route = ModalRoute.of(context);
    if (route == null ||
        !await _openAssistant() ||
        !mounted ||
        !route.isActive) {
      return;
    }
    Navigator.of(context).popUntil((candidate) => identical(candidate, route));
    if (query.isNotEmpty) _sendSpaceQuestion?.call(query);
  }

  Future<void> _newSpace() async {
    if (_creatingSpace) return;
    setState(() => _creatingSpace = true);
    try {
      await _guard(() async {
        if (_directory?['can_create_space'] != true) return;
        if (await createOrganizationSpace(context, _chatApi, _world) != null) {
          await _load();
        }
      });
    } finally {
      if (mounted) setState(() => _creatingSpace = false);
    }
  }

  VoidCallback? _focusFirstChat;

  bool get _firstSpace =>
      _directory?['has_items'] == false &&
      _error == null &&
      _spacesError == null &&
      _spaceGroups != null &&
      _spaceGroups!.every(
        (group) => group['spaces'] is List && (group['spaces'] as List).isEmpty,
      );

  Future<void> _showAddItems() => _guard(() async {
    unawaited(HapticFeedback.lightImpact());
    final api = _chatApi;
    final action = await showFirstSpaceSheet(
      context,
      profile: _userContext(const SizedBox.shrink()),
    );
    if (!mounted || action == null || !identical(api, _chatApi)) {
      return;
    }
    api.assertCurrentContext();
    _startInboxAction(action);
  });

  int? _visibleItemCount() {
    final rows = placeRows(_directory?['inventories']);
    if (rows.isEmpty || rows.any((s) => s['item_count'] is! num)) return null;
    return rows.fold<int>(0, (n, s) => n + (s['item_count'] as num).toInt());
  }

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
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(CupertinoIcons.cart),
              subtitle: const Text('Supplier orders across spaces'),
              trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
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
                                child: Text(
                                  'Organization changed. Reopen Orders.',
                                ),
                              ),
                            ),
                    ),
                  ),
                );
              }),
            ),
          ),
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
            onRootTab: _selectTab,
            onAskAssistant: _askFromSpace,
            accountId: () => widget.session.accountId,
            preview:
                _spaceHints[row['group']['inventory_id']]?[spaceIdentifier(
                  row['space'],
                )],
            subtitle: row['group']['can_edit'] == true ? '' : 'View only',
            resolveApi: () => _inventory(row['group']),
            onChanged: _load,
          ),
        ),
    ];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: first ? const AlwaysScrollableScrollPhysics() : null,
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.paddingOf(context).bottom + 112,
        ),
        children: [
          ...entries,
          if (_spaceGroups != null &&
              !first &&
              !_searchingSpaces &&
              _directory?['can_create_space'] == true)
            Center(
              child: SizedBox.square(
                key: const Key('add-another-space'),
                dimension: 44,
                child: usesNativePresentation
                    ? NativeToolbarButton(
                        symbol: 'plus',
                        glass: false,
                        label: 'Add another space',
                        onPressed: _creatingSpace ? null : _newSpace,
                      )
                    : IconButton(
                        tooltip: 'Add another space',
                        icon: const Icon(CupertinoIcons.plus),
                        onPressed: _creatingSpace ? null : _newSpace,
                      ),
              ),
            ),
          if (first)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const InventoryObject('bin', 112),
                    const Text('No spaces yet'),
                    const Text(
                      'Snap a shelf or import a sheet and FindEZ makes one for you.',
                      textAlign: TextAlign.center,
                    ),
                    Wrap(
                      children: [
                        FilledButton(
                          onPressed: () =>
                              _startInboxAction(FirstSpaceAction.extract),
                          child: const Text('Snap a shelf'),
                        ),
                        TextButton(
                          onPressed: () =>
                              _startInboxAction(FirstSpaceAction.spreadsheet),
                          child: const Text('Import'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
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
      _ => UtilityPage(
        title: 'Overview',
        extendBodyToBottom: true,
        body: HomePage(
          floatingControls: true,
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
      case 'focus':
        await _changeFocus();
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
            final id = spaceIdentifier(choice.space);
            await _push(
              SpaceLabelsPage(
                api: choice.api,
                spaceId: id.isEmpty ? null : id,
                locationOnly: id.isEmpty,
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

  void _openScan() async {
    if (!await _openAssistant()) return;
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
      child: _userContext(Builder(builder: _buildWorld)),
    ),
  );

  UserContext _userContext(Widget child) => UserContext(
    answers: _contextAnswers(),
    hasStock: _directory?['has_items'] == true,
    spaceName: _firstVisibleSpace(),
    itemName: _exampleItem,
    child: child,
  );

  bool get _canAdd =>
      _directory?['can_create_space'] == true ||
      (_spaceGroups?.any((group) => group['can_edit'] == true) ?? false);

  SpreadsheetReceipt? get _recentImport {
    if (_receipts.isEmpty) return null;
    final receipt = _receipts.last;
    if (_setup.contains(
      'asked-import:${receipt.inventoryId}:${receipt.timestamp}',
    )) {
      return null;
    }
    return _visibleReceipt(receipt) &&
            DateTime.now().difference(
                  DateTime.fromMillisecondsSinceEpoch(receipt.timestamp),
                ) <=
                const Duration(hours: 24)
        ? receipt
        : null;
  }

  bool _visibleReceipt(SpreadsheetReceipt receipt) {
    final age = DateTime.now().millisecondsSinceEpoch - receipt.timestamp;
    if (receipt.link == null ||
        receipt.count <= 0 ||
        age < -60000 ||
        age > const Duration(days: 7).inMilliseconds) {
      return false;
    }
    return (_spaceGroups ?? []).any(
      (group) =>
          group['inventory_id'] == receipt.inventoryId &&
          placeRows(
            group['spaces'],
          ).any((space) => spaceIdentifier(space) == receipt.spaceId),
    );
  }

  Future<void> _changeFocus() async {
    final scope = _chatApi;
    final goal = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: AppText('Your focus in ${widget.session.organizationName}'),
        actions: [
          for (final option in inventoryGoals)
            CupertinoActionSheetAction(
              isDefaultAction: option.$1 == _contextAnswers()['main_need'],
              onPressed: () => Navigator.pop(context, option.$1),
              child: AppText(option.$2),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Cancel'),
        ),
      ),
    );
    if (goal == null || !mounted || !identical(scope, _chatApi)) return;
    await _guard(() async {
      final auth = Supabase.instance.client.auth;
      if (auth.currentUser?.id != scope.accountId) return;
      await _savePreference('focus', goal);
      if (mounted && identical(scope, _chatApi)) await _loadInbox(scope);
    });
  }

  Map _contextAnswers() {
    final session = widget.session;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || user.id != session.accountId) return const {};
    final org = session.organization;
    final owns =
        session.organizationId == null ||
        org?['owner_user_id'] == user.id ||
        org?['role'] == 'owner';
    final metadata = _workspaceMetadata ?? user.userMetadata;
    final answers = metadata?['onboarding'];
    final goal = metadata?['findez_focus_$_world'];
    return {
      if (owns && answers is Map) ...answers,
      if (metadata?['findez_hidden_goal_$_world'] case final String hidden)
        'hidden_goal': hidden,
      if (metadata?['findez_kit_$_world'] case final String kit)
        'keep_track': kit,
      if (metadata?['findez_source_$_world'] case final String source)
        'tracked_in': source,
      if (inventoryGoals.any((g) => g.$1 == goal)) 'main_need': goal,
    };
  }

  int? _previewGeneration;
  Future<void> _loadSpacePreviews() async {
    final groups = _spaceGroups;
    final generation = _loadGeneration;
    if (groups == null || generation == _previewGeneration) return;
    _previewGeneration = generation;
    final lows = <InventoryItem>[];
    final apis = <String, ApiClient>{};
    final thresholds = await LowStockPrefs.loadAll();
    final effective = <String, int>{};
    var complete = true, alerts = false, loansKnown = true, loans = false;
    var shared = _sharingAnswer;
    final org = widget.session.organizationId;
    if (!shared && org != null) {
      try {
        final info = await widget.session.api.collaboration(
          '/organizations/${Uri.encodeComponent(org)}',
        );
        if (!mounted || generation != _loadGeneration) return;
        if (info['organization']?['organization_id'] == org &&
            info['members'] is List) {
          shared =
              placeRows(
                info['members'],
              ).where((m) => m['role'] != 'none').length >
              1;
        }
      } catch (_) {
        // Membership is optional for Home; a known onboarding choice still applies.
      }
    }
    String? example;
    final directory = placeRows(_directory?['inventories']);
    for (final group in groups) {
      if (!mounted || generation != _loadGeneration) return;
      final id = group['inventory_id'];
      final spaces = placeRows(group['spaces']);
      final expected = directory
          .where((row) => row['inventory_id'] == id)
          .firstOrNull?['item_count'];
      if (expected == 0) continue;
      try {
        final api = await _inventory(group);
        final result = await api.searchItems(query: '');
        if (!mounted || generation != _loadGeneration) return;
        api.assertCurrentContext();
        complete = complete && expected == result.items.length;
        for (final item in result.items) {
          if (item.displayName.trim().isNotEmpty) example ??= item.displayName;
          final threshold = item.reorderEnabled
              ? item.reorderThreshold
              : thresholds[item.itemId];
          alerts = alerts || item.reorderEnabled || threshold != null;
          if (item.quantity <= (threshold ?? 0)) {
            lows.add(item);
            effective[item.itemId] = threshold ?? 0;
            apis[item.itemId] = api;
          }
        }
        setState(
          () => _spaceHints[id as String] = UserContext.spaceHints(
            result.items,
            spaces,
            thresholds: thresholds,
          ),
        );
        if (shared) {
          try {
            loans = loans || (await api.getActiveCheckouts()).isNotEmpty;
          } catch (_) {
            loansKnown = false;
          }
        }
      } catch (_) {
        complete = false;
        loansKnown = false;
      }
    }
    if (!mounted || generation != _loadGeneration) return;
    complete =
        complete &&
        directory.every(
          (r) =>
              r['item_count'] == 0 ||
              groups.any((g) => g['inventory_id'] == r['inventory_id']),
        );
    lows.sort(
      (a, b) => a.quantity.compareTo(b.quantity) != 0
          ? a.quantity.compareTo(b.quantity)
          : a.displayName.compareTo(b.displayName),
    );
    setState(() {
      _lowItems = lows;
      _lowApis = apis;
      _lowThresholds = effective;
      _hasAlerts = alerts
          ? true
          : complete
          ? false
          : null;
      _multipleOrgMembers = shared && org != null;
      _hasLoans = shared && loansKnown && complete ? loans : null;
      _exampleItem = example ?? _exampleItem;
    });
  }

  void _refreshSpaceHints() {
    _spaceHints.clear();
    _exampleItem = null;
    if (widget.session.api.accountId != widget.session.accountId) return;

    for (final group in _spaceGroups ?? <Map<String, dynamic>>[]) {
      final id = group['inventory_id'];
      if (id is! String) continue;
      final key = InventoryContext.cacheKeyFor(widget.session.accountId, id);
      final hints = UserContext.spaceHints(
        InventoryCache.forContext(key),
        placeRows(group['spaces']),
      );
      _spaceHints[id] = hints;
      _exampleItem ??= hints.values
          .map((h) => h.item)
          .whereType<String>()
          .firstOrNull;
    }
  }

  String? _firstVisibleSpace() {
    for (final group in _spaceGroups ?? <Map<String, dynamic>>[]) {
      for (final space in placeRows(group['spaces'])) {
        final name = space['name'];
        if (name is String &&
            name.trim().isNotEmpty &&
            space['item_count'] is num &&
            (space['item_count'] as num) > 0) {
          return name;
        }
      }
    }
    return null;
  }

  Widget _tabHeader(BuildContext context, int index) {
    final leading = Align(
      heightFactor: 1,
      alignment: Alignment.centerLeft,
      child: OrganizationPill(
        api: widget.session.api,
        id: widget.session.organizationId,
        name: widget.session.organizationName,
        glass: true,
        accountName: _profile.name,
        onAccount: _account,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: AppTypography.regular,
          letterSpacing: 0,
        ),
        onSelected: widget.session.selectOrganization,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: SizedBox(
                height: 48,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (index == 0) ...[
                        SvgPicture.asset(
                          'assets/brand/findez-mark.svg',
                          width:
                              MediaQuery.textScalerOf(context).scale(
                                Theme.of(
                                  context,
                                ).textTheme.headlineLarge!.fontSize!,
                              ) *
                              .78,
                          colorFilter: ColorFilter.mode(
                            Theme.of(context).colorScheme.onSurface,
                            BlendMode.srcIn,
                          ),
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        index == 0 ? 'FindEZ' : 'Spaces',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (index == 0) ...[
            SizedBox.square(
              dimension: 44,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: .08),
                ),
                child: NotificationBell(api: _chatApi),
              ),
            ),
            const SizedBox(width: 8),
            leading,
          ],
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
                const AppMenuItem(
                  'focus',
                  'Personalize FindEZ',
                  'slider.horizontal.3',
                ),
                const AppMenuItem('account', 'Account settings', 'gearshape'),
              ],
              onSelected: _selectSpacesAction,
            ),
          ],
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
          top: false,
          bottom: focused,
          child: Stack(
            children: [
              Positioned.fill(
                key: const ValueKey('world-content'),
                child: RetainedTabTransition(
                  animate: false,
                  index: _tab,
                  children: [
                    _InboxChatPages(
                      key: ValueKey('chat-pages-$_world'),
                      focused: _chatFocused,
                      onBack: () => _backFromChat?.call(),
                      inbox: Stack(
                        children: [
                          Positioned.fill(
                            child: _inboxEdges.track(
                              InventoryInbox(
                                controller: _homeScroll,
                                primaryChat: _assistantChat,
                                onDeleteChat: _deleteChat,
                                organization: widget.session.organizationName,
                                items: _directory?['has_items'] == false
                                    ? 0
                                    : _visibleItemCount(),
                                spaces: _spaceGroups?.fold<int>(
                                  0,
                                  (n, g) => n + placeRows(g['spaces']).length,
                                ),
                                hasStock: _directory?['has_items'] as bool?,
                                otherChats: _conversations
                                    .where((chat) => chat.id != _assistantId)
                                    .take(2)
                                    .toList(),
                                onOpenThread: (id) =>
                                    _resumeChat?.call(id, false),
                                done: _setup,
                                canEditStock: _canAdd,
                                drafts: _homeDrafts.map(
                                  (id, d) => MapEntry(id, d.count),
                                ),
                                onOpenDraft: (id) => _resumeChat?.call(
                                  id,
                                  id == _assistantId,
                                  _homeDrafts[id]?.id,
                                ),
                                low: _lowItems
                                    .map((i) => i.displayName)
                                    .toList(),
                                hasAlerts: _hasAlerts,
                                hasLoans: _hasLoans,
                                shared: _sharesItems,
                                onRestock: () {
                                  if (_lowItems.isEmpty) return;
                                  _push(
                                    AttentionItemsPage(
                                      title: 'Low stock',
                                      api: _lowApis.values.first,
                                      items: _lowItems,
                                      thresholds: _lowThresholds,
                                      itemApis: _lowApis,
                                    ),
                                  );
                                },
                                recentSpace: _recentImport?.space,
                                onRecentSpace: () {
                                  final receipt = _recentImport;
                                  if (receipt != null) {
                                    _push(
                                      ChatPage(
                                        api: _chatApi,
                                        initialDraft:
                                            "What's in ${receipt.space}?",
                                        onMessageSent: () => _markSuggestion(
                                          'asked-import:${receipt.inventoryId}:${receipt.timestamp}',
                                        ),
                                        onOpenDestination: _openChatResource,
                                      ),
                                    );
                                  }
                                },
                                hiddenGoal:
                                    _contextAnswers()['hidden_goal'] as String?,
                                onHideGoal: () => _savePreference(
                                  'hidden_goal',
                                  _contextAnswers()['main_need'] ?? 'setup',
                                ),
                                onStockAction: _openStockSuggestion,
                                onAction: _startInboxAction,
                                onChat: _openAssistant,
                                error: (_error ?? _spacesError) == null
                                    ? null
                                    : describeError(
                                        (_error ?? _spacesError)!,
                                      ).$1,
                                onOverview: () => _tool('Overview'),
                                onRefresh: _load,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: ScrollGlass(
                              edges: _inboxEdges,
                              tint: false,
                              child: SafeArea(
                                bottom: false,
                                child: _tabHeader(context, 0),
                              ),
                            ),
                          ),
                        ],
                      ),
                      chat: TickerMode(
                        enabled: _chatFocused,
                        child: ChatPage(
                          inboxChat: true,
                          onOpenInventory: () => _tool('Overview'),
                          onSetupDone: _markSetup,
                          importReceipts: _receipts
                              .where(_visibleReceipt)
                              .toList(),
                          registerSpaceQuestion: (send) =>
                              _sendSpaceQuestion = send,
                          registerInboxBack: (callback) =>
                              _backFromChat = callback,
                          registerForgetChat: (forget) => _forgetChat = forget,
                          onResumeReady: (callback) => _resumeChat = callback,
                          assistantId: _assistantId,
                          onBindAssistant: _bindAssistant,
                          welcome: (empty) => InventoryWelcome(
                            key: ValueKey(_welcome && empty),
                            name: _profile.name,
                            gettingStarted: empty && _directory != null,
                            onAsk: (prompt) => _sendSpaceQuestion?.call(prompt),
                            canAdd: _canAdd,
                            count: _visibleItemCount(),
                            onBrowse: () => _selectTab(1),
                            animate: _welcome && empty,
                            onSamples: _directory?['can_create_space'] == true
                                ? () => _sampleInventory(context)
                                : null,
                            organization: widget.session.organizationName,
                            onAction: _startInboxAction,
                          ),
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
                            if (mounted && value) {
                              setState(() => _chatFocused = true);
                            }
                          },
                          onFirstSpaceStart: _firstSpace ? _showAddItems : null,
                          registerFirstSpaceFocus: (focus) {
                            _focusFirstChat = focus;
                          },
                          onRegisterScan: (callback) => _scan = callback,
                          onRegisterAnnouncementIdle: (callback) =>
                              _chatIdle = callback,
                          onRegisterOpenHistory: (callback) {
                            _history = callback;
                          },
                          onBack: _closeInboxChat,
                          onCaptureAction: _capture,
                          onOpenDestination: _openChatResource,
                          onInventoryMutated: () {
                            _revision++;
                            unawaited(_load());
                          },
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        ScrollGlass(
                          edges: _spaceEdges,
                          tint: false,
                          child: SafeArea(
                            bottom: false,
                            child: _tabHeader(context, 1),
                          ),
                        ),
                        Expanded(child: _spaceEdges.track(_spaces(context))),
                      ],
                    ),
                  ],
                ),
              ),
              if (!focused && !keyboard)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ScrollGlass(
                    edges: _tab == 0 ? _inboxEdges : _spaceEdges,
                    top: false,
                    tint: false,
                    child: SafeArea(
                      top: false,
                      child: Align(
                        heightFactor: 1,
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: usesNativeBottomTabs
                                ? NativeBottomTabs(
                                    key: ValueKey('world-tabs-$_world'),
                                    selected: _tab,
                                    onScan: _showAddItems,
                                    onSelected: _selectTab,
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
                                              curve:
                                                  RetainedTabTransition.curve,
                                              child: FractionallySizedBox(
                                                widthFactor: 1 / 3,
                                                heightFactor: 1,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          28,
                                                        ),
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                      colors: dark
                                                          ? [
                                                              Colors.white
                                                                  .withValues(
                                                                    alpha: .19,
                                                                  ),
                                                              Colors.white
                                                                  .withValues(
                                                                    alpha: .08,
                                                                  ),
                                                            ]
                                                          : [
                                                              Colors.white
                                                                  .withValues(
                                                                    alpha: .96,
                                                                  ),
                                                              Colors.white
                                                                  .withValues(
                                                                    alpha: .64,
                                                                  ),
                                                            ],
                                                    ),
                                                    border: Border.all(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: dark
                                                                ? .2
                                                                : .8,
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
                                                    CupertinoIcons
                                                        .chat_bubble_fill,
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
                                                    CupertinoIcons
                                                        .square_grid_2x2,
                                                    CupertinoIcons
                                                        .square_grid_2x2_fill,
                                                    'Spaces',
                                                  ),
                                                ])
                                                  Expanded(
                                                    child: Semantics(
                                                      selected:
                                                          _tab == entry.$1,
                                                      child: Tooltip(
                                                        message: entry.$4,
                                                        child: IconButton(
                                                          tooltip: null,
                                                          onPressed:
                                                              entry.$1 == -1
                                                              ? _showAddItems
                                                              : () =>
                                                                    _selectTab(
                                                                      entry.$1,
                                                                    ),
                                                          style:
                                                              IconButton.styleFrom(
                                                                minimumSize:
                                                                    const Size(
                                                                      48,
                                                                      48,
                                                                    ),
                                                              ),
                                                          icon: Icon(
                                                            _tab == entry.$1
                                                                ? entry.$3
                                                                : entry.$2,
                                                            size: 23,
                                                            semanticLabel:
                                                                entry.$4,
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

// Keep each page mounted for drafts, while the leading-edge gesture drives the slide.
class _InboxChatPages extends StatefulWidget {
  const _InboxChatPages({
    super.key,
    required this.focused,
    required this.onBack,
    required this.inbox,
    required this.chat,
  });
  final bool focused;
  final VoidCallback onBack;
  final Widget inbox, chat;
  @override
  State<_InboxChatPages> createState() => _InboxChatPagesState();
}

class _InboxChatPagesState extends State<_InboxChatPages>
    with SingleTickerProviderStateMixin {
  late final slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: widget.focused ? 1 : 0,
  );
  bool get reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context) ||
      NativeMotionPreferences.instance.value.reduceMotion ||
      NativeMotionPreferences.instance.value.preferCrossFade;
  @override
  void didUpdateWidget(_InboxChatPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focused != widget.focused) _settle();
  }

  void _settle() {
    final target = widget.focused ? 1.0 : 0.0;
    if (reduced) {
      slide.value = target;
    } else {
      slide.animateTo(target, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.ltr
        ? 1.0
        : -1.0;
    return LayoutBuilder(
      builder: (context, bounds) => ClipRect(
        child: AnimatedBuilder(
          animation: slide,
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: widget.chat,
          ),
          builder: (context, chat) => Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: slide.value == 1,
                child: IgnorePointer(
                  ignoring: widget.focused,
                  child: ExcludeSemantics(
                    excluding: widget.focused,
                    child: widget.inbox,
                  ),
                ),
              ),
              Offstage(
                offstage: slide.value == 0,
                child: IgnorePointer(
                  ignoring: !widget.focused,
                  child: ExcludeSemantics(
                    excluding: !widget.focused,
                    child: FractionalTranslation(
                      translation: Offset(direction * (1 - slide.value), 0),
                      child: chat,
                    ),
                  ),
                ),
              ),
              if (widget.focused &&
                  Theme.of(context).platform == TargetPlatform.iOS)
                PositionedDirectional(
                  start: 0,
                  width: 20,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: (_) => slide.stop(),
                    onHorizontalDragUpdate: (event) {
                      slide.value -=
                          direction * event.delta.dx / bounds.maxWidth;
                    },
                    onHorizontalDragCancel: _settle,
                    onHorizontalDragEnd: (event) {
                      final velocity = direction * (event.primaryVelocity ?? 0);
                      if (velocity > 650 ||
                          (velocity >= -650 && slide.value < .65)) {
                        widget.onBack();
                      } else {
                        _settle();
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
