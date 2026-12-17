import 'package:mobile/core/ui/app_typography.dart';
import '../world/user_context.dart';
import '../world/space_choice_sheet.dart';
import 'extraction_details_sheet.dart';
import '../inventory/space_directory.dart';
import '../chat/chat_design.dart';
import '../../core/ui/native_presentation.dart';
import 'extraction_progress_panel.dart' show scanMotion;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/app_theme.dart';
import '../../core/ask_answer.dart';
import '../../core/chat_question.dart';
import '../../core/private_image.dart';

/// One durable FIND draft. No stock is written by toggling or editing a row.
class ChatCaptureCard extends StatefulWidget {
  const ChatCaptureCard({
    super.key,
    required this.api,
    required this.conversationId,
    required this.draft,
    required this.onChanged,
    this.onSaved,
    this.onSpaceCreated,
    this.onChooseSuggestedSpace,
    this.onOpenResource,
    this.onAsk,
    this.disabled = false,
    this.embedded = false,
    this.nativeReviewHost = false,
    this.photo,
    this.reviewHeader,
    this.creationAction,
    this.fixedInventoryId,
    this.fixedSpaceId,
  });
  final ApiClient api;
  final String conversationId;
  final Map<String, dynamic> draft;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final VoidCallback? onSaved, onSpaceCreated;
  final ValueChanged<AskResourceLink>? onOpenResource;
  final ValueChanged<String>? onAsk;
  final Future<void> Function(Future<void> Function() browseSpaces)?
  onChooseSuggestedSpace;
  final bool disabled, embedded, nativeReviewHost;
  final ImageProvider? photo;
  final Widget? reviewHeader;
  final Map<String, dynamic>? creationAction;
  final String? fixedInventoryId, fixedSpaceId;
  @override
  State<ChatCaptureCard> createState() => ChatCaptureCardState();
}

class ChatCaptureCardState extends State<ChatCaptureCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrival;
  late Map<String, dynamic> _draft;
  bool _busy = false, _expanded = false, _choosing = false, _retrySave = false;
  String? _error;
  final _errorKey = GlobalKey();
  Object? _highlightedRow;
  int _visibleRows = 40;
  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _arrival = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ChatCaptureCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft != widget.draft) {
      if (oldWidget.draft['id'] != widget.draft['id']) {
        _highlightedRow = null;
        _retrySave = false;
        _error = null;
        _arrival.forward(from: 0);
      }
      _draft = widget.draft;
    }
  }

  String get _path =>
      '/worlds/${widget.api.worldKey}/conversations/${widget.conversationId}/captures/${_draft['id']}';
  bool get _editable =>
      !_busy && !widget.disabled && _draft['status'] == 'draft';
  List<Map<String, dynamic>> get _rows => (_draft['items'] as List)
      .map((r) => Map<String, dynamic>.from(r as Map))
      .toList();
  void _accept(Map<String, dynamic> response) {
    widget.api.assertCurrentContext();
    if (!mounted) return;
    final value = Map<String, dynamic>.from(response['capture'] as Map);
    setState(() => _draft = value);
    widget.onChanged(value);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || widget.disabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _error = friendlyApiError(error));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = _errorKey.currentContext;
          if (ctx != null) Scrollable.ensureVisible(ctx);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _patch(Map<String, dynamic> changes) => _run(() async {
    _accept(
      await widget.api.collaboration(
        _path,
        method: 'PATCH',
        data: {'revision': _draft['revision'], 'changes': changes},
      ),
    );
  });
  Future<void> _refresh() => _run(() async {
    _accept(await widget.api.collaboration(_path));
  });
  Future<void> _destination({
    bool saveOnCreate = false,
    bool saveOnSelect = false,
  }) => _run(() async {
    final api = widget.api;
    final world = api.worldKey!;
    final draftId = _draft['id'];
    final base = '/worlds/${Uri.encodeComponent(world)}';
    final results = await Future.wait([
      api.collaboration('$base/spaces'),
      api.collaboration('$base/directory'),
    ]);
    api.assertCurrentContext();
    if (!mounted || _draft['id'] != draftId) return;
    final canCreate = results[1]['can_create_space'] == true;
    final choices = <Map<String, dynamic>>[
      for (final group
          in (results[0]['inventories'] as List? ?? []).whereType<Map>())
        if (group['can_edit'] == true && group['inventory_id'] != null)
          for (final space in (group['spaces'] as List? ?? []).whereType<Map>())
            if ((space['id'] ?? space['space_id']) != null)
              {
                'inventory_id': group['inventory_id'],
                'space_id': space['id'] ?? space['space_id'],
                'name': space['name'],
                'group': group['name'],
              },
    ];
    setState(() => _choosing = true);
    try {
      final choice = await showSpaceChoices(
        context,
        title: 'Save to a Space',
        message: choices.isEmpty
            ? canCreate
                  ? 'Create your first Space for these items.'
                  : 'You need edit access to a Space to save these items.'
            : 'Choose where to save your items.',
        choices: [
          if (canCreate)
            (
              value: -1,
              name: 'Create new Space',
              detail: saveOnCreate ? 'Save selected items there' : null,
            ),
          for (final (i, space) in choices.indexed)
            (
              value: i,
              name: space['name'] as String,
              detail: spaceChoiceDetail(
                space['group'] as String? ?? '',
                space['name'] as String,
              ),
            ),
        ],
      );
      if (!mounted || choice == null || _draft['id'] != draftId) return;
      api.assertCurrentContext();
      final target = choice == -1
          ? await createOrganizationSpace(context, api, world)
          : choices[choice];
      if (!mounted || target == null || _draft['id'] != draftId) return;
      api.assertCurrentContext();
      final selected = {
        'inventory_id': target['inventory_id'],
        'space_id': target['space_id'] ?? target['id'],
      };
      if (selected.values.any((value) => value == null)) {
        throw const FormatException(
          'Reopen the Space picker to select the created Space.',
        );
      }
      if (choice == -1) widget.onSpaceCreated?.call();
      try {
        final response = await api.collaboration(
          _path,
          method: 'PATCH',
          data: {'revision': _draft['revision'], 'changes': selected},
        );
        final bound = response['capture'];
        if (bound is! Map ||
            bound['id'] != draftId ||
            bound['space_id'] != selected['space_id'] ||
            bound['inventory_id'] != selected['inventory_id']) {
          throw const FormatException('Choose the destination again.');
        }
        _accept(response);
      } catch (error) {
        if (choice != -1) rethrow;
        throw FormatException(
          'Space created. Choose it again to save your draft. ${friendlyApiError(error)}',
        );
      }
      if (mounted && (choice == -1 ? saveOnCreate : saveOnSelect)) {
        setState(() => _choosing = false);
        await _saveItems();
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  });
  Future<void> _edit(Map<String, dynamic> row) async {
    final item = Map<String, dynamic>.from(row['item'] as Map);
    final values = {
      for (final key in [
        'name',
        'category',
        'quantity',
        'brand',
        'part_number',
        'notes',
      ])
        key: key == 'quantity' && _quantityMissing(row)
            ? ''
            : '${item[key] ?? ''}',
    };
    final form = GlobalKey<FormState>();
    final result = await showChatSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Edit item',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Form(
                      key: form,
                      child: Column(
                        children: [
                          for (final field in [
                            ('name', 'Name'),
                            ('category', 'Category'),
                            ('quantity', 'Quantity'),
                            ('brand', 'Brand'),
                            ('part_number', 'Part number'),
                            ('notes', 'Notes'),
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: TextFormField(
                                initialValue: values[field.$1],
                                onChanged: (text) => values[field.$1] = text,
                                decoration: InputDecoration(
                                  labelText: field.$2,
                                  isDense: true,
                                  floatingLabelBehavior:
                                      FloatingLabelBehavior.always,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                keyboardType: field.$1 == 'quantity'
                                    ? TextInputType.number
                                    : field.$1 == 'notes'
                                    ? TextInputType.multiline
                                    : TextInputType.text,
                                textInputAction: field.$1 == 'notes'
                                    ? TextInputAction.newline
                                    : TextInputAction.next,
                                maxLines: field.$1 == 'notes' ? 3 : 1,
                                validator: (value) {
                                  if (field.$1 == 'quantity') {
                                    if ((value ?? '').trim().isEmpty &&
                                        _quantityMissing(row)) {
                                      return null;
                                    }
                                    final n = int.tryParse(value ?? '');
                                    return n == null || n < 0 || n > 100000
                                        ? 'Enter a quantity from 0 to 100000'
                                        : null;
                                  }
                                  if (['name', 'category'].contains(field.$1) &&
                                      (value ?? '').trim().isEmpty) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    Navigator.pop(ctx, {
                      'index': row['index'],
                      for (final e in values.entries)
                        if (e.key != 'quantity' || e.value.trim().isNotEmpty)
                          e.key: e.key == 'quantity'
                              ? int.parse(e.value)
                              : e.value.trim(),
                    });
                  },
                  child: const Text('Update draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    await _patch({
      'items': [result],
    });
  }

  Future<bool> _duplicates(Map detail) async {
    final links = (detail['resource_links'] as List? ?? [])
        .map(AskResourceLink.parse)
        .whereType<AskResourceLink>()
        .toList();
    setState(() => _choosing = true);
    final choice =
        await showChatSheet<bool>(
          context: context,
          builder: (context) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Possible existing items',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'These items may already be in your inventory. Saving separately creates new records.',
                ),
                for (final link in links)
                  ListTile(
                    leading: const ChatTile(Icons.inventory_2_outlined),
                    title: Text(link.label),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: widget.onOpenResource != null,
                    onTap: () {
                      Navigator.pop(context, false);
                      widget.onOpenResource?.call(link);
                    },
                  ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save separately'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep draft'),
                ),
              ],
            ),
          ),
        ) ??
        false;
    if (mounted) setState(() => _choosing = false);
    return choice;
  }

  bool _quantityMissing(Map<String, dynamic> row) =>
      ((_draft['summary'] as Map?)?['unknown_quantity_indices'] as List? ?? [])
          .contains(row['index']) ||
      (row['item']['scan_evidence'] is Map &&
          ScanEvidence.fromJson(
            Map<String, dynamic>.from(row['item']['scan_evidence']),
          ).quantityMissing);
  List<Map<String, dynamic>> get _missingRows => _rows
      .where((row) => row['selected'] == true && _quantityMissing(row))
      .toList();

  Future<void> _quantity(Map<String, dynamic> row) async {
    final controller = TextEditingController();
    final form = GlobalKey<FormState>();
    final result = await showChatSheet<Map<String, dynamic>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'How many ${row['item']['name']}?',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: AppTypography.medium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      hintText: 'Enter a count',
                    ),
                    validator: (value) {
                      final n = int.tryParse(value ?? '');
                      return n == null || n < 0 || n > 100000
                          ? 'Enter a whole number from 0 to 100000'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate()) {
                        Navigator.pop(ctx, {
                          'index': row['index'],
                          'quantity': int.parse(controller.text),
                        });
                      }
                    },
                    child: const Text('Update quantity'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, {
                      'index': row['index'],
                      'selected': false,
                    }),
                    child: const Text('Leave this item out for now'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    controller.dispose();
    if (!mounted || result == null) return;
    await _patch({
      'items': [result],
    });
  }

  Future<void> saveFromChat() async {
    if (_busy ||
        widget.disabled ||
        !['draft', 'saving'].contains(_draft['status'])) {
      return;
    }
    if (_draft['space_id'] == null) {
      await _destination(saveOnCreate: true, saveOnSelect: true);
      return;
    }
    await _run(_saveItems);
  }

  Map<String, dynamic>? get _creation {
    final action = widget.creationAction;
    final binding = action?['capture_destination'];
    if (_draft['space_id'] != null ||
        binding is! Map ||
        binding['capture_id'] != _draft['id'] ||
        !['pending', 'confirmed'].contains(action?['status'])) {
      return null;
    }
    return action;
  }

  String get _destinationHint => _creation == null
      ? 'Choose where to keep these items.'
      : 'New Space: ${(_creation!['capture_destination'] as Map)['place']}';

  Future<void> _createAndSave() => _run(() async {
    final action = _creation;
    if (action == null) return;
    final response = await widget.api.collaboration(
      '/worlds/${widget.api.worldKey}/structure-actions/${action['id']}',
      method: 'POST',
      data: {'decision': 'confirm', 'supports_task_actions': true},
    );
    widget.api.assertCurrentContext();
    if (!mounted) return;
    final confirmed = response['action'];
    if (confirmed is! Map ||
        confirmed['id'] != action['id'] ||
        confirmed['status'] != 'confirmed') {
      throw const FormatException(
        'Creation could not be confirmed. Retry this same draft.',
      );
    }
    action.addAll(Map<String, dynamic>.from(confirmed));
    widget.onSpaceCreated?.call();
    if (response['capture'] is! Map) {
      throw FormatException(
        response['capture_warning'] is String
            ? response['capture_warning'] as String
            : 'Space created. Refresh the draft and choose it to continue.',
      );
    }
    if ((response['capture'] as Map)['status'] == 'saved') {
      _acceptSave(response, checkDestination: false);
      _confirmSaved();
    } else {
      _accept(response);
      await _saveItems();
    }
  });

  Future<void> _save() async {
    if (_creation != null) {
      await _createAndSave();
    } else if (_draft['space_id'] == null) {
      final choose = widget.onChooseSuggestedSpace;
      if (choose == null) {
        await _destination(saveOnCreate: true);
      } else {
        await choose(() async {
          if (mounted && _editable && _draft['space_id'] == null) {
            await _destination(saveOnCreate: true);
          }
        });
      }
    } else {
      await _run(_saveItems);
    }
  }

  void _acceptSave(
    Map<String, dynamic> response, {
    bool checkDestination = true,
  }) {
    final returned = response['capture'];
    if (returned is! Map ||
        returned['id'] != _draft['id'] ||
        returned['space_id'] == null ||
        returned['inventory_id'] == null ||
        (checkDestination &&
            (returned['space_id'] != _draft['space_id'] ||
                returned['inventory_id'] != _draft['inventory_id'])) ||
        !['saving', 'saved'].contains(returned['status'])) {
      throw const FormatException('Refresh this draft to check its status.');
    }
    final receipt = returned['receipt'];
    if (returned['status'] == 'saved' &&
        (receipt is! Map ||
            receipt['saved_count'] is! int ||
            receipt['review_count'] is! int ||
            (receipt['saved_count'] as int) < 0 ||
            (receipt['review_count'] as int) < 0 ||
            (receipt['saved_count'] as int) + (receipt['review_count'] as int) <
                1 ||
            (receipt['failures'] as List? ?? []).isNotEmpty)) {
      throw const FormatException('Refresh this draft to check its status.');
    }
    _accept(response);
  }

  void _confirmSaved() {
    if (!mounted) return;
    final receipt = _draft['receipt'] as Map;
    final count = receipt['saved_count'] as int;
    final review = receipt['review_count'] as int;
    final message = [
      if (count > 0)
        "$count ${count == 1 ? 'item' : 'items'} saved to ${_draft['location'] ?? 'your Space'}.",
      if (review > 0) '$review sent to Review.',
    ].join(' ');
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(message)));
    widget.onSaved?.call();
  }

  Future<void> _saveItems() async {
    if (widget.fixedSpaceId != null &&
        (_draft['space_id'] != widget.fixedSpaceId ||
            _draft['inventory_id'] != widget.fixedInventoryId)) {
      throw const FormatException(
        'The destination changed. Reopen extraction from its Space.',
      );
    }
    Future<Map<String, dynamic>> send(bool separate) =>
        widget.api.collaboration(
          '$_path/save',
          method: 'POST',
          data: {
            'revision': _draft['revision'],
            'allow_duplicates': separate,
            'confirm_items': true,
          },
        );
    setState(() => _submittingItems = true);
    try {
      Map<String, dynamic> response;
      try {
        response = await send(false);
      } on DioException catch (error) {
        final body = error.response?.data;
        final detail = body is Map ? body['detail'] : null;
        if (detail is! Map || detail['code'] != 'capture_duplicates') rethrow;
        if (!mounted || !await _duplicates(detail)) return;
        response = await send(true);
      }
      _acceptSave(response);
      // Large imports checkpoint each batch on the server. Retry only the frozen
      // draft; partial failures remain visible and never count as a full save.
      while (mounted &&
          _draft['source_kind'] == 'spreadsheet' &&
          _draft['processed_count'] is int &&
          _draft['status'] == 'saving' &&
          ((_draft['receipt'] as Map?)?['failures'] as List? ?? []).isEmpty) {
        final previousCount = _draft['processed_count'] as int;
        response = await send(false);
        _acceptSave(response);
        if (_draft['status'] == 'saving' &&
            _draft['processed_count'] == previousCount) {
          break;
        }
      }
      if (mounted && _draft['status'] == 'saved') _confirmSaved();
    } catch (error) {
      _retrySave = true;
      throw FormatException('Save unconfirmed. ${friendlyApiError(error)}');
    } finally {
      if (mounted) setState(() => _submittingItems = false);
    }
  }

  bool _submittingItems = false;

  Widget _saveLabel(String label) {
    if (!_submittingItems || _choosing) return Text(label);
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 15,
          child: CircularProgressIndicator.adaptive(strokeWidth: 2),
        ),
        SizedBox(width: 8),
        Flexible(child: Text('Saving…')),
      ],
    );
  }

  Widget _errorNotice(BuildContext context) => Semantics(
    key: _errorKey,
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        _error!,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    ),
  );

  void _showSavedItems() {
    showExtractionDetails(
      context,
      _rows,
      itemsConfirmed: _draft['items_confirmed'] == true,
    );
  }

  bool _nativeReviewOpen = false;

  Map<String, dynamic> _nativeReviewModel() {
    final rows = scanDisplayRows(
      _rows,
      missing: _missingRows.map((r) => r['index']).toSet(),
    );
    final selected = rows.where((r) => r['selected'] == true).length;
    return {
      'title': 'Review scan',
      'large': true,
      'opaque': true,
      'dark': Theme.of(context).brightness == Brightness.dark,
      'sections': [
        {
          'rows': [
            if (rows.isNotEmpty)
              {
                'id': 'all',
                'title': selected == rows.length ? 'Uncheck all' : 'Select all',
                'close': false,
              },
            {
              'id': 'details',
              'title': 'View photo and edit items',
              'symbol': 'photo',
              'disclosure': true,
            },
            if (selected > 0)
              {
                'id': 'save',
                'symbol': 'tray.and.arrow.down',
                'title': _draft['space_id'] == null
                    ? 'Choose a Space'
                    : 'Save to ${_draft['location']}',
                'disclosure': true,
              },
          ],
          'footer': _draft['space_id'] == null
              ? 'Choose a Space to save the selected items.'
              : null,
        },
        {
          'title': '$selected of ${rows.length} selected',
          'rows': [
            for (final row in rows)
              {
                'id': 'toggle-${row['index']}',
                'title': scanDisplayName(row),
                'subtitle': [
                  if (_quantityMissing(row))
                    'Quantity needs review'
                  else
                    'Qty ${row['item']['quantity']}',
                  if (scanUnknown(row)) 'Needs review',
                  if (scanDetail(row).isNotEmpty) scanDetail(row),
                ].join(' · '),
                'checked': row['selected'] == true,
                'close': false,
              },
          ],
        },
      ],
      if (_error != null) 'error': _error,
    };
  }

  Future<void> presentPhotoReview() async {
    if (_nativeReviewOpen || !_editable) return;
    _nativeReviewOpen = true;
    final draftId = _draft['id'];
    try {
      while (mounted && _editable && _draft['id'] == draftId) {
        if (!mounted) return;
        final result = await NativePresentation.show(
          context,
          model: _nativeReviewModel(),
          onAction: (id, _) async {
            if (!mounted || !_editable || _draft['id'] != draftId) {
              return {'error': 'Reopen this scan.'};
            }
            final rows = _rows;
            final selectAll = rows.any((r) => r['selected'] != true);
            final changes = [
              for (final row in rows)
                if (id == 'all' || id == 'toggle-${row['index']}')
                  {
                    'index': row['index'],
                    'selected': id == 'all'
                        ? selectAll
                        : row['selected'] != true,
                  },
            ];
            if (changes.isNotEmpty) await _patch({'items': changes});
            return mounted ? _nativeReviewModel() : {};
          },
        );
        if (!mounted || !_editable || _draft['id'] != draftId) return;
        if (result?['error'] != null || result?['action'] == 'details') {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (ctx) => Scaffold(
                appBar: AppBar(title: const Text('Scan details')),
                body: SafeArea(
                  child: ChatCaptureCard(
                    api: widget.api,
                    conversationId: widget.conversationId,
                    draft: _draft,
                    embedded: true,
                    photo: widget.photo,
                    reviewHeader: widget.reviewHeader,
                    fixedInventoryId: widget.fixedInventoryId,
                    fixedSpaceId: widget.fixedSpaceId,
                    onSpaceCreated: widget.onSpaceCreated,
                    onChanged: (draft) {
                      if (mounted) setState(() => _draft = draft);
                      widget.onChanged(draft);
                    },
                    onSaved: () {
                      Navigator.of(ctx).pop();
                      widget.onSaved?.call();
                    },
                  ),
                ),
              ),
            ),
          );
          if (result?['error'] != null) return;
        } else if (result?['action'] == 'save') {
          await _save();
        } else {
          return;
        }
      }
    } finally {
      _nativeReviewOpen = false;
    }
  }

  String _selectionStatus(int selected, int total) {
    if (_draft['status'] != 'saving') {
      if (widget.onChooseSuggestedSpace != null &&
          total == 1 &&
          selected == 1) {
        return 'Not saved yet';
      }
      return '$selected of $total selected · Not saved yet';
    }
    final receipt = _draft['receipt'] as Map?;
    if (receipt == null) return 'Save awaiting confirmation';
    final saved = receipt['saved_count'] as int? ?? 0;
    final review = receipt['review_count'] as int? ?? 0;
    return [
      '$saved saved',
      if (review > 0) '$review sent to Review',
      if (selected > saved + review) '${selected - saved - review} remaining',
    ].join(' · ');
  }

  Widget _photoReview(BuildContext context) {
    final rows = scanDisplayRows(
      _rows,
      missing: _rows.where(_quantityMissing).map((r) => r['index']).toSet(),
    );
    final selected = rows.where((r) => r['selected'] == true).length;
    final unknown = rows.where(scanUnknown).length;
    final firstUnknown = rows.indexWhere(scanUnknown);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final secondary = dark ? const Color(0xff98989f) : const Color(0xff6c6c70);
    final primary = dark ? Colors.white : Colors.black;
    final saving = _draft['status'] == 'saving';
    final receipt = _draft['receipt'] as Map?;
    final status = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.embedded) ...[
                const Text('Auto Extract', style: TextStyle(fontSize: 17)),
                const SizedBox(height: 4),
              ],
              Text(
                _selectionStatus(selected, rows.length),
                style: TextStyle(fontSize: 13, color: secondary),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Refresh extraction',
          onPressed: _busy || widget.disabled ? null : _refresh,
          icon: const Icon(Icons.refresh, size: 20),
        ),
      ],
    );
    final footer = Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: dark
                ? primary.withValues(alpha: .08)
                : AppTheme.border(context),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_draft['space_id'] != null)
            Row(
              children: [
                Text('Save to', style: TextStyle(color: secondary)),
                const SizedBox(width: 8),
                Flexible(
                  child: TextButton.icon(
                    onPressed: _editable && widget.fixedSpaceId == null
                        ? _destination
                        : null,
                    icon: const Icon(Icons.folder_outlined, size: 18),
                    label: Text('${_draft['location']}'),
                  ),
                ),
              ],
            ),
          if (_missingRows.isNotEmpty || _draft['space_id'] == null)
            Text(
              _missingRows.isNotEmpty
                  ? 'Save as-is or edit quantities. Uncounted items keep 1 as a placeholder.'
                  : _destinationHint,
              style: TextStyle(fontSize: 13.5, color: secondary),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || widget.disabled || selected == 0 ? null : _save,
            style:
                FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: dark ? Colors.black : Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 15),
                ).copyWith(
                  backgroundBuilder: (_, _, child) =>
                      child ?? const SizedBox.shrink(),
                ),
            child: _saveLabel(
              saving || _retrySave
                  ? 'Retry save safely'
                  : _draft['space_id'] == null
                  ? (_creation != null
                        ? 'Create Space & save items'
                        : 'Choose a Space')
                  : 'Save items',
            ),
          ),
          if (_error != null) _errorNotice(context),
          if (receipt != null) ...[
            for (final failure in receipt['failures'] as List? ?? [])
              Text(
                friendlyApiError(
                  FormatException('${failure['reason'] ?? 'Retry this item.'}'),
                ),
              ),
            for (final link
                in (receipt['resource_links'] as List? ?? [])
                    .map(AskResourceLink.parse)
                    .whereType<AskResourceLink>())
              TextButton(
                onPressed: widget.onOpenResource == null
                    ? null
                    : () => widget.onOpenResource!(link),
                child: Text('Open ${link.label}'),
              ),
          ],
        ],
      ),
    );
    Widget reviewStatus() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        status,
        if (rows.length > 1)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _editable
                    ? () => _patch({
                        'items': [
                          for (final row in rows)
                            {
                              'index': row['index'],
                              'selected': selected != rows.length,
                            },
                        ],
                      })
                    : null,
                child: Text(
                  selected == rows.length ? 'Uncheck all' : 'Select all',
                ),
              ),
              if (unknown > 0)
                TextButton(
                  onPressed:
                      _editable &&
                          rows.any(
                            (r) => scanUnknown(r) && r['selected'] == true,
                          )
                      ? () => _patch({
                          'items': [
                            for (final row in rows.where(scanUnknown))
                              {'index': row['index'], 'selected': false},
                          ],
                        })
                      : null,
                  child: const Text('Uncheck unknown items'),
                ),
            ],
          ),
      ],
    );
    Widget rowAt(int index) {
      final row = rows[index];
      final item = row['item'] as Map;
      final name = scanDisplayName(row);
      final detail = scanDetail(row);
      final confidence = scanConfidence(row);
      final certainty = confidence == null
          ? null
          : confidence >= .85
          ? 'Confident'
          : confidence >= .6
          ? 'Likely'
          : 'Not sure';
      final color = confidence != null && confidence >= .85
          ? const Color(0xff34c759)
          : confidence != null && confidence >= .6
          ? const Color(0xffe3b45c)
          : const Color(0xff8e8e93);
      final needsReview =
          (item['scan_evidence'] as Map?)?['needs_review'] == true;
      final category = (item['category']?.toString() ?? '')
          .split('>')
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .lastOrNull;
      final info = [
        if (category != null) category,
        if (_quantityMissing(row))
          'Quantity needed'
        else
          "Qty ${item['quantity']}",
      ].join(' · ');
      final url = item['image_url'];
      final hasImageUrl = url is String && url.isNotEmpty;
      final hasPhoto = widget.photo != null || hasImageUrl;
      final thumbnail = hasImageUrl
          ? PrivateImage(
              url,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _thumbnailFallback(),
            )
          : _thumbnailFallback();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (index == firstUnknown)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
              child: Text(
                unknown == 1
                    ? 'Not sure about this one'
                    : 'Not sure about these',
                style: TextStyle(fontSize: 12, color: secondary),
              ),
            ),
          Semantics(
            container: true,
            explicitChildNodes: true,
            label:
                '${index + 1}. $name. $detail. $info${certainty == null ? '' : '. $certainty'}${needsReview ? '. Needs Review' : ''}',
            child: Material(
              color: _highlightedRow == row['index']
                  ? primary.withValues(alpha: .06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: ValueKey('scan-row-${row['index']}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _highlightedRow = row['index']),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 52,
                        child: Checkbox(
                          key: ValueKey('scan-select-${row['index']}'),
                          semanticLabel: '$name selected',
                          value: row['selected'] == true,
                          fillColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? primary
                                : Colors.transparent,
                          ),
                          checkColor: dark ? Colors.black : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                          onChanged: !_editable
                              ? null
                              : (value) => _patch({
                                  'items': [
                                    {'index': row['index'], 'selected': value},
                                  ],
                                }),
                        ),
                      ),
                      if (hasPhoto)
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: thumbnail,
                            ),
                            if (rows.length > 1)
                              Positioned(
                                top: -4,
                                left: -4,
                                child: ExcludeSemantics(
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 19,
                                      minHeight: 19,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${index + 1}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: dark
                                            ? Colors.black
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExcludeSemantics(
                              child: Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            if (detail.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: ExcludeSemantics(
                                  child: Text(
                                    detail,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.25,
                                      color: primary.withValues(alpha: .78),
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: ExcludeSemantics(
                                child: Text(
                                  info,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: secondary,
                                  ),
                                ),
                              ),
                            ),
                            if (certainty != null || needsReview)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Wrap(
                                  spacing: 7,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (certainty != null)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            certainty,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (needsReview)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xffe3b45c,
                                          ).withValues(alpha: dark ? .14 : .20),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          'Needs Review',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: dark
                                                ? const Color(0xffe3b45c)
                                                : const Color(0xff8a5a00),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            if (_quantityMissing(row) &&
                                row['selected'] == true)
                              TextButton(
                                onPressed: _editable
                                    ? () => _quantity(row)
                                    : null,
                                child: const Text('Add quantity'),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: IconButton(
                          tooltip: 'Edit $name',
                          key: ValueKey('scan-edit-${row['index']}'),
                          onPressed: _editable ? () => _edit(row) : null,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget list({required bool bounded}) => ListView.builder(
      key: const Key('extraction-preview-scroll'),
      shrinkWrap: !bounded,
      physics: bounded ? null : const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: (rows.isEmpty ? 1 : rows.length) + 1,
      itemBuilder: (_, offset) {
        if (offset == 0) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.reviewHeader != null) widget.reviewHeader!,
              reviewStatus(),
            ],
          );
        }
        final i = offset - 1;
        return rows.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'No items were detected. Try a closer, well-lit photo.',
                ),
              )
            : i >= 4 || MediaQuery.disableAnimationsOf(context)
            ? rowAt(i)
            : FadeTransition(
                // Stagger the initially visible rows only. Offscreen rows and all
                // controls remain immediately usable, even with a long scan.
                opacity: _arrival.drive(
                  CurveTween(
                    curve: Interval(
                      i * 250 / 1200,
                      (i * 250 + 450) / 1200,
                      curve: scanMotion,
                    ),
                  ),
                ),
                child: rowAt(i),
              );
      },
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final pin =
            bounds.hasBoundedHeight &&
            bounds.maxHeight >= 220 &&
            MediaQuery.textScalerOf(context).scale(16) < 28 &&
            _error == null;
        if (pin) {
          return Column(
            children: [
              Expanded(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [
                      0,
                      ((rect.height - 18) / rect.height).clamp(0.0, 1.0),
                      1,
                    ],
                  ).createShader(rect),
                  child: list(bounded: true),
                ),
              ),
              footer,
            ],
          );
        }
        return SingleChildScrollView(
          key: const Key('extraction-preview-scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.reviewHeader != null) widget.reviewHeader!,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: reviewStatus(),
              ),
              for (var i = 0; i < rows.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: rowAt(i),
                ),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No items were detected. Try a closer, well-lit photo.',
                  ),
                ),
              footer,
            ],
          ),
        );
      },
    );
  }

  Widget _thumbnailFallback() => widget.photo == null
      ? const SizedBox(width: 52, height: 52, child: Icon(Icons.image_outlined))
      : Image(
          image: widget.photo!,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.image_outlined),
          ),
        );

  @override
  Widget build(BuildContext context) {
    if (widget.nativeReviewHost) return const SizedBox.shrink();
    final photo = !['text', 'spreadsheet'].contains(_draft['source_kind']);
    if (photo && _draft['status'] != 'saved') {
      final review = _photoReview(context);
      return widget.embedded
          ? review
          : ChatCard(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: review,
            );
    }
    final rows = _rows;
    final selected = rows.where((r) => r['selected'] == true).length;
    final receipt = _draft['receipt'] as Map?;
    final saved = _draft['status'] == 'saved';
    final saving = _draft['status'] == 'saving';
    final links = (receipt?['resource_links'] as List? ?? [])
        .map(AskResourceLink.parse)
        .whereType<AskResourceLink>()
        .toList();
    final destination =
        AskResourceLink.parse({
          'kind': 'space',
          'id': _draft['space_id'],
          'inventory_id': _draft['inventory_id'],
          'label': _draft['location'],
          'href':
              'findez://space/${_draft['inventory_id']}/${_draft['space_id']}',
        }) ??
        links.where((link) => link.kind == 'space').firstOrNull;
    final savedCount = receipt?['saved_count'] ?? 0;
    final reviewCount = receipt?['review_count'] ?? 0;
    final singleItem = saved && savedCount == 1 && selected == 1
        ? rows.firstWhere((r) => r['selected'] == true)['item'] as Map
        : null;
    final user = UserContext.of(context);
    final itemLabel = links
        .where((link) => link.kind == 'item')
        .firstOrNull
        ?.label;
    final question = itemLabel != null
        ? user.questionAboutItem(itemLabel)
        : destination != null
        ? user.questionAbout(destination.label)
        : null;
    final receiptDetail = [
      if (singleItem != null)
        "${singleItem['name']} · Qty ${singleItem['quantity']}"
      else if (savedCount != 0)
        "$savedCount ${savedCount == 1 ? 'item' : 'items'} saved",
      if (reviewCount != 0) '$reviewCount in Review',
    ].join(' · ');
    final review = <Widget>[
      if (saved)
        Semantics(
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: savedCount > 0
                    ? const ChatSuccess()
                    : Icon(
                        Icons.inbox_outlined,
                        size: 30,
                        color: AppTheme.textSecondary(context),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      savedCount > 0
                          ? "Saved to ${_draft['location'] ?? 'your Space'}"
                          : 'Sent to Review',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      receiptDetail,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )
      else ...[
        Row(
          children: [
            if (!widget.embedded) ...[
              const ChatTile(Icons.inventory_2_outlined),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                widget.embedded
                    ? _selectionStatus(selected, rows.length)
                    : _draft['source_kind'] == 'text'
                    ? 'Inventory draft'
                    : 'Auto Extract',
                style: TextStyle(
                  fontSize: widget.embedded ? 13 : 17,
                  color: widget.embedded
                      ? AppTheme.textSecondary(context)
                      : null,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh extraction',
              onPressed: _busy || widget.disabled ? null : _refresh,
              icon: const Icon(Icons.refresh, size: 20),
            ),
          ],
        ),
        if (!widget.embedded)
          Text(
            _selectionStatus(selected, rows.length),
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: 13,
            ),
          ),
      ],
      if (!saved && rows.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('No items were detected. Try a closer, well-lit photo.'),
        ),
      for (final row
          in (saved
              ? <Map<String, dynamic>>[]
              : _expanded
              ? rows.take(_visibleRows)
              : rows.take(4))) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .035),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!saved)
                Checkbox(
                  value: row['selected'] == true,
                  onChanged: !_editable
                      ? null
                      : (value) => _patch({
                          'items': [
                            {'index': row['index'], 'selected': value},
                          ],
                        }),
                ),
              if (row['item']['image_url'] is String)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: PrivateImage(
                    row['item']['image_url'],
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(Icons.image_outlined),
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row['item']['name'] as String,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: AppTypography.medium,
                        height: 1.25,
                      ),
                    ),
                    Text(
                      _quantityMissing(row)
                          ? '${row['item']['category']} · Quantity needed'
                          : '${row['item']['category']} · Qty ${row['item']['quantity']}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    if (_quantityMissing(row) && row['selected'] == true)
                      TextButton(
                        onPressed: _editable ? () => _quantity(row) : null,
                        child: const Text('Add quantity'),
                      ),
                    if ((row['item']['scan_evidence']
                            as Map?)?['needs_review'] ==
                        true)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Needs Review',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: AppTypography.regular,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (!saved)
                IconButton(
                  tooltip: 'Edit ${row['item']['name']}',
                  onPressed: _editable ? () => _edit(row) : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
            ],
          ),
        ),
      ],
      if (!saved && rows.length > 4)
        TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'Show fewer' : 'Show all ${rows.length} items',
          ),
        ),
      if (!saved && _expanded && rows.length > _visibleRows)
        TextButton(
          onPressed: () => setState(() => _visibleRows += 40),
          child: const Text('Show more items'),
        ),
    ];
    final actions = <Widget>[
      if (!saved) ...[
        const SizedBox(height: 12),
        if (_creation != null || _draft['space_id'] != null)
          TextButton.icon(
            onPressed: _editable && widget.fixedSpaceId == null
                ? _destination
                : null,
            icon: const Icon(Icons.folder_outlined, size: 18),
            label: Text(
              _draft['space_id'] == null
                  ? (_creation != null
                        ? 'Choose another Space'
                        : 'Choose a Space')
                  : '${_draft['location']}',
            ),
          ),
        if (_missingRows.isNotEmpty ||
            _creation != null ||
            _draft['space_id'] != null)
          Text(
            _missingRows.isNotEmpty
                ? 'Save as-is or edit quantities. Uncounted items keep 1 as a placeholder.'
                : _draft['space_id'] == null
                ? _destinationHint
                : saving
                ? 'Destination: ${_draft['location']}.'
                : 'Ready to save to ${_draft['location']}.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy || widget.disabled || selected == 0 ? null : _save,
          child: _saveLabel(
            saving || _retrySave
                ? 'Retry save safely'
                : _draft['space_id'] == null
                ? (_creation != null
                      ? 'Create Space & save items'
                      : 'Choose a Space')
                : 'Save items',
          ),
        ),
      ],
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _errorNotice(context),
        ),
      if (receipt != null) ...[
        for (final failure in receipt['failures'] as List? ?? [])
          Text(
            friendlyApiError(
              FormatException('${failure['reason'] ?? 'Retry this item.'}'),
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            if (destination != null && widget.onOpenResource != null)
              TextButton.icon(
                onPressed: () => widget.onOpenResource!(destination),
                icon: const Icon(Icons.folder_outlined, size: 17),
                label: Text('Open ${destination.label}'),
              ),
            if (saved &&
                savedCount > 0 &&
                question != null &&
                widget.onAsk != null)
              TextButton(
                onPressed: widget.disabled
                    ? null
                    : () => widget.onAsk!(question),
                child: Text(question),
              ),
            if (saved && selected > 0)
              TextButton(
                onPressed: _showSavedItems,
                child: Text(
                  selected == 1
                      ? 'Item details'
                      : 'View $selected extracted items',
                ),
              ),
          ],
        ),
      ],
    ];
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [...review, ...actions],
    );
    if (widget.embedded) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final pinActions =
              constraints.hasBoundedHeight &&
              constraints.maxHeight >= 380 &&
              _error == null &&
              MediaQuery.textScalerOf(context).scale(16) < 28;
          final scroll = SingleChildScrollView(
            key: const Key('extraction-preview-scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: pinActions
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: review,
                  )
                : content,
          );
          if (!pinActions) return scroll;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: scroll),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .08),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: actions,
                ),
              ),
            ],
          );
        },
      );
    }
    return ChatCard(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: content,
    );
  }
}

/// Presentation only. The protocol's original `index` is the stable row ID;
/// never replace it with the sorted position or mutate the draft's items.
double? scanConfidence(Map row) {
  final item = row['item'] as Map;
  final raw =
      (item['scan_evidence'] as Map?)?['identity_confidence'] ??
      item['confidence'];
  final value = raw is num ? raw.toDouble() : double.tryParse('$raw');
  return value != null && value.isFinite && value >= 0 && value <= 1
      ? value
      : null;
}

bool scanUnknown(Map row) {
  final name = '${(row['item'] as Map)['name'] ?? ''}'.trim().toLowerCase();
  final confidence = scanConfidence(row);
  return name.isEmpty ||
      RegExp(
        r'^(unknown|unidentified|unrecognized|unrecognised)(\b|_)',
      ).hasMatch(name) ||
      RegExp(r'^(object|item)(?:\s+\d+)?[.!?]?$').hasMatch(name) ||
      (confidence != null && confidence < .5);
}

String scanDisplayName(Map row) {
  final name = '${(row['item'] as Map)['name'] ?? ''}';
  return name.trim().isEmpty ? 'Unknown item' : name;
}

String scanDetail(Map row) {
  final item = row['item'] as Map;
  final values = [
    item['brand'] ?? item['maker'],
    item['model'],
    item['color'] ?? item['colour'],
    item['material'],
    item['size'] ?? item['dimensions'],
    item['condition'],
    item['description'],
    item['notes'],
    item['what_it_is'],
  ];
  return values
      .where((v) => v != null && '$v'.trim().isNotEmpty)
      .map((v) => '$v')
      .join(' · ');
}

List<Map<String, dynamic>> scanDisplayRows(
  List<Map<String, dynamic>> rows, {
  Set<Object?> missing = const {},
}) {
  int group(Map row) {
    final item = row['item'] as Map;
    final evidence = item['scan_evidence'] as Map? ?? {};
    if (missing.contains(row['index']) ||
        item['quantity'] == null ||
        '${item['category'] ?? ''}'.trim().isEmpty ||
        evidence['quantity_basis'] == 'unknown') {
      return 2;
    }
    if (evidence['needs_review'] == true ||
        (evidence['warnings'] as List? ?? []).isNotEmpty ||
        (evidence['review_reasons'] as List? ?? []).isNotEmpty) {
      return 1;
    }
    return 0;
  }

  final indexed = rows.indexed.toList();
  indexed.sort((a, b) {
    final unknown = (scanUnknown(a.$2) ? 1 : 0).compareTo(
      scanUnknown(b.$2) ? 1 : 0,
    );
    if (unknown != 0) return unknown;
    final ac = scanConfidence(a.$2), bc = scanConfidence(b.$2);
    if (ac != null && bc != null) {
      final score = bc.compareTo(ac);
      return score != 0 ? score : a.$1.compareTo(b.$1);
    }
    if (ac != null || bc != null) return ac != null ? -1 : 1;
    if (scanUnknown(a.$2)) return a.$1.compareTo(b.$1);
    final flags = group(a.$2).compareTo(group(b.$2));
    return flags != 0 ? flags : a.$1.compareTo(b.$1);
  });
  return indexed.map((r) => r.$2).toList();
}
