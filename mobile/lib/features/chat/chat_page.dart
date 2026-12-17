import '../world/inventory_goals.dart';
import 'chat_design.dart';
import '../world/user_context.dart';
import '../world/inventory_inbox.dart';
import 'native_scan_progress.dart';
import '../world/first_space.dart';
import '../scan/native_scan_camera.dart';
import '../../core/ui/native_presentation.dart';
import '../../core/ui/native_menu_button.dart';
import '../../core/chat_question.dart';
import 'chat_question_sheet.dart';
import 'voice_composer_session.dart';
import 'voice_composer_panel.dart' show voiceCurve;
import '../../core/ui/photo_source_sheet.dart';
import 'extraction_progress_panel.dart';
import 'scan_region.dart';
import 'message_actions.dart';
import '../../core/first_camera_hint.dart';
import 'chat_progress.dart';
import 'voice_capture.dart';
import 'chat_history_sheet.dart';
import 'dart:math' as math;
import 'chat_photo_attachment_card.dart';
import '../../core/chat_source.dart';
import '../../core/spreadsheet_receipt.dart';
import 'chat_source_menu.dart';
import 'native_chat_menu_button.dart';
import 'chat_context_picker.dart';
import 'assistant_connections_page.dart';
import '../scan/import_sheet_page.dart';
import '../scan/space_barcode_flow.dart';
import 'chat_viewport.dart';
import '../notifications/notification_bell.dart';
import 'package:flutter/services.dart';
import 'chat_capture_card.dart';
import '../world/world_composer.dart';
import '../world/world_action_card.dart';
import '../../core/app_theme.dart';
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import '../../core/ui/liquid_surface.dart';
import 'package:dio/dio.dart' as dio;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/config.dart';
import '../../core/restock_plan.dart';
import '../../core/ask_answer.dart';
import '../../core/chat_item_action.dart';
import '../../core/ui/glass_card.dart';
import '../../core/ui/frosted_surface.dart';
import 'ask_answer_view.dart';
import '../scan/scan_page.dart';
import 'package:mobile/core/ui/app_text.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.api,
    this.inboxChat = false,
    this.welcome,
    this.assistantId,
    this.onBindAssistant,
    this.onSetupDone,
    this.onResumeReady,
    this.registerForgetChat,
    this.registerInboxBack,
    this.onLeaveDraft,
    this.importReceipts = const [],
    this.registerSpaceQuestion,
    this.onInventoryMutated,
    this.initialMessage,
    this.initialDraft,
    this.onMessageSent,
    this.onProfileTap,
    this.onScanTap,
    this.onOpenInventory,
    this.inPageView = false,
    this.onRegisterReset,
    this.onRegisterOpenHistory,
    this.onRegisterScan,
    this.onFirstSpaceStart,
    this.registerFirstSpaceFocus,
    this.onRegisterAnnouncementIdle,
    this.onChatStateChanged,
    this.onBack,
    this.pageController,
    this.onOpenDestination,
    this.photoPicker,
    this.voiceRecorder,
    this.worldHeading,
    this.onCaptureAction,
    this.contextual = false,
    this.initialSource,
    this.onInitialSourceReady,
  });

  final List<SpreadsheetReceipt> importReceipts;
  final ValueChanged<ValueChanged<String>>? registerSpaceQuestion;
  final bool inboxChat;
  final Widget Function(bool empty)? welcome;
  final String? assistantId;
  final ValueChanged<String?>? onBindAssistant;
  final ValueChanged<FirstSpaceAction>? onSetupDone;
  final void Function(Future<bool> Function(String?, bool, [String?]))?
  onResumeReady;
  final void Function(ValueChanged<String>)? registerForgetChat;
  final void Function(VoidCallback)? registerInboxBack;
  final ValueChanged<String?>? onLeaveDraft;
  final bool contextual;
  final String? worldHeading;
  final VoidCallback? onFirstSpaceStart;
  final ValueChanged<VoidCallback>? registerFirstSpaceFocus;
  final ChatSource? initialSource;
  final VoidCallback? onInitialSourceReady;
  final Future<void> Function(String)? onCaptureAction;
  final VoiceRecorder? voiceRecorder;
  final ApiClient api;
  final VoidCallback? onInventoryMutated;
  final String? initialMessage, initialDraft;
  final VoidCallback? onMessageSent;
  final VoidCallback? onProfileTap;
  final VoidCallback? onScanTap;
  final VoidCallback? onOpenInventory;
  final bool inPageView;
  final void Function(VoidCallback)? onRegisterReset;
  final void Function(Future<void> Function())? onRegisterOpenHistory;
  final void Function(VoidCallback)? onRegisterScan;
  final void Function(bool Function())? onRegisterAnnouncementIdle;
  final void Function(bool hasMessages)? onChatStateChanged;
  final VoidCallback? onBack;
  final PageController? pageController;
  final Future<void> Function(Map<String, dynamic>)? onOpenDestination;
  final Future<AskPhoto?> Function(bool camera)? photoPicker;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        double dot(double phase) {
          final v = (t + phase) % 1.0;
          return 0.35 + (0.65 * (1.0 - (2.0 * (v - 0.5)).abs()));
        }

        final color = inventoryBlue(context);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Dot(opacity: dot(0.0), color: color),
            const SizedBox(width: 6),
            _Dot(opacity: dot(0.2), color: color),
            const SizedBox(width: 6),
            _Dot(opacity: dot(0.4), color: color),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.opacity, required this.color});

  final double opacity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

enum _UploadKind { image, document, file }

class _IntentItem {
  const _IntentItem({required this.name, required this.qty, this.all = false});

  final String name;
  final int qty;
  final bool all;
}

class _AiIntent {
  const _AiIntent({required this.action, required this.items, this.query});

  final String action;
  final List<_IntentItem> items;
  final String? query;
}

class _ChatSession {
  static final _ChatSession _instance = _ChatSession._internal();
  static final _scope = AskSessionScope();
  factory _ChatSession() {
    final owner = Supabase.instance.client.auth.currentUser?.id;
    if (_scope.selectAccount(owner)) {
      _instance.messages.clear();
      _instance.hasStarted = false;
      _instance.conversationId = null;
    }
    return _instance;
  }
  _ChatSession._internal();

  List<_ChatMessage> messages = [];
  bool hasStarted = false;
  String? conversationId;
}

class _ChatPageState extends State<ChatPage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;
  late final TextEditingController _controller;
  final _focusNode = FocusNode();
  // Keep the active text input connected as onboarding and keyboard layouts swap.
  final _landingComposerKey = GlobalKey();
  bool _firstChatHint = false;
  static const _firstSpaceLift = 60.0;
  bool _pendingFirstSpaceReturn = false;
  int _firstSpaceReturnGeneration = 0;
  final Map<String, Map<String, dynamic>> _responseRatings = {};
  Future<void> _loadRatings(String conversationId) async {
    try {
      final result = await widget.api.collaboration(
        '/response-feedback',
        query: {'conversation_id': conversationId},
      );
      widget.api.assertCurrentContext();
      if (!mounted || _currentConversationId != conversationId) return;
      setState(() {
        for (final row in (result['ratings'] as List? ?? const [])) {
          final value = Map<String, dynamic>.from(row as Map);
          final id = value['message_id'] as String;
          if ((value['revision'] as int) >=
              (_responseRatings[id]?['revision'] as int? ?? 0)) {
            _responseRatings[id] = value;
          }
        }
      });
    } catch (_) {
      /* Optional ratings must not prevent reading chat. */
    }
  }

  final _scrollController = ScrollController();

  bool _worldHome = true;
  bool _sending = false;
  String? _progress;
  late final _ChatSession _session;
  int _requestGeneration = 0;
  int _conversationLoad = 0;
  bool _openingInboxThread = false;
  final _answeredQuestions = <String>{};
  bool _questionOpen = false;
  final List<ChatSource> _sources = [];
  bool _sourceMenuOpen = false;
  StreamIterator<AiStreamEvent>? _activeReply;
  StreamIterator<AiStreamEvent>? _activeScan;
  int _scanGeneration = 0;
  String? _scanProgress;
  bool _scanConversationReady = false;

  // Conversation history
  String? get _currentConversationId => _session.conversationId;
  late bool _assistantThread;
  String _threadTitle = 'New chat';
  set _currentConversationId(String? value) {
    final newAssistant =
        widget.inboxChat &&
        _assistantThread &&
        value != null &&
        _session.conversationId == null &&
        widget.assistantId == null;
    _session.conversationId = value;
    if (newAssistant) widget.onBindAssistant?.call(value);
  }

  bool _historyOpen = false;

  final _nativeScanCamera = NativeScanCamera();
  Timer? _phaseTimer1;
  Timer? _phaseTimer2;
  Timer? _firstTokenFallbackTimer;
  final Map<String, GlobalKey<ChatCaptureCardState>> _captureKeys = {};
  final Set<int> _replyHaptics = {};
  final Set<String> _actionReplyIds = {};
  final Queue<String> _queuedFollowUps = Queue();
  bool _canQueueFollowUp = false;

  Timer? _fakeTypingTimer;
  int _fakeTypingAssistantIndex = -1;

  List<InventoryItem>? _inventorySnapshot;

  final List<String> _pendingAttachments = [];
  AskPhoto? _photo;
  // Display-only reference; never sent as a second scan request.
  ImageProvider? _previewPhoto;
  Map<String, dynamic>? _previewDraft;
  bool _scanningPreview = false;
  bool _scannerReviewOpen = false;
  VoidCallback? _scannerRetry;
  List<ScanRegion> _scanRegions = const [];
  bool _savingCapture = false;
  final _previewKey = GlobalKey<ChatCaptureCardState>();
  bool _pickingPhoto = false;
  String? _cameraHintOwner;
  bool get _cameraHint =>
      _cameraHintOwner != null && _cameraHintOwner == widget.api.accountId;
  Future<void> _loadCameraHint() async {
    final owner = widget.api.accountId;
    if (owner == null) return;
    final pending = await FirstCameraHint.pending(owner);
    if (mounted && widget.api.accountId == owner) {
      setState(() => _cameraHintOwner = pending ? owner : null);
    }
  }

  Future<void> _firstCamera() => _attachPhoto(source: true, autoExtract: true);

  Future<bool> _consumeCameraHint() async {
    if (!_cameraHint) return true;
    final owner = widget.api.accountId!;
    try {
      await FirstCameraHint.consume(owner);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not remember this preference. Please try again.',
            ),
          ),
        );
      }
      return false;
    }
    if (!mounted || widget.api.accountId != owner) return false;
    setState(() => _cameraHintOwner = null);
    return true;
  }

  String? _voiceOwner;
  ApiClient? _voiceApi;
  late final VoiceComposerSession _voice = VoiceComposerSession(
    recorder:
        widget.voiceRecorder ??
        DeviceVoiceRecorder(
          transcribe: (wav, cancel) async {
            final api = _voiceApi;
            if (api == null ||
                api.accountId != _voiceOwner ||
                !identical(api, widget.api)) {
              throw SessionExpiredException();
            }
            return api.transcribeVoice(wav, cancelToken: cancel);
          },
        ),
    onSend: (words, duration) {
      if (!mounted ||
          _sending ||
          widget.api.accountId != _voiceOwner ||
          !identical(widget.api, _voiceApi)) {
        return;
      }
      widget.api.assertCurrentContext();
      unawaited(_submit(words, voiceDuration: duration));
    },
  )..addListener(_voiceChanged);
  bool get _isListening => _voice.active;
  bool _voiceWasActive = false;
  String? _voiceError;
  void _voiceChanged() {
    if (!mounted) return;
    if (_voice.active != _voiceWasActive || _voiceError != _voice.errorText) {
      _voiceWasActive = _voice.active;
      _voiceError = _voice.errorText;
      setState(() {});
    }
  }

  Widget _voiceDimmed(Widget child) => IgnorePointer(
    ignoring: _voice.active,
    child: AnimatedOpacity(
      opacity: _voice.active ? .28 : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      curve: voiceCurve,
      child: child,
    ),
  );

  List<DocumentEntry>? _pendingDocChoices;

  static const _fallbackNoResponse = 'Hmm, try asking that a different way 🙂';

  static const _unknownActionResponse =
      'I’m not totally sure what you meant, but I can help you add, remove, or find items.';

  static const _guaranteedFallbackResponse =
      "I couldn’t process that, but try something like 'add 2 items'.";

  static const _AiIntent _safeFallbackIntent = _AiIntent(
    action: 'unknown',
    items: <_IntentItem>[],
    query: '',
  );

  int _nowTs() => DateTime.now().millisecondsSinceEpoch;

  Future<void> _openNavHint(Map<String, dynamic> hint) async {
    try {
      if (widget.onOpenDestination != null) {
        await widget.onOpenDestination!(hint);
      } else {
        widget.pageController?.animateToPage(
          3,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  String _renderableStreamingMarkdown(String content) {
    final boldMarkers = RegExp(r'\*\*').allMatches(content).length;
    return boldMarkers.isOdd ? '$content**' : content;
  }

  void _enqueuePresentation(int index, String content) {
    if (!mounted ||
        index < 0 ||
        index >= _session.messages.length ||
        content.isEmpty) {
      return;
    }
    setState(() {
      final message = _session.messages[index];
      _session.messages[index] = message.copyWith(
        content: message.content + content,
        isStreaming: true,
      );
    });
    _replyVisible(index);
    _scrollToBottom(animated: false);
  }

  void _completePresentation(
    int index,
    Map<String, dynamic>? hint, {
    String? canonical,
  }) {
    if (!mounted || index < 0 || index >= _session.messages.length) return;
    final message = _session.messages[index];
    final target = canonical ?? message.content;
    if (target.trim().isEmpty) throw StateError('Ask returned no answer');
    setState(
      () => _session.messages[index] = message.copyWith(
        content: target,
        isStreaming: false,
        navHint: hint,
      ),
    );
    _replyVisible(index);
    _scrollToBottom(animated: false);
  }

  void _cancelPresentation(int index) {
    // Text is painted on receipt, so there is no delayed presentation queue.
  }

  void _stopResponse() {
    if (!mounted || !_sending) return;
    // Retire this turn before closing its stream so late events and finally
    // blocks cannot modify the next request or restart queued work.
    _requestGeneration++;
    final active = _activeReply;
    _activeReply = null;
    if (active != null) unawaited(active.cancel());
    _nativeScanCamera.cancel();
    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();
    _firstTokenFallbackTimer?.cancel();
    _fakeTypingTimer?.cancel();
    _fakeTypingAssistantIndex = -1;
    _queuedFollowUps.clear();
    setState(() {
      _sending = false;
      _canQueueFollowUp = false;
      _progress = null;
      for (var i = 0; i < _session.messages.length; i++) {
        final message = _session.messages[i];
        if (message.role == 'assistant' && message.isStreaming) {
          final partial = message.content.trimRight();
          _session.messages[i] = message.copyWith(
            content: partial.isEmpty
                ? 'Response stopped.'
                : '$partial\n\nResponse stopped.',
            isStreaming: false,
            clearRetry: true,
          );
        }
      }
    });
    unawaited(HapticFeedback.lightImpact());
  }

  List<Widget> _summariesAt(int position) {
    if (!_assistantThread || widget.importReceipts.isEmpty) return const [];
    final messages = _session.messages;
    return [
      for (final receipt in widget.importReceipts)
        if ((position == 0 ||
                messages[position - 1].timestamp <= receipt.timestamp) &&
            (position == messages.length ||
                receipt.timestamp < messages[position].timestamp))
          ChatCard(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.check_circle,
                    color: ChatPalette.of(context).success,
                    size: 30,
                  ),
                  title: Text(receipt.description),
                  subtitle: receipt.link == null
                      ? null
                      : const Text('View Space'),
                  trailing: receipt.link == null
                      ? null
                      : const Icon(CupertinoIcons.chevron_right),
                  onTap:
                      receipt.link == null || widget.onOpenDestination == null
                      ? null
                      : () => _openNavHint(receipt.link!.toJson()),
                ),
                if (widget.importReceipts.last == receipt &&
                    position == messages.length)
                  TextButton(
                    onPressed: _sending
                        ? null
                        : () => _submit(
                            UserContext.of(
                              context,
                            ).questionAbout(receipt.space),
                          ),
                    child: Text(
                      UserContext.of(context).questionAbout(receipt.space),
                    ),
                  ),
              ],
            ),
          ),
    ];
  }

  void _newChat() {
    _assistantThread = false;
    _threadTitle = 'New chat';
    _resetChat();
  }

  void _resetChat() {
    _nativeScanCamera.cancel();
    _voice.cancel();
    _scanGeneration++;
    final scan = _activeScan;
    _activeScan = null;
    if (scan != null) unawaited(scan.cancel());
    _requestGeneration++;
    final active = _activeReply;
    _activeReply = null;
    if (active != null) unawaited(active.cancel());
    _followTranscript = true;
    _captureKeys.clear();
    _replyHaptics.clear();
    _queuedFollowUps.clear();
    _actionReplyIds.clear();
    _responseRatings.clear();
    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();
    _firstTokenFallbackTimer?.cancel();
    _fakeTypingTimer?.cancel();
    _fakeTypingAssistantIndex = -1;

    _controller.clear();
    _focusNode.unfocus();

    if (!mounted) return;
    setState(() {
      _worldHome = true;
      _previewDraft = null;
      _previewPhoto = null;
      _scanningPreview = false;
      _scanRegions = const [];
      _photo = null;
      _pickingPhoto = false;
      _sending = false;
      _canQueueFollowUp = false;
      _progress = null;
      _session.messages.clear();
      _session.hasStarted = false;
      _pendingAttachments.clear();
      _sources.clear();
      _currentConversationId = null;
    });
    widget.onChatStateChanged?.call(false);
  }

  Map<String, dynamic>? _tryParseJsonObject(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    try {
      final decoded = json.decode(s);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {
      // fall through
    }

    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start < 0 || end < 0 || end <= start) return null;
    final sub = s.substring(start, end + 1);
    try {
      final decoded = json.decode(sub);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {
      return null;
    }
    return null;
  }

  static const Map<String, int> _numberWords = {
    'zero': 0,
    'one': 1,
    'a': 1,
    'an': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
  };

  int _parseQty(Object? v) {
    if (v is num) {
      if (v.isNaN) return 1;
      final asInt = v.toInt();
      return asInt <= 0 ? 1 : asInt;
    }
    final s = (v ?? '').toString().trim().toLowerCase();
    if (s.isEmpty) return 1;
    final asInt = int.tryParse(s);
    if (asInt != null) return asInt <= 0 ? 1 : asInt;
    final w = _numberWords[s];
    if (w != null) return w <= 0 ? 1 : w;
    return 1;
  }

  String _sanitizeUserTextForAi(String text) {
    var s = text.trim().toLowerCase();
    if (s.isEmpty) return s;
    s = s.replaceAll(RegExp(r"[^A-Za-z0-9\s\-']+"), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  bool _isBadItemName(String name) {
    final n = name.trim().toLowerCase();
    return n == 'everything' || n == 'all' || n == 'stuff';
  }

  List<_IntentItem> _mergeDuplicateItems(List<_IntentItem> items) {
    final byKey = <String, _IntentItem>{};
    final order = <String>[];

    for (final it in items) {
      final name = _singularize(it.name).trim();
      if (name.isEmpty) continue;
      if (_isBadItemName(name)) continue;

      final key = name.toLowerCase();
      final prev = byKey[key];
      final nextAll = it.all;
      final nextQty = nextAll ? 0 : (it.qty <= 0 ? 1 : it.qty);

      if (prev == null) {
        order.add(key);
        byKey[key] = _IntentItem(name: name, qty: nextQty, all: nextAll);
        continue;
      }

      final mergedAll = prev.all || nextAll;
      final mergedQty = mergedAll ? 0 : (prev.qty + nextQty);
      byKey[key] = _IntentItem(name: prev.name, qty: mergedQty, all: mergedAll);
    }

    return order.map((k) => byKey[k]!).toList();
  }

  String _singularize(String name) {
    var s = name.trim();
    if (s.isEmpty) return s;
    final lower = s.toLowerCase();
    if (lower.endsWith('ies') && s.length > 3) {
      return '${s.substring(0, s.length - 3)}y';
    }
    if (lower.endsWith('sses') && s.length > 4) {
      return s.substring(0, s.length - 2);
    }
    if (lower.endsWith('s') && !lower.endsWith('ss') && s.length > 1) {
      return s.substring(0, s.length - 1);
    }
    return s;
  }

  String _pluralize(String singular, int qty) {
    final s = singular.trim();
    if (s.isEmpty) return s;
    if (qty == 1) return s;
    final lower = s.toLowerCase();
    if (lower.endsWith('y') && s.length > 1) {
      return '${s.substring(0, s.length - 1)}ies';
    }
    if (lower.endsWith('s')) return s;
    return '${s}s';
  }

  String _joinWithAnd(List<String> parts) {
    final p = parts.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '';
    if (p.length == 1) return p.first;
    if (p.length == 2) return '${p[0]} and ${p[1]}';
    return '${p.sublist(0, p.length - 1).join(', ')}, and ${p.last}';
  }

  bool _looksLikeClearAllInventory(String text) {
    final s = text.trim().toLowerCase();
    if (s.isEmpty) return false;
    return s == 'clear' ||
        s == 'clear inventory' ||
        s == 'delete everything' ||
        s == 'remove everything' ||
        s == 'remove all' ||
        s == 'remove stuff' ||
        s == 'delete stuff' ||
        s == 'remove all items' ||
        s == 'delete all items' ||
        s == 'clear all' ||
        s == 'clear all items' ||
        s == 'delete all' ||
        s.contains('clear inventory') ||
        s.contains('clear my inventory') ||
        s.contains('remove all items') ||
        s.contains('delete all items') ||
        s.contains('delete everything') ||
        s.contains('remove everything');
  }

  _IntentItem? _parseItemFromPhrase(String phrase) {
    var s = phrase.trim();
    if (s.isEmpty) return null;
    s = s.replaceAll(RegExp(r'[\.!?]$'), '').trim();

    final lower = s.toLowerCase();
    if (lower == 'everything' ||
        lower == 'all' ||
        lower == 'stuff' ||
        lower == 'all items' ||
        lower == 'all item' ||
        lower == 'all inventory' ||
        lower == 'inventory') {
      return null;
    }

    bool all = false;
    if (lower.startsWith('all of ')) {
      all = true;
      s = s.substring(7).trim();
    } else if (lower.startsWith('all ')) {
      all = true;
      s = s.substring(4).trim();
    } else if (lower.startsWith('every ')) {
      all = true;
      s = s.substring(6).trim();
    }
    if (s.isEmpty) return null;

    final m = RegExp(
      r'^(?<qty>\d+|[a-zA-Z]+)\s+(?<name>.+)$',
      caseSensitive: false,
    ).firstMatch(s);
    if (m != null) {
      final qtyRaw = (m.namedGroup('qty') ?? '').trim();
      final nameRaw = (m.namedGroup('name') ?? '').trim();
      final qty = _parseQty(qtyRaw);
      final name = _singularize(nameRaw);
      if (name.isEmpty) return null;
      if (all) return _IntentItem(name: name, qty: 0, all: true);
      return _IntentItem(name: name, qty: qty <= 0 ? 1 : qty);
    }

    final name = _singularize(s);
    if (name.isEmpty) return null;
    if (all) return _IntentItem(name: name, qty: 0, all: true);
    return _IntentItem(name: name, qty: 1);
  }

  List<_IntentItem> _parseItemsFromText(String text) {
    final s = text.trim();
    if (s.isEmpty) return const <_IntentItem>[];

    final cleaned = s
        .replaceAll(RegExp(r'\b(to|my|the|a|an)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final parts = cleaned
        .split(RegExp(r'\s*(?:,|\band\b|\+)\s*', caseSensitive: false))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final out = <_IntentItem>[];
    for (final p in parts) {
      final it = _parseItemFromPhrase(p);
      if (it != null && it.name.trim().isNotEmpty) out.add(it);
    }
    return _mergeDuplicateItems(out);
  }

  _AiIntent? _tryLocalIntentFromUserText(String userText) {
    final s = userText.trim();
    if (s.isEmpty) return null;
    final lower = s.toLowerCase();
    final normalized = lower.replaceAll(RegExp(r"[’']"), '');

    String cleanQuery(String raw) {
      return _singularize(raw)
          .replaceAll(RegExp(r'\b(my|the|a|an)\b', caseSensitive: false), ' ')
          .replaceAll(RegExp(r'[?.!,;:]+$'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    if (_looksLikeClearAllInventory(lower)) {
      return const _AiIntent(
        action: 'remove_item',
        items: <_IntentItem>[],
        query: 'ALL_ITEMS',
      );
    }

    final isList =
        RegExp(
          r'^(show|list|display)\b|\b(show everything|show all|everything|all items)\b',
          caseSensitive: false,
        ).hasMatch(normalized) ||
        RegExp(
          r'\b(what do i have|what (?:stuff|items) do i have|show (?:me )?(?:my )?items|list (?:my )?items|whats in (?:my )?inventory|what is in (?:my )?inventory|what do i own)\b',
          caseSensitive: false,
        ).hasMatch(normalized);
    if (isList) {
      return const _AiIntent(action: 'list_items', items: <_IntentItem>[]);
    }

    final addMatch = RegExp(
      r'^(add|buy|get|need|put)\b\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(s);
    if (addMatch != null) {
      final rest = (addMatch.group(2) ?? '').trim();
      final items = _parseItemsFromText(rest);
      if (items.isNotEmpty) {
        return _AiIntent(action: 'add_item', items: items);
      }
    }

    final removeMatch = RegExp(
      r'^(remove|delete|discard|throw away|take out)\b\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(s);
    if (removeMatch != null) {
      final rest = (removeMatch.group(2) ?? '').trim();
      if (_looksLikeClearAllInventory(rest)) {
        return const _AiIntent(
          action: 'remove_item',
          items: <_IntentItem>[],
          query: 'ALL_ITEMS',
        );
      }
      if (_isBadItemName(rest)) {
        return const _AiIntent(
          action: 'remove_item',
          items: <_IntentItem>[],
          query: 'ALL_ITEMS',
        );
      }
      final items = _parseItemsFromText(rest);
      if (items.isNotEmpty) {
        return _AiIntent(action: 'remove_item', items: items);
      }
    }

    final howManyMatch = RegExp(
      r'\bhow many\s+(.+?)\s+do i have\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (howManyMatch != null) {
      final q = cleanQuery((howManyMatch.group(1) ?? '').trim());
      if (q.isNotEmpty) {
        return _AiIntent(
          action: 'find_item',
          items: const <_IntentItem>[],
          query: q,
        );
      }
    }

    final whatKindMatch = RegExp(
      r'\bwhat (?:kind|kinds|type|types)\s+of\s+(.+?)\s+do i have\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (whatKindMatch != null) {
      final q = cleanQuery((whatKindMatch.group(1) ?? '').trim());
      if (q.isNotEmpty) {
        return _AiIntent(
          action: 'find_item',
          items: const <_IntentItem>[],
          query: q,
        );
      }
    }

    final findMatch = RegExp(
      r'\b(find|locate|search for|where is|where are|do i have)\b\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (findMatch != null) {
      final rest = (findMatch.group(2) ?? '').trim();
      if (rest.isNotEmpty) {
        final q = cleanQuery(rest);
        if (q.isNotEmpty) {
          return _AiIntent(
            action: 'find_item',
            items: const <_IntentItem>[],
            query: q,
          );
        }
      }
    }

    if (normalized.contains('inventory') &&
        (normalized.contains('what') ||
            normalized.contains('show') ||
            normalized.contains('list') ||
            normalized.contains('have'))) {
      return const _AiIntent(action: 'list_items', items: <_IntentItem>[]);
    }

    return null;
  }

  _AiIntent _normalizeIntent(Map<String, dynamic> jsonMap, String userText) {
    try {
      final rawAction = (jsonMap['action'] ?? '').toString().trim();
      final action = rawAction.isEmpty ? 'unknown' : rawAction;
      final query = (jsonMap['query'] ?? '').toString().trim();
      final itemsRaw = (jsonMap['items'] is List)
          ? (jsonMap['items'] as List)
          : const [];

      var askedToClearAllViaBadName = false;
      final items = <_IntentItem>[];
      for (final e in itemsRaw) {
        if (e is Map) {
          final m = e.cast<String, dynamic>();
          final name = _singularize((m['name'] ?? '').toString()).trim();
          if (name.isEmpty) continue;
          if (_isBadItemName(name)) {
            askedToClearAllViaBadName = true;
            continue;
          }
          final rawAll = m['all'];
          final all =
              rawAll == true || rawAll?.toString().toLowerCase() == 'true';
          final qty = _parseQty(m['qty']);
          items.add(_IntentItem(name: name, qty: all ? 0 : qty, all: all));
        }
      }

      final merged = _mergeDuplicateItems(items);

      if (action == 'remove_item' &&
          query.trim().toUpperCase() == 'ALL_ITEMS') {
        return const _AiIntent(
          action: 'remove_item',
          items: <_IntentItem>[],
          query: 'ALL_ITEMS',
        );
      }

      if (action == 'remove_item' && _looksLikeClearAllInventory(userText)) {
        return const _AiIntent(
          action: 'remove_item',
          items: <_IntentItem>[],
          query: 'ALL_ITEMS',
        );
      }

      if (action == 'remove_item' && askedToClearAllViaBadName) {
        return const _AiIntent(
          action: 'remove_item',
          items: <_IntentItem>[],
          query: 'ALL_ITEMS',
        );
      }

      if ((action == 'add_item' || action == 'remove_item') && merged.isEmpty) {
        final cleaned = userText
            .replaceAll(
              RegExp(r'^(please\s+)?(can you\s+)?', caseSensitive: false),
              '',
            )
            .replaceAll(
              RegExp(
                r'^(add|remove|delete|find|list)\s+',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        if (action == 'remove_item' && _looksLikeClearAllInventory(cleaned)) {
          return const _AiIntent(
            action: 'remove_item',
            items: <_IntentItem>[],
            query: 'ALL_ITEMS',
          );
        }
        if (action == 'remove_item' && _isBadItemName(cleaned)) {
          return const _AiIntent(
            action: 'remove_item',
            items: <_IntentItem>[],
            query: 'ALL_ITEMS',
          );
        }
        final parsedItems = _parseItemsFromText(cleaned);
        final mergedParsed = _mergeDuplicateItems(parsedItems);
        if (mergedParsed.isNotEmpty) {
          return _AiIntent(action: action, items: mergedParsed, query: query);
        }
      }

      return _AiIntent(action: action, items: merged, query: query);
    } catch (e) {
      debugPrint('normalizeIntent error: $e');
      return _safeFallbackIntent;
    }
  }

  Future<_AiIntent> _getIntentFromAi({required String userText}) async {
    final short = userText.length > 200 ? userText.substring(0, 200) : userText;
    final miniPrompt =
        'Inventory app command. Return JSON only: '
        '{"action":"add_item"|"remove_item"|'
        '"find_item"|"list_items",'
        '"items":[{"name":"string","qty":1}],'
        '"query":"string"}. '
        'User said: $short';
    try {
      final out = await widget.api.aiCommand(message: miniPrompt);
      final m = _tryParseJsonObject(out.assistantMessage);
      if (m == null) return _safeFallbackIntent;
      return _normalizeIntent(m, userText);
    } catch (_) {
      return _safeFallbackIntent;
    }
  }

  void _showAssistantTypingDots(int assistantIndex) {
    if (!mounted) return;
    _fakeTypingTimer?.cancel();
    _firstTokenFallbackTimer?.cancel();
    setState(() {
      _fakeTypingAssistantIndex = assistantIndex;
    });
    _startThinkingFallbackTimer(assistantIndex);
  }

  Future<void> _handleAiIntentFlow({
    required int assistantIndex,
    required String q,
    required String aiMsg,
    required bool wantLowStock,
    required Future<String?> lowStockFuture,
  }) async {
    try {
      final localIntent = _tryLocalIntentFromUserText(q);
      final intent = localIntent ?? await _getIntentFromAi(userText: aiMsg);
      final lowStock = await lowStockFuture;

      String responseText;
      try {
        responseText = await _deterministicResponseAndKickoffExecution(intent);
      } catch (e) {
        debugPrint('deterministic response error: $e');
        responseText = _guaranteedFallbackResponse;
      }
      if (responseText.trim().isEmpty) {
        responseText = _guaranteedFallbackResponse;
      }

      if (!mounted) return;
      _pendingAttachments.clear();
      _phaseTimer1?.cancel();
      _phaseTimer2?.cancel();
      _firstTokenFallbackTimer?.cancel();
      _fakeTypingTimer?.cancel();
      _fakeTypingAssistantIndex = -1;
      if (!mounted) return;
      setState(() => _progress = null);

      final finalText =
          (wantLowStock && lowStock != null && lowStock.trim().isNotEmpty)
          ? '$lowStock\n\n$responseText'
          : responseText;

      await _streamAssistantText(
        assistantIndex: assistantIndex,
        text: finalText,
      );
      return;
    } on dio.DioException catch (e) {
      _cancelPresentation(assistantIndex);
      debugPrint('ai intent flow DioException: $e');
      final status = e.response?.statusCode;

      if (!mounted) return;
      if (status == 404) {
        if (!mounted) return;
        setState(() => _progress = 'Searching inventory…');
        try {
          final res = await widget.api.searchItems(query: q);
          if (!mounted) return;
          setState(() {
            if (_session.messages.isNotEmpty &&
                _session.messages.last.role == 'assistant' &&
                _session.messages.last.content.isEmpty) {
              _session.messages[_session.messages.length - 1] = _ChatMessage(
                role: 'assistant',
                content: res.items.isEmpty
                    ? 'No matches found.'
                    : 'Found ${res.items.length} items. Top: ${res.items.take(3).map((i) => i.name).join(', ')}',
                timestamp: _nowTs(),
              );
            } else {
              _session.messages.add(
                _ChatMessage(
                  role: 'assistant',
                  content: res.items.isEmpty
                      ? 'No matches found.'
                      : 'Found ${res.items.length} items. Top: ${res.items.take(3).map((i) => i.name).join(', ')}',
                  timestamp: _nowTs(),
                ),
              );
            }
          });
          _scrollToBottom();
        } catch (e2) {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: AppText(_friendlyRequestError(e2))));
        }
      } else if (status == 429) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Rate limited. Try again in ~20 seconds.'),
          ),
        );
      } else {
        _replaceAssistantMessage(assistantIndex, _guaranteedFallbackResponse);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText(_friendlyRequestError(e))));
      }
    } catch (e) {
      _cancelPresentation(assistantIndex);
      debugPrint('ai intent flow error: $e');
      if (!mounted) return;
      _replaceAssistantMessage(assistantIndex, _guaranteedFallbackResponse);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(_friendlyRequestError(e))));
    } finally {
      _phaseTimer1?.cancel();
      _phaseTimer2?.cancel();
      _firstTokenFallbackTimer?.cancel();
      _fakeTypingTimer?.cancel();
      _fakeTypingAssistantIndex = -1;
      if (mounted) {
        setState(() {
          _progress = null;
          _sending = false;
        });
      }
    }
  }

  String _buildAddResponse(List<_IntentItem> items) {
    final usable = items
        .where((e) => e.name.trim().isNotEmpty)
        .map(
          (e) => _IntentItem(
            name: e.name.trim(),
            qty: e.qty <= 0 ? 1 : e.qty,
            all: false,
          ),
        )
        .toList();
    if (usable.isEmpty) return _fallbackNoResponse;

    if (usable.length == 1) {
      final it = usable.first;
      return 'Added ${it.qty} ${_pluralize(it.name, it.qty)} to your inventory.';
    }

    final parts = usable
        .take(3)
        .map((it) => '${it.qty} ${_pluralize(it.name, it.qty)}')
        .toList();
    final joined = _joinWithAnd(parts);
    final extra = usable.length > 3 ? ' and ${usable.length - 3} more' : '';
    return 'Added $joined$extra to your inventory.';
  }

  String _buildRemoveResponse(List<_IntentItem> items) {
    final usable = items
        .where((e) => e.name.trim().isNotEmpty)
        .map(
          (e) => _IntentItem(
            name: e.name.trim(),
            qty: e.all ? 0 : (e.qty <= 0 ? 1 : e.qty),
            all: e.all,
          ),
        )
        .toList();
    if (usable.isEmpty) return 'What should I remove?';

    if (usable.length == 1) {
      final it = usable.first;
      if (it.all) {
        return 'Removed all ${_pluralize(it.name, 2)} from your inventory.';
      }
      return 'Removed ${it.qty} ${_pluralize(it.name, it.qty)}.';
    }

    final parts = usable
        .take(3)
        .map(
          (it) => it.all
              ? 'all ${_pluralize(it.name, 2)}'
              : '${it.qty} ${_pluralize(it.name, it.qty)}',
        )
        .toList();
    final joined = _joinWithAnd(parts);
    final extra = usable.length > 3 ? ' and ${usable.length - 3} more' : '';
    final suffix = usable.any((e) => e.all) ? ' from your inventory' : '';
    return 'Removed $joined$extra$suffix.';
  }

  Future<void> _executeAddInBackground(List<_IntentItem> items) async {
    try {
      if (items.isEmpty) return;
      for (final it in items) {
        final qty = it.qty <= 0 ? 1 : it.qty;
        final name = it.name.trim();
        if (name.isEmpty) continue;
        await widget.api.addItem(
          item: AddItemRequest(
            name: name,
            category: 'Unsorted',
            quantity: qty,
            location: 'Unsorted',
          ),
        );
      }
      widget.onInventoryMutated?.call();
      if (widget.api.worldKey == null) unawaited(_prefetchInventorySnapshot());
    } catch (_) {
      // Best-effort only.
    }
  }

  Future<void> _executeClearAllInBackground() async {
    try {
      final supabase = Supabase.instance.client;
      final uid = supabase.auth.currentUser?.id;
      if (uid == null || uid.isEmpty) return;
      await supabase.from('items').delete().eq('user_id', uid);
      widget.onInventoryMutated?.call();
      unawaited(_prefetchInventorySnapshot());
    } catch (_) {
      // Best-effort only.
    }
  }

  Future<void> _executeRemoveItemsInBackground(List<_IntentItem> items) async {
    try {
      if (items.isEmpty) return;

      var removedAny = false;
      for (final t in items) {
        final q = t.name.trim();
        if (q.isEmpty) continue;

        final res = await widget.api.searchItems(query: q);
        var matches = res.items;
        if (matches.isEmpty) continue;

        final exact = matches
            .where((it) => it.name.trim().toLowerCase() == q.toLowerCase())
            .toList();
        if (exact.length == 1) {
          matches = exact;
        }

        if (t.all) {
          for (final m in matches) {
            final ok = await widget.api.deleteItem(itemId: m.itemId);
            if (ok) removedAny = true;
          }
          continue;
        }

        var remaining = t.qty <= 0 ? 1 : t.qty;
        for (final m in matches) {
          if (remaining <= 0) break;
          if (m.quantity > remaining) {
            await widget.api.updateItem(
              request: UpdateItemRequest(
                itemId: m.itemId,
                quantity: m.quantity - remaining,
              ),
            );
            removedAny = true;
            remaining = 0;
          } else {
            final ok = await widget.api.deleteItem(itemId: m.itemId);
            if (ok) removedAny = true;
            remaining -= m.quantity;
          }
        }
      }

      if (removedAny) {
        widget.onInventoryMutated?.call();
        unawaited(_prefetchInventorySnapshot());
      }
    } catch (_) {
      // Best-effort only.
    }
  }

  Future<String> _deterministicFindResponse(String query) async {
    final q = _singularize(query)
        .replaceAll(RegExp(r'\b(my|the|a|an)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (q.isEmpty) return 'What item should I look for?';

    if (_inventorySnapshot == null) {
      await _prefetchInventorySnapshot();
    }
    final items = _inventorySnapshot ?? const <InventoryItem>[];

    final qLower = q.toLowerCase();
    final matches = items
        .where((it) => it.name.trim().toLowerCase().contains(qLower))
        .toList();

    if (matches.isEmpty) {
      return "I couldn't find any items matching '$q'.";
    }

    final groups = <String, ({String name, String location, int qty})>{};
    for (final it in matches) {
      final name = it.name.trim();
      final location = it.location.trim();
      final key = '${name.toLowerCase()}@@${location.toLowerCase()}';
      final prev = groups[key];
      groups[key] = (
        name: name,
        location: location,
        qty: (prev?.qty ?? 0) + it.quantity,
      );
    }
    final grouped = groups.values.toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));

    final shown = grouped.take(5).toList();
    final parts = shown.map((g) {
      final loc = g.location.trim().isEmpty
          ? 'unknown location'
          : g.location.trim().toLowerCase();
      return '${g.qty} ${_pluralize(g.name, g.qty)} in the $loc';
    }).toList();

    final typesWord = _pluralize(q, shown.length);
    final intro = shown.length == 1
        ? 'You have 1 type of $typesWord:'
        : 'You have ${shown.length} types of $typesWord:';

    final body = parts.length == 1
        ? parts.first
        : '${parts.sublist(0, parts.length - 1).join(' and ')} and ${parts.last}';
    final extra = grouped.length > shown.length
        ? ' (and ${grouped.length - shown.length} more)'
        : '';
    return '$intro $body$extra.';
  }

  Future<String> _deterministicListResponse() async {
    if (_inventorySnapshot == null) {
      await _prefetchInventorySnapshot();
    }
    final items = _inventorySnapshot ?? const <InventoryItem>[];
    if (items.isEmpty) return "You don't have any items saved yet.";

    final names = items
        .map((e) => e.name.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final unique = <String>{};
    final top = <String>[];
    for (final n in names) {
      final key = n.toLowerCase();
      if (unique.add(key)) {
        top.add(_pluralize(_singularize(n), 2));
      }
      if (top.length >= 3) break;
    }

    final including = top.isEmpty
        ? ''
        : top.length == 1
        ? ' including ${top.first}'
        : top.length == 2
        ? ' including ${top[0]} and ${top[1]}'
        : ' including ${top[0]}, ${top[1]}, and ${top[2]}';
    return 'You have ${items.length} items$including.';
  }

  Future<String> _deterministicResponseAndKickoffExecution(
    _AiIntent intent,
  ) async {
    try {
      final action = intent.action.trim();

      if (action == 'unknown') {
        return _unknownActionResponse;
      }

      if (action == 'add_item') {
        final merged = _mergeDuplicateItems(intent.items);
        final response = _buildAddResponse(merged);
        unawaited(_executeAddInBackground(merged));
        return response;
      }
      if (action == 'remove_item') {
        final q = (intent.query ?? '').trim();
        if (q.toUpperCase() == 'ALL_ITEMS') {
          unawaited(_executeClearAllInBackground());
          return 'Cleared your entire inventory.';
        }

        final rawTargets = intent.items.isNotEmpty
            ? intent.items
            : <_IntentItem>[if (q.isNotEmpty) _IntentItem(name: q, qty: 1)];
        final targets = _mergeDuplicateItems(rawTargets);
        if (targets.isEmpty && q.isNotEmpty && _isBadItemName(q)) {
          unawaited(_executeClearAllInBackground());
          return 'Cleared your entire inventory.';
        }

        if (targets.isEmpty) {
          return _unknownActionResponse;
        }

        final response = _buildRemoveResponse(targets);
        unawaited(_executeRemoveItemsInBackground(targets));
        return response;
      }
      if (action == 'find_item') {
        final q =
            (intent.query ??
                    (intent.items.isNotEmpty ? intent.items.first.name : ''))
                .trim();
        if (q.isEmpty) return _unknownActionResponse;
        return await _deterministicFindResponse(q);
      }
      if (action == 'list_items') {
        return await _deterministicListResponse();
      }

      return _unknownActionResponse;
    } catch (e) {
      debugPrint('deterministicResponseAndKickoffExecution error: $e');
      return _guaranteedFallbackResponse;
    }
  }

  void _replaceAssistantMessage(int assistantIndex, String text) {
    if (!mounted) return;
    _fakeTypingTimer?.cancel();
    _fakeTypingAssistantIndex = -1;
    _firstTokenFallbackTimer?.cancel();
    setState(() {
      if (assistantIndex >= 0 && assistantIndex < _session.messages.length) {
        _session.messages[assistantIndex] = _ChatMessage(
          role: 'assistant',
          content: text,
          timestamp: _nowTs(),
        );
      } else {
        _session.messages.add(
          _ChatMessage(role: 'assistant', content: text, timestamp: _nowTs()),
        );
      }
    });
    _scrollToBottom();
  }

  void _startFakeTyping(int assistantIndex) {
    _fakeTypingTimer?.cancel();
    _fakeTypingAssistantIndex = assistantIndex;
  }

  bool _followTranscript = true;
  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_followTranscript || !_scrollController.hasClients) return;
      // Keep the first question and its collapsed evidence visible as the
      // response grows instead of jumping to the bottom of a long results card.
      if (_session.messages.length <= 2) {
        return;
      }
      final target = _scrollController.position.maxScrollExtent;
      if (animated) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  void _startThinkingFallbackTimer(int assistantIndex) {
    _firstTokenFallbackTimer?.cancel();
    _firstTokenFallbackTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (assistantIndex < 0 || assistantIndex >= _session.messages.length) {
        return;
      }
      final m = _session.messages[assistantIndex];
      if (m.role != 'assistant') return;
      setState(() {
        if (m.content.isEmpty) _progress ??= 'Understanding your request…';
      });
      _scrollToBottom();
    });
  }

  Future<void> _streamAssistantText({
    required int assistantIndex,
    required String text,
  }) async {
    if (!mounted) return;
    _fakeTypingTimer?.cancel();
    _fakeTypingAssistantIndex = assistantIndex;

    if (assistantIndex < 0 || assistantIndex >= _session.messages.length) {
      return;
    }
    setState(() {
      _session.messages[assistantIndex] = _session.messages[assistantIndex]
          .copyWith(content: '');
    });
    _scrollToBottom(animated: false);

    _fakeTypingAssistantIndex = -1;
    _completePresentation(assistantIndex, null, canonical: text);
  }

  dio.Dio _backend() {
    final d = dio.Dio(
      dio.BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(minutes: 2),
        sendTimeout: const Duration(minutes: 2),
      ),
    );
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token != null && token.isNotEmpty) {
      d.options.headers['Authorization'] = 'Bearer $token';
    }
    return d;
  }

  Future<_UploadKind?> _pickUploadKind() async {
    if (!mounted) return null;
    return showModalBottomSheet<_UploadKind>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: GlassCard(
              padding: const EdgeInsets.all(8),
              borderRadius: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.image_outlined),
                    title: const AppText('Upload Image'),
                    onTap: () => Navigator.of(context).pop(_UploadKind.image),
                  ),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const AppText('Upload Document'),
                    onTap: () =>
                        Navigator.of(context).pop(_UploadKind.document),
                  ),
                  ListTile(
                    leading: const Icon(Icons.attach_file),
                    title: const AppText('Upload File'),
                    onTap: () => Navigator.of(context).pop(_UploadKind.file),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<PlatformFile?> _pickFileForKind(_UploadKind kind) async {
    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: switch (kind) {
        _UploadKind.image => FileType.image,
        _UploadKind.document => FileType.custom,
        _UploadKind.file => FileType.any,
      },
      allowedExtensions: kind == _UploadKind.document
          ? const ['pdf', 'txt', 'doc', 'docx', 'rtf', 'md']
          : null,
    );
    if (picked == null || picked.files.isEmpty) return null;
    return picked.files.first;
  }

  Future<void> _attachDocument() async {
    if (_sending) return;
    final kind = await _pickUploadKind();
    if (!mounted) return;
    if (kind == null) return;

    if (kind == _UploadKind.image) {
      final savedSpace = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (context) => ScanPage(
            api: widget.api,
            onSaved: () => widget.onInventoryMutated?.call(),
            onCaptureCompleted: (space) => Navigator.of(context).pop(space),
          ),
        ),
      );

      widget.onInventoryMutated?.call();
      if (savedSpace != null && mounted) {
        if (widget.onOpenDestination != null) {
          await widget.onOpenDestination!({'space_name': savedSpace});
        } else {
          widget.onOpenInventory?.call();
        }
      }
      unawaited(_prefetchInventorySnapshot());
      return;
    }

    var assistantIndex = -1;
    var createdAssistantMessage = false;

    try {
      final f = await _pickFileForKind(kind);
      if (f == null) return;

      final name = (f.name).trim();
      if (name.isEmpty) return;
      if (_isVideoFile(name)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Videos aren’t supported.')),
        );
        return;
      }

      final bytes = f.bytes;
      if (bytes == null || bytes.isEmpty) return;

      if (!mounted) return;
      setState(() {
        _sending = true;
        _progress = 'Uploading file...';
        _session.hasStarted = true;
        _session.messages.add(
          _ChatMessage(
            role: 'user',
            content:
                'Uploaded ${kind == _UploadKind.image ? 'image' : 'file'}: $name',
            timestamp: _nowTs(),
          ),
        );
      });

      _scrollToBottom(animated: false);

      assistantIndex = _session.messages.length;

      final mime = _guessMimeType(name);
      final ctParts = mime.split('/');
      final mediaType = (ctParts.length == 2)
          ? MediaType(ctParts[0], ctParts[1])
          : null;

      final client = _backend();
      final form = dio.FormData.fromMap({
        'file': dio.MultipartFile.fromBytes(
          bytes,
          filename: name,
          contentType: mediaType,
        ),
      });

      final res = await client.post<dio.ResponseBody>(
        '/ai_upload',
        data: form,
        options: dio.Options(
          responseType: dio.ResponseType.stream,
          headers: const <String, dynamic>{'Accept': 'text/event-stream'},
          receiveTimeout: const Duration(minutes: 2),
          sendTimeout: const Duration(minutes: 2),
        ),
      );

      if (!mounted) return;
      setState(() => _progress = 'Analyzing file...');

      final body = res.data;
      if (body == null) throw StateError('Missing stream body');

      final buffer = StringBuffer();
      Timer? flush;

      void flushNow() {
        if (!mounted) return;
        final add = buffer.toString();
        if (add.isEmpty) return;
        buffer.clear();

        _fakeTypingTimer?.cancel();
        _fakeTypingAssistantIndex = -1;
        _firstTokenFallbackTimer?.cancel();
        if (!mounted) return;
        setState(() {
          if (!createdAssistantMessage) {
            createdAssistantMessage = true;
            _session.messages.add(
              _ChatMessage(
                role: 'assistant',
                content: add,
                timestamp: _nowTs(),
              ),
            );
            assistantIndex = _session.messages.length - 1;
          } else if (assistantIndex >= 0 &&
              assistantIndex < _session.messages.length) {
            final prev = _session.messages[assistantIndex].content;
            _session.messages[assistantIndex] = _session
                .messages[assistantIndex]
                .copyWith(content: prev + add, timestamp: _nowTs());
          }
        });
        _scrollToBottom();
      }

      bool streamedAny = false;
      try {
        await for (final line
            in body.stream
                .cast<List<int>>()
                .transform(utf8.decoder)
                .transform(const LineSplitter())) {
          final l = line.trimRight();
          if (l.isEmpty) continue;
          if (!l.startsWith('data:')) continue;
          final raw = l.substring('data:'.length).trim();
          if (raw.isEmpty) continue;
          final decoded = json.decode(raw);
          if (decoded is! Map) continue;
          final evt = AiStreamEvent.fromJson(decoded.cast<String, dynamic>());

          if (!mounted) return;
          if (evt.type == 'status' && (evt.message ?? '').isNotEmpty) {
            if (!mounted) return;
            setState(() => _progress = evt.message);
            continue;
          }
          if (evt.type == 'delta') {
            final d = evt.delta ?? '';
            if (d.isEmpty) continue;
            if (!streamedAny) {
              _firstTokenFallbackTimer?.cancel();
              if (!mounted) return;
              setState(() => _progress = null);
            }
            streamedAny = true;
            buffer.write(d);
            flush?.cancel();
            flush = null;
            flushNow();
          }
          if (evt.type == 'done') {
            flush?.cancel();
            flushNow();
            break;
          }
        }
      } finally {
        flush?.cancel();
        flushNow();
      }

      if (!mounted) return;
      if (!createdAssistantMessage) {
        setState(() {
          _session.messages.add(
            _ChatMessage(
              role: 'assistant',
              content: 'Something went wrong. Please try again.',
              timestamp: _nowTs(),
            ),
          );
        });
        _scrollToBottom();
      } else if (assistantIndex >= 0 &&
          assistantIndex < _session.messages.length) {
        final prev = _session.messages[assistantIndex].content;
        if (prev.trim().isEmpty) {
          setState(() {
            _session.messages[assistantIndex] = _session
                .messages[assistantIndex]
                .copyWith(
                  content: 'Something went wrong. Please try again.',
                  timestamp: _nowTs(),
                );
          });
          _scrollToBottom();
        }
      }
    } on dio.DioException catch (e) {
      if (!mounted) return;
      _firstTokenFallbackTimer?.cancel();
      if (!createdAssistantMessage) {
        setState(() {
          _session.messages.add(
            _ChatMessage(
              role: 'assistant',
              content: _friendlyRequestError(e),
              timestamp: _nowTs(),
            ),
          );
        });
        _scrollToBottom();
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(_friendlyRequestError(e))));
    } catch (e) {
      if (!mounted) return;
      _firstTokenFallbackTimer?.cancel();
      if (!createdAssistantMessage) {
        setState(() {
          _session.messages.add(
            _ChatMessage(
              role: 'assistant',
              content: _friendlyRequestError(e),
              timestamp: _nowTs(),
            ),
          );
        });
        _scrollToBottom();
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(_friendlyRequestError(e))));
    } finally {
      if (mounted) {
        setState(() {
          _progress = null;
          _sending = false;
        });
      }
      _firstTokenFallbackTimer?.cancel();
    }
  }

  bool _looksLikeSummarizeMyDocument(String q) {
    final s = q.trim().toLowerCase();
    if (!s.contains('summarize')) return false;
    if (!s.contains('document') && !s.contains('docs')) return false;
    return s.contains('my document') ||
        s.contains('my documents') ||
        s.contains('my doc') ||
        s == 'summarize document' ||
        s == 'summarize documents';
  }

  Future<List<DocumentEntry>> _loadDocChoices() async {
    try {
      final documents = await widget.api.getDocuments();
      return documents.where((d) => d.documentId.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  bool _isVideoFile(String filename) {
    final lower = filename.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm');
  }

  String _guessMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.txt')) return 'text/plain';
    return 'application/octet-stream';
  }

  String _messageWithAttachments(String q) {
    if (_pendingAttachments.isEmpty) return q;
    final names = _pendingAttachments.join(', ');
    return '$q\n\nAttached documents: $names';
  }

  bool _isLowStockQuery(String q) {
    final s = q.toLowerCase();
    return s.contains('low stock') ||
        s.contains('restock') ||
        s.contains('running low') ||
        s.contains('out of');
  }

  ({String? type, String? query}) _parseSimpleInventoryQuery(String q) {
    final s = q.trim();
    if (s.isEmpty) return (type: null, query: null);

    final lower = s.toLowerCase();
    final somethingSimilar = RegExp(
      r'^do i have\s+something\s+similar\s+to\s+(.+?)\??$',
      caseSensitive: false,
    );
    final doIHave = RegExp(r'^do i have\s+(.+?)\??$', caseSensitive: false);
    final doIAlreadyOwn = RegExp(
      r'^do i already own\s+(.+?)\??$',
      caseSensitive: false,
    );
    final howMany = RegExp(
      r'^how many\s+(.+?)\s+do i have\??$',
      caseSensitive: false,
    );

    final m2 = howMany.firstMatch(lower);
    if (m2 != null) {
      final query = (m2.group(1) ?? '').trim();
      return (type: 'count', query: query.isEmpty ? null : query);
    }

    final m4 = somethingSimilar.firstMatch(lower);
    if (m4 != null) {
      final query = (m4.group(1) ?? '').trim();
      return (type: 'similar', query: query.isEmpty ? null : query);
    }

    final m1 = doIHave.firstMatch(lower);
    if (m1 != null) {
      final query = (m1.group(1) ?? '').trim();
      return (type: 'have', query: query.isEmpty ? null : query);
    }

    final m3 = doIAlreadyOwn.firstMatch(lower);
    if (m3 != null) {
      final query = (m3.group(1) ?? '').trim();
      return (type: 'have', query: query.isEmpty ? null : query);
    }

    return (type: null, query: null);
  }

  String? _answerSimpleInventoryQuery({
    required String type,
    required String query,
  }) {
    final items = _inventorySnapshot;
    if (items == null || items.isEmpty) return null;
    final q = query.toLowerCase();
    final matches = items
        .where((it) => it.name.toLowerCase().contains(q))
        .toList();
    if (type == 'similar') {
      if (matches.isNotEmpty) {
        final total = matches.fold<int>(0, (acc, it) => acc + it.quantity);
        return 'Yes — you have $total "$query".';
      }

      final tokens = q
          .split(RegExp(r'\s+'))
          .where((t) => t.trim().isNotEmpty)
          .toList();
      final similar = <InventoryItem>[];
      for (final it in items) {
        final n = it.name.toLowerCase();
        if (tokens.any((t) => n.contains(t))) {
          similar.add(it);
        }
      }
      if (similar.isEmpty) {
        return 'No — I don’t see "$query" in your inventory.';
      }

      final top = similar.take(3).map((it) => it.name).toList();
      return 'I didn’t find $query, but you have:\n• ${top.join('\n• ')}';
    }
    if (type == 'have') {
      if (matches.isEmpty) {
        return 'No — I don’t see "$query" in your inventory.';
      }
      final total = matches.fold<int>(0, (acc, it) => acc + it.quantity);
      return 'Yes — you have $total "$query".';
    }
    if (type == 'count') {
      final total = matches.fold<int>(0, (acc, it) => acc + it.quantity);
      return matches.isEmpty
          ? '0 — I don’t see "$query" in your inventory.'
          : '$total.';
    }
    return null;
  }

  Future<String> _answerSimpleInventoryQueryWithFetch({
    required String type,
    required String query,
  }) async {
    if (_inventorySnapshot == null || (_inventorySnapshot?.isEmpty ?? true)) {
      await _prefetchInventorySnapshot();
    }
    return _answerSimpleInventoryQuery(type: type, query: query) ??
        'No — I don’t see "$query" in your inventory.';
  }

  Future<void> _prefetchInventorySnapshot() async {
    if (widget.api.worldKey != null || widget.api.chatSpaceId != null) return;
    try {
      final result = await widget.api.searchItems(query: '');
      if (!mounted) return;
      _inventorySnapshot = result.items;
    } catch (_) {
      // Best-effort only.
    }
  }

  Future<String?> _lowStockSummary() async {
    final account = RestockPrefs.accountKey;
    final plan = await RestockPrefs.load();
    final result = await widget.api.searchItems(query: '');
    if (!mounted || account != RestockPrefs.accountKey) return null;
    final buying = result.items
        .where((i) => plan.needsBuying(i.itemId, i.quantity))
        .toList();
    final ordered = result.items.where((i) => plan.onOrder(i.itemId)).toList();
    if (buying.isEmpty && ordered.isEmpty) return null;
    final lines = <String>[
      if (buying.isNotEmpty)
        'To buy: ${buying.take(6).map((i) => '${i.displayName} (${plan.entry(i.itemId).quantityToBuy(i.quantity)} to buy, ${i.quantity} on hand)').join(', ')}.',
      if (ordered.isNotEmpty)
        'On order: ${ordered.take(6).map((i) => i.displayName).join(', ')}. Stock is unchanged until arrival is confirmed.',
    ];
    return lines.join('\n');
  }

  String _friendlyRequestError(Object error) {
    if (error is dio.DioException) {
      return 'Connection issue. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  void _replyVisible(int index) {
    if (!_replyHaptics.add(index)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(HapticFeedback.lightImpact());
    });
  }

  Future<void> _submit(
    String text, {
    bool userAlreadyAdded = false,
    Duration? voiceDuration,
    bool autoExtract = false,
    String? requestId,
    List<ChatSource>? retrySources,
    AskPhoto? retryPhoto,
    int? retryAssistantIndex,
    String? retryOf,
  }) async {
    if (_savingCapture || (_scanningPreview && !_scanConversationReady)) return;
    if (retryAssistantIndex != null &&
        (requestId == null ||
            retryAssistantIndex < 0 ||
            retryAssistantIndex >= _session.messages.length ||
            _session.messages[retryAssistantIndex].role != 'assistant')) {
      return;
    }
    final photo = retryPhoto ?? (requestId == null ? _photo : null);
    final sources = List<ChatSource>.of(retrySources ?? _sources);
    final q = text.trim().isEmpty && sources.isNotEmpty && photo == null
        ? 'Help me understand these selected sources.'
        : text.trim();
    if (q.isEmpty && photo == null && retryOf == null) return;
    _followTranscript = true;
    // On the first follow-up the server has not yet seen this local receipt.
    // User-selected attachments and retry payloads always keep their original budget.
    if (_assistantThread &&
        retrySources == null &&
        sources.isEmpty &&
        photo == null &&
        widget.importReceipts.isNotEmpty) {
      final receipt = widget.importReceipts.last;
      if (!_session.messages.any(
        (m) =>
            m.role == 'assistant' &&
            m.timestamp > receipt.timestamp &&
            m.content.isNotEmpty &&
            !m.failed &&
            m.onRetry == null,
      )) {
        sources.add(
          ChatSource(
            kind: 'file',
            name: 'Spreadsheet import receipt.txt',
            text: receipt.description,
          ),
        );
      }
    }
    if (_assistantThread &&
        retrySources == null &&
        photo == null &&
        _sources.isEmpty) {
      final goal = UserContext.of(context).answers['main_need'];
      final label = inventoryGoals
          .where((g) => g.$1 == goal && goal != 'setup')
          .firstOrNull;
      if (label != null) {
        sources.add(
          ChatSource(
            kind: 'file',
            name: 'Workspace preference.txt',
            text: 'Preferred focus for suggestions: ${label.$2}.',
          ),
        );
      }
    }
    if (!_sending &&
        RegExp(
          r'^(?:please )?save(?: it| these| these items| the draft)?[.!]?$',
          caseSensitive: false,
        ).hasMatch(q)) {
      ChatCaptureCardState? card = _previewDraft == null
          ? null
          : _previewKey.currentState;
      if (card == null) {
        final reply = _session.messages.lastOrNull;
        final context = reply?.answerContext;
        final draft = context?.chatCapture;
        if (draft != null && ['draft', 'saving'].contains(draft['status'])) {
          final explicitlyBound = context!.worldActions.any((action) {
            final binding = action['capture_destination'];
            return binding is Map && binding['capture_id'] == draft['id'];
          });
          if (identical(reply, _captureOwner(draft['id'])) || explicitlyBound) {
            card = _captureKeys[draft['id']]?.currentState;
          }
        }
      }
      if (card != null) {
        _controller.clear();
        setState(
          () => _session.messages.add(
            _ChatMessage(
              role: 'user',
              content: q,
              timestamp: _nowTs(),
              voiceDuration: voiceDuration,
            ),
          ),
        );
        setState(() => _savingCapture = true);
        try {
          await card.saveFromChat();
        } finally {
          if (mounted) setState(() => _savingCapture = false);
        }
        return;
      }
    }
    if (!_sending && !_scanningPreview && _previewDraft != null) {
      _publishPreview();
    }
    if (_pickingPhoto && !_scanningPreview) return;
    if (_sending) {
      if (!_canQueueFollowUp || userAlreadyAdded) return;
      _queuedFollowUps.add(q);
      setState(() {
        _canQueueFollowUp = false;
        final safeQ = q;
        _session.messages.add(
          _ChatMessage(role: 'user', content: safeQ, timestamp: _nowTs()),
        );
      });
      if (requestId == null) _controller.clear();
      _scrollToBottom(animated: false);
      return;
    }

    if (_isListening) _voice.cancel();

    if (!mounted) return;
    unawaited(HapticFeedback.lightImpact());
    widget.onMessageSent?.call();
    final requestGeneration = ++_requestGeneration;

    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();

    if (!mounted) return;
    setState(() {
      _worldHome = false;
      _sending = true;
      _progress = photo == null ? null : 'Reading your photo...';
      if (requestId == null) _photo = null;
      _canQueueFollowUp = false;
      _session.hasStarted = true;
      if (!userAlreadyAdded) {
        final safeQ = q;
        _session.messages.add(
          _ChatMessage(
            role: 'user',
            content: safeQ,
            timestamp: _nowTs(),
            photo: photo,
            voiceDuration: voiceDuration,
          ),
        );
      }
      final reply = _ChatMessage(
        role: 'assistant',
        content: '',
        timestamp: retryAssistantIndex == null
            ? _nowTs()
            : _session.messages[retryAssistantIndex].timestamp,
        answerContext: retryAssistantIndex == null
            ? null
            : _session.messages[retryAssistantIndex].answerContext,
        isStreaming: true,
        live: true,
      );
      if (retryAssistantIndex == null) {
        _session.messages.add(reply);
      } else {
        _session.messages[retryAssistantIndex] = reply;
      }
    });
    widget.onChatStateChanged?.call(true);
    if (requestId == null) _controller.clear();
    _scrollToBottom(animated: false);

    final assistantIndex = retryAssistantIndex ?? _session.messages.length - 1;
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final turnId =
        requestId ??
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    _replyHaptics.remove(assistantIndex);
    void retry() {
      if (_sending || !mounted) return;
      setState(
        () => _session.messages[assistantIndex] = _session
            .messages[assistantIndex]
            .copyWith(clearRetry: true),
      );
      unawaited(
        _submit(
          q,
          requestId: turnId,
          retrySources: sources,
          retryPhoto: photo,
          autoExtract: autoExtract,
          retryAssistantIndex: assistantIndex,
          userAlreadyAdded: true,
          retryOf: retryOf,
        ),
      );
    }

    try {
      AskAnswerContext? answerContext;
      Map<String, dynamic>? hint;
      String? conversationId;
      var completed = false;
      String? canonical;
      var provisional = '';
      String? savedMessageId;
      DateTime? savedAt;
      final events = retryOf != null && _currentConversationId != null
          ? widget.api.retryChatResponse(
              message: q,
              conversationId: _currentConversationId!,
              messageId: retryOf,
            )
          : photo == null
          ? widget.api.aiCommandStream(
              message: q,
              sources: sources,
              requestId: turnId,
              conversationId: _currentConversationId,
            )
          : widget.api.aiPhotoQuestionStream(
              message: q,
              requestId: turnId,
              sources: sources,
              photo: AskPhoto(bytes: photo.bytes, autoExtract: autoExtract),
              conversationId: _currentConversationId,
            );
      var backendAcknowledged = false;
      final iterator = StreamIterator(events);
      _activeReply = iterator;
      while (await iterator.moveNext()) {
        final event = iterator.current;
        if (!mounted || requestGeneration != _requestGeneration) return;
        if (!backendAcknowledged && event.type != 'error') {
          backendAcknowledged = true;
          unawaited(HapticFeedback.selectionClick());
        }
        if (event.type == 'capture' &&
            event.answerContext?.chatCapture != null) {
          _currentConversationId =
              event.conversationId ?? _currentConversationId;
          setState(() {
            _session.messages[assistantIndex] = _session
                .messages[assistantIndex]
                .copyWith(answerContext: event.answerContext);
          });
        }
        if (event.type == 'capture') _replyVisible(assistantIndex);
        if (event.type == 'reset') {
          provisional = '';
          _cancelPresentation(assistantIndex);
          setState(
            () => _session.messages[assistantIndex] = _session
                .messages[assistantIndex]
                .copyWith(content: ''),
          );
        }
        if (event.type == 'delta' && (event.delta ?? '').isNotEmpty) {
          if (photo != null) _progress = null;
          provisional += event.delta!;
          _enqueuePresentation(assistantIndex, event.delta!);
        }
        if (event.type == 'status' && (event.message ?? '').isNotEmpty) {
          setState(() => _progress = event.message);
        }
        if (event.navHint != null) hint = event.navHint;
        if (event.answerContext != null) answerContext = event.answerContext;
        if (event.conversationId != null) {
          conversationId = event.conversationId;
          _currentConversationId = conversationId;
        }
        if (event.type == 'done') {
          completed = true;
          savedMessageId = event.messageId;
          savedAt = event.createdAt;
          canonical = event.assistantMessage ?? provisional;
          break;
        }
      }
      if (!completed) throw StateError('Ask response interrupted');
      if (!mounted || requestGeneration != _requestGeneration) return;
      _currentConversationId = conversationId ?? _currentConversationId;
      _session.messages[assistantIndex] = _session.messages[assistantIndex]
          .copyWith(
            answerContext: answerContext,
            messageId: savedMessageId,
            timestamp: savedAt?.millisecondsSinceEpoch ?? _nowTs(),
          );
      if (answerContext?.chatCapture != null) {
        _onCaptureChanged(answerContext!.chatCapture!);
      }

      if (mounted) {
        _completePresentation(assistantIndex, hint, canonical: canonical);
        setState(() {
          _sending = false;
          _canQueueFollowUp = false;
          _progress = null;
        });
        widget.onInventoryMutated?.call();
        unawaited(_prefetchInventorySnapshot());
        final question = answerContext?.question;
        if (question != null &&
            widget.worldHeading == null &&
            !widget.contextual &&
            _queuedFollowUps.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                requestGeneration == _requestGeneration &&
                !_sending &&
                ModalRoute.of(context)?.isCurrent == true) {
              unawaited(_answerQuestion(question));
            }
          });
        }
      }
    } on dio.DioException catch (e) {
      if (!mounted || requestGeneration != _requestGeneration) return;
      _cancelPresentation(assistantIndex);
      final visible = _session.messages[assistantIndex].content;
      final dioErrMsg = _friendlyRequestError(e);
      setState(() {
        _session.messages[assistantIndex] = _ChatMessage(
          role: 'assistant',
          answerContext: _session.messages[assistantIndex].answerContext,
          onRetry: retry,
          failed: true,
          content: visible.isNotEmpty
              ? '$visible\n\nThis response was interrupted. Please retry.'
              : dioErrMsg.length > 1000
              ? '${dioErrMsg.substring(0, 1000)}...'
              : dioErrMsg,
          timestamp: _session.messages[assistantIndex].timestamp,
          isStreaming: false,
        );
      });
      _scrollToBottom();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(dioErrMsg)));
    } catch (e) {
      if (!mounted || requestGeneration != _requestGeneration) return;
      _cancelPresentation(assistantIndex);
      final visible = _session.messages[assistantIndex].content;
      setState(() {
        _session.messages[assistantIndex] = _ChatMessage(
          role: 'assistant',
          answerContext: _session.messages[assistantIndex].answerContext,
          onRetry: retry,
          failed: true,
          content: visible.isNotEmpty
              ? '$visible\n\nThis response was interrupted. Please retry.'
              : e is AskRequestException
              ? e.message
              : 'This response was interrupted. Please retry.',
          timestamp: _session.messages[assistantIndex].timestamp,
          isStreaming: false,
        );
      });
      _scrollToBottom();
    } finally {
      if (requestGeneration == _requestGeneration) {
        final active = _activeReply;
        _activeReply = null;
        if (active != null) unawaited(active.cancel());
        _phaseTimer1?.cancel();
        _phaseTimer2?.cancel();
      }
      if (mounted && requestGeneration == _requestGeneration) {
        setState(() {
          _progress = null;
          _sending = false;
          _canQueueFollowUp = false;
        });
        if (_queuedFollowUps.isNotEmpty) {
          final next = _queuedFollowUps.removeFirst();
          unawaited(_submit(next, userAlreadyAdded: true));
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _assistantThread = widget.inboxChat && widget.initialSource == null;
    _session =
        widget.api.worldKey == null &&
            widget.api.inventoryContext == null &&
            !widget.contextual
        ? _ChatSession()
        : _ChatSession._internal();
    final draft = widget.initialDraft ?? '';
    _controller = TextEditingController.fromValue(
      TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      ),
    );
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadCameraHint());
    if (widget.initialSource != null) _sources.add(widget.initialSource!);
    if (widget.onInitialSourceReady != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onInitialSourceReady?.call();
      });
    }

    assert(() {
      final keepAlive = <Object?>[
        _session.hasStarted,
        _pendingDocChoices,
        _sanitizeUserTextForAi,
        _showAssistantTypingDots,
        _handleAiIntentFlow,
        _startFakeTyping,
        _attachDocument,
        _looksLikeSummarizeMyDocument,
        _loadDocChoices,
        _messageWithAttachments,
        _isLowStockQuery,
        _parseSimpleInventoryQuery,
        _answerSimpleInventoryQueryWithFetch,
        _lowStockSummary,
        _tryLocalIntentFromUserText,
        _getIntentFromAi,
        _deterministicResponseAndKickoffExecution,
        _fallbackNoResponse,
        _unknownActionResponse,
        _guaranteedFallbackResponse,
        _safeFallbackIntent,
      ];
      return keepAlive.isNotEmpty;
    }());
    unawaited(_prefetchInventorySnapshot());
    widget.registerSpaceQuestion?.call((query) {
      if (mounted && query.isNotEmpty) unawaited(_submit(query));
    });
    widget.registerInboxBack?.call(_returnToHome);
    widget.registerForgetChat?.call((id) {
      if (mounted && id == _currentConversationId) _resetChat();
    });
    widget.onResumeReady?.call((id, assistant, [captureId]) async {
      if (id != null && (id != _currentConversationId || captureId != null)) {
        final generation = _conversationLoad + 1;
        setState(() => _openingInboxThread = true);
        widget.onChatStateChanged?.call(true);
        final opened = await _loadConversation(
          id,
          assistant: assistant,
          captureId: captureId,
        );
        if (!mounted || generation != _conversationLoad) return false;
        setState(() => _openingInboxThread = false);
        if (!opened) widget.onBack?.call();
        return opened;
      }
      final load = ++_conversationLoad;
      final pending = {
        for (final message in _session.messages)
          if (message.answerContext?.chatCapture case final capture?)
            if (capture['status'] != 'saved') capture['id'],
      };
      if (id != null &&
          id == _currentConversationId &&
          !_sending &&
          pending.isNotEmpty) {
        // Keep the composer and scroll position when reopening the retained chat.
        // Another device or a previous interrupted response may have finished saving.
        try {
          final detail = await widget.api.getConversation(id);
          if (!mounted ||
              load != _conversationLoad ||
              id != _currentConversationId) {
            return false;
          }
          widget.api.assertCurrentContext();
          for (final message in detail.messages) {
            final capture = message.answerContext?.chatCapture;
            if (capture != null &&
                capture['status'] == 'saved' &&
                pending.contains(message.id) &&
                message.id == capture['id']) {
              _onCaptureChanged(capture);
            }
          }
        } catch (error) {
          if (!mounted || load != _conversationLoad) return false;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(describeError(error).$1)));
          return false;
        }
      }
      if (_assistantThread != assistant || _currentConversationId != id) {
        _resetChat();
      }
      setState(() => _assistantThread = assistant);
      widget.onChatStateChanged?.call(true);
      return true;
    });
    widget.onRegisterReset?.call(_resetChat);
    widget.onRegisterOpenHistory?.call(_openHistory);
    widget.registerFirstSpaceFocus?.call(() {
      if (!mounted) return;
      setState(() {
        _firstChatHint = true;
        if (widget.inboxChat && _controller.text.isEmpty) {
          final example = UserContext.of(context).example;
          _controller.value = TextEditingValue(
            text: example,
            selection: TextSelection.collapsed(offset: example.length),
          );
        }
      });
      _focusNode.requestFocus();
    });
    widget.onRegisterScan?.call(() {
      if (mounted) {
        unawaited(
          _attachPhoto(source: true, autoExtract: true, nativeScan: true),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onChatStateChanged?.call(_session.messages.isNotEmpty);
    });

    final initial = (widget.initialMessage ?? '').trim();
    if (initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.text = initial;
        unawaited(_submit(initial));
      });
    }
  }

  Future<void> _startVoice() async {
    if (_voice.active ||
        _sending ||
        _savingCapture ||
        (_scanningPreview && !_scanConversationReady) ||
        (_pickingPhoto && !_scanningPreview)) {
      return;
    }
    _voiceOwner = widget.api.accountId;
    _voiceApi = widget.api;
    _focusNode.unfocus();
    _sourceMenuOpen = false;
    await _voice.start(draft: _controller.text);
    if (mounted && _voice.capture.ready) {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _voice.cancel();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !TickerMode.valuesOf(context).enabled) _voice.cancel();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.api, widget.api)) {
      _voice.cancel();
      _pendingFirstSpaceReturn = false;
    } else if (widget.onFirstSpaceStart != null) {
      _pendingFirstSpaceReturn = false;
    } else if (oldWidget.onFirstSpaceStart != null) {
      _pendingFirstSpaceReturn = true;
    }
  }

  void _toggleListening() {
    if (_voice.active) {
      _voice.send();
    } else {
      unawaited(_startVoice());
    }
  }

  @override
  void dispose() {
    _nativeScanCamera.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _scanGeneration++;
    final scan = _activeScan;
    _activeScan = null;
    if (scan != null) unawaited(scan.cancel());
    _requestGeneration++;
    final active = _activeReply;
    if (active != null) unawaited(active.cancel());
    _phaseTimer1?.cancel();
    _phaseTimer2?.cancel();
    _firstTokenFallbackTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    _voice.dispose();
    super.dispose();
  }

  // ── Conversation History ─────────────────────────────────────────────────

  Future<void> _openHistory() async {
    if (_historyOpen) return;
    _historyOpen = true;
    _focusNode.unfocus();
    final generation = _requestGeneration;
    try {
      final selected = await showChatHistory(
        context,
        api: widget.api,
        currentId: _currentConversationId,
        onDeleted: (id) {
          if (id == widget.assistantId) widget.onBindAssistant?.call(null);
          if (mounted && id == _currentConversationId) {
            _newChat();
          }
        },
      );
      if (!mounted || generation != _requestGeneration || selected == null) {
        return;
      }
      widget.api.assertCurrentContext();
      if (selected == ChatHistorySheet.newChat) {
        _newChat();
        if (widget.inboxChat) widget.onChatStateChanged?.call(true);
      } else {
        final loaded = await _loadConversation(selected);
        if (!loaded &&
            mounted &&
            widget.inboxChat &&
            _controller.text.isNotEmpty) {
          widget.onChatStateChanged?.call(true);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeError(error).$1)));
      }
    } finally {
      _historyOpen = false;
    }
  }

  Future<void> _revealHomeDraft(
    String conversation,
    String captureId,
    int load,
  ) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted ||
        _currentConversationId != conversation ||
        load != _conversationLoad ||
        !_scrollController.hasClients) {
      return;
    }
    _scrollController.jumpTo(0);
    while (mounted &&
        _currentConversationId == conversation &&
        load == _conversationLoad) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted ||
          _currentConversationId != conversation ||
          load != _conversationLoad ||
          !_scrollController.hasClients) {
        return;
      }
      final target = _captureKeys[captureId]?.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(target, alignment: 0.22);
        return;
      }
      final pos = _scrollController.position;
      if (pos.extentAfter < 1 || pos.viewportDimension <= 0) return;
      _scrollController.jumpTo(
        (pos.pixels + pos.viewportDimension * .8).clamp(
          0.0,
          pos.maxScrollExtent,
        ),
      );
    }
  }

  Future<bool> _loadConversation(
    String id, {
    bool? assistant,
    String? captureId,
  }) async {
    final load = ++_conversationLoad;
    final generation = _requestGeneration;
    final owner = Supabase.instance.client.auth.currentUser?.id;
    try {
      final result = await widget.api.getConversation(id);
      if (!mounted ||
          load != _conversationLoad ||
          generation != _requestGeneration ||
          owner != Supabase.instance.client.auth.currentUser?.id) {
        return false;
      }
      final msgs = result.messages
          .map(
            (m) => _ChatMessage(
              role: m.role,
              messageId: m.id,
              content: m.content,
              timestamp: m.createdAt.millisecondsSinceEpoch,
              answerContext: m.answerContext,
            ),
          )
          .toList();
      for (var i = 1; i < msgs.length; i++) {
        if (msgs[i].role != 'assistant' || msgs[i - 1].role != 'user') continue;
        final photoUrl = trustedAskPhotoUrl(
          msgs[i].answerContext?.photoUrl,
          owner: Supabase.instance.client.auth.currentUser?.id,
          origins: [widget.api.baseUrl, AppConfig.supabaseUrl],
          inventoryId: widget.api.inventoryContext?.inventoryId,
        );
        if (photoUrl != null) {
          msgs[i - 1] = msgs[i - 1].copyWith(photoUrl: photoUrl);
        }
      }
      _resetChat();
      _actionReplyIds.addAll(result.messages.map((message) => message.id));
      setState(() {
        _worldHome = false;
        _session.messages = msgs;
        _session.hasStarted = true;
        _assistantThread = assistant ?? (id == widget.assistantId);
        _threadTitle = result.conversation.title.isEmpty
            ? 'Conversation'
            : result.conversation.title;
        _session.conversationId = id;
      });
      unawaited(_loadRatings(id));
      widget.onChatStateChanged?.call(true);
      if (captureId == null) {
        _scrollToBottom();
      } else {
        unawaited(_revealHomeDraft(id, captureId, load));
      }
      return true;
    } catch (e) {
      if (!mounted ||
          load != _conversationLoad ||
          generation != _requestGeneration) {
        return false;
      }
      if (assistant == true && describeError(e).$2 == ErrorKind.notFound) {
        widget.onBindAssistant?.call(null);
        _resetChat();
        setState(() => _assistantThread = true);
        widget.onChatStateChanged?.call(true);
        return true;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(e).$1)));
    }
    return false;
  }

  Widget _inboxTitleMenu() {
    final idle = !_sending && !_pickingPhoto;
    return AppMenuButton(
      label: 'Chat options',
      items: [
        AppMenuItem('history', 'Chat history', 'clock', enabled: idle),
        AppMenuItem('new', 'New chat', 'square.and.pencil', enabled: idle),
        if (idle &&
            !_assistantThread &&
            _currentConversationId != null &&
            widget.assistantId == null)
          const AppMenuItem('bind', 'Use as FindEZ chat', 'bubble.left'),
        if (widget.onOpenInventory != null)
          const AppMenuItem('inventory', 'Inventory overview', 'shippingbox'),
        AppMenuItem('connections', 'Connections', 'link', enabled: idle),
      ],
      onSelected: (id) {
        switch (id) {
          case 'history':
            if (idle) _openHistory();
          case 'new':
            if (idle) _newChat();
          case 'bind':
            if (idle &&
                _currentConversationId != null &&
                widget.assistantId == null) {
              widget.onBindAssistant?.call(_currentConversationId);
              setState(() => _assistantThread = true);
            }
          case 'inventory':
            widget.onOpenInventory?.call();
          case 'connections':
            _selectChatSource('connections');
        }
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: ShapeDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChatPetal(28),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _assistantThread ? 'FindEZ' : _threadTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(CupertinoIcons.chevron_down, size: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    if (_scanningPreview) {
      return Align(
        alignment: Alignment.centerLeft,
        child: LiquidIconButton(
          tooltip: 'Back',
          icon: CupertinoIcons.chevron_left,
          onPressed: _returnToHome,
        ),
      );
    }
    if (widget.contextual) {
      return Row(
        children: [
          IconButton(
            tooltip: 'Chat history',
            onPressed: _sending ? null : _openHistory,
            icon: const Icon(CupertinoIcons.clock, size: 20),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'New chat',
            onPressed: _sending ? null : _resetChat,
            icon: const Icon(CupertinoIcons.square_pencil, size: 20),
          ),
        ],
      );
    }
    if (widget.worldHeading != null) {
      return Row(
        children: [
          if (widget.onBack != null)
            LiquidIconButton(
              tooltip: 'Back',
              icon: CupertinoIcons.chevron_left,
              onPressed: () {
                _returnToHome();
              },
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Center(
              child: widget.inboxChat
                  ? _inboxTitleMenu()
                  : Text(
                      'Ask',
                      key: const Key('ask-heading'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: ChatPalette.of(context).card,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 44,
              child: NotificationBell(api: widget.api),
            ),
          ),
          const SizedBox(width: 8),
          LiquidIconButton(
            tooltip: 'New chat',
            icon: CupertinoIcons.square_pencil,
            onPressed: _newChat,
          ),
        ],
      );
    }
    // The parent Scaffold consumes MediaQuery's keyboard inset when it resizes.
    final compact =
        (View.of(context).viewInsets.bottom > 0 ||
            MediaQuery.viewInsetsOf(context).bottom > 0) &&
        MediaQuery.textScalerOf(context).scale(18) > 36;
    final title = AppText(
      key: const Key('ask-heading'),
      'Ask',
      style: TextStyle(
        color: AppTheme.foreground(context, Color(0xFFF2F2F2)),
        fontSize: 18,
        fontWeight: AppTypography.weight,
        letterSpacing: 0,
        height: 1.2,
      ),
    );
    final reset = FrostedSurface(
      radius: 16,
      shadow: false,
      child: TextButton(
        onPressed: _resetChat,
        child: AppText(
          'New chat',
          style: TextStyle(
            color: AppTheme.foreground(context, Color(0xFF85858E)),
            fontSize: 13,
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: compact
          ? Row(
              children: [
                if (widget.onBack != null) _buildBack(),
                Expanded(child: title),
                IconButton(
                  tooltip: 'New chat',
                  onPressed: _resetChat,
                  icon: const Icon(Icons.add_comment_outlined),
                ),
              ],
            )
          : MediaQuery.textScalerOf(context).scale(18) > 36
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [if (widget.onBack != null) _buildBack(), title]),
                if (_session.messages.isNotEmpty) reset,
              ],
            )
          : Row(
              children: [
                if (widget.onBack != null) _buildBack(),
                Expanded(child: title),
                if (_session.messages.isNotEmpty) reset,
              ],
            ),
    );
  }

  void _returnToHome() {
    if (widget.inboxChat) {
      final capture =
          _previewDraft ??
          _session.messages.lastOrNull?.answerContext?.chatCapture;
      widget.onLeaveDraft?.call(
        capture?['status'] == 'draft' ? _currentConversationId : null,
      );
      _conversationLoad++;
      _openingInboxThread = false;
      _focusNode.unfocus();
      widget.onBack?.call();
      return;
    }
    final pending = _controller.text;
    _resetChat();
    _controller.text = pending;
    widget.onBack?.call();
  }

  Widget _buildBack() => IconButton(
    tooltip: 'Back',
    onPressed: () {
      if (widget.worldHeading != null) {
        _returnToHome();
      } else {
        widget.onBack?.call();
      }
    },
    icon: Icon(
      Icons.arrow_back_ios_new_rounded,
      size: 20,
      color: AppTheme.textPrimary(context),
    ),
  );

  Widget _buildEmptyState() => Padding(
    padding: EdgeInsets.symmetric(
      vertical: widget.worldHeading == null ? 64 : 22,
      horizontal: 16,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: ShinyStatusText(
          widget.worldHeading ?? 'What would you like to know?',
          heading: true,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textPrimary(context),
            fontSize: widget.worldHeading == null ? 22 : 24,
            fontWeight: AppTypography.weight,
            fontFamily: 'CupertinoSystemText',
            letterSpacing: 0,
            height: 1.25,
          ),
        ),
      ),
    ),
  );

  final _attachmentAnchor = GlobalKey();

  Future<void> _captureSource(String kind, {String? detectedBarcode}) async {
    if (_sending || _pickingPhoto) return;
    if (kind != 'barcode') {
      if (widget.onCaptureAction != null) {
        await widget.onCaptureAction!(kind);
        return;
      }
      final saved = await Navigator.of(context).push<bool>(
        ImportSheetPage(
          api: widget.api,
          pickOnOpen: true,
          location: widget.api.chatSpaceName ?? '',
          spaceId: widget.api.chatSpaceId,
        ).route(),
      );
      if (mounted && saved == true) widget.onInventoryMutated?.call();
      return;
    }
    if (_sending || _pickingPhoto || widget.api.worldKey == null) return;
    final generation = _requestGeneration;
    final conversationId = _currentConversationId;
    bool current() => mounted && generation == _requestGeneration;
    setState(() => _pickingPhoto = true);
    try {
      final code = detectedBarcode ?? await scanBarcodeForDraft(context);
      if (!current() || code == null) return;
      setState(() => _progress = 'Looking up barcode...');
      final result = await widget.api.collaboration(
        '/worlds/${widget.api.worldKey}/captures/barcode',
        method: 'POST',
        data: {
          'barcode': code,
          if (conversationId != null) 'conversation_id': conversationId,
        },
      );
      widget.api.assertCurrentContext();
      if (!mounted || !current()) return;
      final existing = result['existing_item'];
      if (result['found_in_inventory'] == true) {
        final itemId = existing is Map ? existing['item_id'] : null;
        final inventoryId = result['inventory_id'];
        final open = widget.onOpenDestination;
        if (itemId is! String || inventoryId is! String || open == null) {
          throw const AskRequestException(
            'This item could not be opened. Scan it again.',
          );
        }
        final link = AskResourceLink(
          kind: 'item',
          id: itemId,
          inventoryId: inventoryId,
          label: 'Scanned item',
        );
        if (AskResourceLink.parse(link.toJson()) == null) {
          throw const AskRequestException(
            'This scan did not identify a saved item.',
          );
        }
        await open(link.toJson());
        return;
      }
      final id = result['conversation_id'] as String;
      final assistant = _assistantThread;
      if (!await _loadConversation(id, assistant: assistant) || !mounted) {
        return;
      }
      if (assistant && widget.assistantId == null) {
        widget.onBindAssistant?.call(id);
      }
      setState(() => _pickingPhoto = false);
      // The durable draft is already visible before the model offers destinations.
      await _submit(
        'Help me review this extraction and choose where to save it.',
      );
    } catch (error) {
      if (mounted && current()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyApiError(error))));
      }
    } finally {
      if (mounted && current()) {
        setState(() {
          _pickingPhoto = false;
          _progress = null;
        });
      }
    }
  }

  Widget? get _sourceChips => _sources.isEmpty
      ? null
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final source in _sources)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InputChip(
                    avatar: Icon(
                      source.kind == 'file'
                          ? CupertinoIcons.doc
                          : CupertinoIcons.link,
                      size: 16,
                    ),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 190),
                      child: Text(
                        '${source.name}${source.truncated ? ' (excerpt)' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    tooltip:
                        '${source.name}${source.inventoryName == null ? '' : ' - ${source.inventoryName}'}',
                    onDeleted: _sending
                        ? null
                        : () => setState(() => _sources.remove(source)),
                    deleteButtonTooltipMessage: 'Remove ${source.name}',
                  ),
                ),
            ],
          ),
        );

  Future<void> _attachChatFile() async {
    if (_sending || _pickingPhoto) return;
    if (_sources.length >= 8 ||
        _sources.where((s) => s.kind == 'file').length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Use up to 8 sources, including up to 4 files.'),
        ),
      );
      return;
    }
    final generation = _requestGeneration;
    final owner = Supabase.instance.client.auth.currentUser?.id;
    bool current() =>
        mounted &&
        generation == _requestGeneration &&
        owner == Supabase.instance.client.auth.currentUser?.id;
    setState(() => _pickingPhoto = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'txt',
          'md',
          'jpg',
          'jpeg',
          'png',
          'webp',
          if (widget.api.chatSpaceId != null) ...[
            'csv',
            'json',
            'xlsx',
            'docx',
          ],
        ],
        withData: true,
      );
      if (!current() || result == null) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        throw const AskRequestException(
          'Choose a nonempty file smaller than 10 MB.',
        );
      }
      if ([
        'jpg',
        'jpeg',
        'png',
        'webp',
      ].contains(file.extension?.toLowerCase())) {
        setState(() => _photo = AskPhoto(bytes: bytes));
        return;
      }
      final source = await widget.api.readChatFile(bytes, file.name);
      if (!mounted || !current()) return;
      if (_sources.fold<int>(0, (count, s) => count + (s.text?.length ?? 0)) +
              (source.text?.length ?? 0) >
          48000) {
        throw const AskRequestException(
          'These files are too long together. Remove a file before adding another.',
        );
      }
      setState(() {
        if (!_sources.any((s) => s.key == source.key)) _sources.add(source);
      });
    } catch (error) {
      if (!mounted || !current()) return;
      final detail = error is dio.DioException
          ? (error.response?.data is Map
                ? error.response?.data['detail']
                : null)
          : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is AskRequestException
                ? error.message
                : detail is String
                ? detail
                : 'Could not read this file. Try a text-based PDF, TXT or Markdown file.',
          ),
        ),
      );
    } finally {
      if (current()) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _worldAttachmentMenu() async {
    if (_sending || _pickingPhoto || _sourceMenuOpen) return;
    final generation = _requestGeneration;
    setState(() => _sourceMenuOpen = true);
    final selected = await showChatSourceMenu(
      context,
      _attachmentAnchor,
      nativeAttach: usesNativeChatMenu,
      questionsOnly: widget.api.chatSpaceId != null,
      allowSpaceImport: widget.api.chatSpaceId != null && widget.api.canEdit,
      initialPage: widget.api.chatSpaceId != null ? 'attach' : 'root',
    );
    if (!mounted) return;
    setState(() => _sourceMenuOpen = false);
    if (selected == null || generation != _requestGeneration) return;
    await _selectChatSource(selected);
  }

  Future<void> _selectChatSource(String selected) async {
    if (!mounted || _sending || _pickingPhoto) return;
    final generation = _requestGeneration;
    if (widget.api.chatSpaceId != null &&
        ![
          'open',
          'camera',
          'library',
          'file',
          if (widget.api.canEdit) 'spreadsheet',
        ].contains(selected)) {
      return;
    }
    if (selected == 'open') {
      await _worldAttachmentMenu();
    } else if (selected == 'auto_extract') {
      await _attachPhoto(autoExtract: true);
    } else if (selected == 'camera' || selected == 'library') {
      await _attachPhoto(source: selected == 'camera');
    } else if (selected == 'file') {
      await _attachChatFile();
    } else if (selected == 'connections') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AssistantConnectionsPage(api: widget.api),
        ),
      );
    } else if (['space', 'item', 'project', 'document'].contains(selected)) {
      final result = await Navigator.of(context).push<List<ChatSource>>(
        MaterialPageRoute(
          builder: (_) => ChatContextPicker(
            api: widget.api,
            kind: selected,
            selected: _sources,
          ),
        ),
      );
      if (!mounted || generation != _requestGeneration || result == null) {
        return;
      }
      widget.api.assertCurrentContext();
      setState(() {
        _sources.clear();
        _sources.addAll(result);
      });
    } else {
      await _captureSource(selected);
    }
  }

  Future<void> _attachPhoto({
    bool? source,
    bool autoExtract = false,
    bool nativeScan = false,
  }) async {
    if (_sending || _pickingPhoto) return;
    final generation = _requestGeneration;
    final owner = Supabase.instance.client.auth.currentUser?.id;
    final camera =
        source ??
        await showPhotoSourceSheet(
          context,
          scanning: autoExtract && !widget.contextual,
        );
    if (camera == null || !mounted || generation != _requestGeneration) return;
    if (camera && !await _consumeCameraHint()) return;
    if (!mounted || generation != _requestGeneration) return;
    setState(() => _pickingPhoto = true);
    var picked = false;
    String? detectedBarcode;
    try {
      AskPhoto? photo;
      if (widget.photoPicker != null) {
        photo = await widget.photoPicker!(camera);
      } else if (camera &&
          (nativeScan || autoExtract) &&
          usesNativePresentation) {
        final captured = await _nativeScanCamera.capture(
          dark: Theme.of(context).brightness == Brightness.dark,
        );
        detectedBarcode = captured?.barcode;
        if (captured?.photo != null) photo = AskPhoto(bytes: captured!.photo!);
      } else {
        final file = await ImagePicker().pickImage(
          source: camera ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 92,
          requestFullMetadata: false,
        );
        if (file != null) {
          if (await file.length() > AskPhoto.maxBytes) {
            throw const AskRequestException(
              'Choose a photo smaller than 10 MB.',
            );
          }
          photo = AskPhoto(bytes: await file.readAsBytes());
        }
      }
      if (!mounted ||
          generation != _requestGeneration ||
          owner != Supabase.instance.client.auth.currentUser?.id) {
        return;
      }
      if (photo != null &&
          (photo.bytes.isEmpty || photo.bytes.length > AskPhoto.maxBytes)) {
        throw const AskRequestException(
          'Choose a valid photo smaller than 10 MB.',
        );
      }
      if (photo != null) {
        picked = true;
        setState(() => _photo = photo);
      }
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AppText(
            error is AskRequestException
                ? error.message
                : 'Could not open the photo. Check camera or photo access in Settings.',
          ),
        ),
      );
    } finally {
      if (mounted && generation == _requestGeneration) {
        setState(() => _pickingPhoto = false);
      }
    }
    if (detectedBarcode != null &&
        mounted &&
        generation == _requestGeneration) {
      await _captureSource('barcode', detectedBarcode: detectedBarcode);
      return;
    }
    if (picked &&
        mounted &&
        generation == _requestGeneration &&
        widget.api.worldKey != null &&
        autoExtract) {
      await _extractPreview();
    }
  }

  void _closeCapturePreview() {
    if (!_scanningPreview && _previewDraft != null) {
      _publishPreview();
      return;
    }
    // Closing an unfinished extraction must retire its stream and restore the
    // regular home when there is no conversation, without clearing typed text.
    _scanGeneration++;
    final active = _activeScan;
    _activeScan = null;
    if (active != null) unawaited(active.cancel());
    final hasMessages = _session.messages.isNotEmpty;
    setState(() {
      _scanningPreview = false;
      _pickingPhoto = false;
      _scanProgress = null;
      _previewDraft = null;
      _previewPhoto = null;
      _scanRegions = const [];
      _worldHome = !hasMessages;
      if (!hasMessages) _currentConversationId = null;
    });
    widget.onChatStateChanged?.call(hasMessages);
  }

  void _publishPreview() {
    final draft = _previewDraft;
    if (draft == null) return;
    setState(() {
      _worldHome = false;
      _session.hasStarted = true;
      _session.messages.add(
        _ChatMessage(
          role: 'assistant',
          content: '',
          timestamp: _nowTs(),
          answerContext: AskAnswerContext(chatCapture: draft),
        ),
      );
      _previewDraft = null;
      _previewPhoto = null;
    });
    widget.onChatStateChanged?.call(true);
    _scrollToBottom();
  }

  Future<void> _extractPreview() async {
    final photo = _photo;
    if (photo == null || _sending || _scanningPreview) return;
    final generation = ++_scanGeneration;
    _focusNode.unfocus();
    setState(() {
      _scannerReviewOpen = false;
      _scannerRetry = null;
      _previewDraft = null;
      _previewPhoto = ResizeImage(
        MemoryImage(photo.bytes),
        width: 1536,
        height: 1536,
        policy: ResizeImagePolicy.fit,
      );
      _scanRegions = const [];
      _photo = null;
      _scanningPreview = true;
      _scanConversationReady = false;
      _pickingPhoto = true;
      _worldHome = false;
      _scanProgress = 'Reading your photo...';
    });
    widget.onChatStateChanged?.call(true);
    final iterator = StreamIterator(
      widget.api.aiPhotoQuestionStream(
        message: '',
        photo: AskPhoto(bytes: photo.bytes, autoExtract: true),
        conversationId: _currentConversationId,
        previewOnly: true,
      ),
    );
    _activeScan = iterator;
    try {
      var completed = false;
      while (await iterator.moveNext()) {
        if (!mounted || generation != _scanGeneration) return;
        final event = iterator.current;
        if (event.conversationId != null) {
          setState(() {
            _currentConversationId = event.conversationId;
            _scanConversationReady = true;
          });
        }
        if (event.type == 'status') {
          setState(() => _scanProgress = event.message);
        }
        if (event.type == 'scan_regions') {
          setState(
            () => _scanRegions = applyScanRegions(_scanRegions, event.result),
          );
        }
        if (event.answerContext?.chatCapture != null) {
          setState(() => _previewDraft = event.answerContext!.chatCapture);
        }
        if (event.type == 'done') {
          completed = true;
          break;
        }
      }
      if (!completed || _previewDraft == null) {
        throw StateError('Extraction interrupted');
      }
    } catch (_) {
      if (mounted && generation == _scanGeneration) {
        void retry() {
          setState(() => _photo = photo);
          unawaited(_extractPreview());
        }

        if (usesNativeScanProgress) {
          setState(() => _scannerRetry = retry);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Could not finish scanning. Your photo is ready to retry.',
              ),
              action: SnackBarAction(label: 'Retry', onPressed: retry),
            ),
          );
        }
      }
    } finally {
      unawaited(iterator.cancel());
      if (mounted && generation == _scanGeneration) {
        _activeScan = null;
        setState(() {
          _scanningPreview = false;
          _pickingPhoto = false;
          _scanProgress = null;
        });
      }
    }
  }

  Widget _capturePreviewSurface(BoxConstraints bounds, Widget child) {
    if (_previewPhoto == null &&
        const ['text', 'spreadsheet'].contains(_previewDraft?['source_kind'])) {
      return LiquidSurface(radius: 26, child: child);
    }
    return LiquidSurface(
      radius: 28,
      quiet: true,
      child: SizedBox(
        height: _previewPhoto == null ? null : bounds.maxHeight,
        child: child,
      ),
    );
  }

  bool get _nativePhotoReview =>
      usesNativePresentation &&
      !_scanningPreview &&
      _previewPhoto != null &&
      _previewDraft?['status'] == 'draft' &&
      _currentConversationId != null;

  Widget _nativeReviewLauncher() => Row(
    children: [
      Expanded(
        child: TextButton.icon(
          onPressed: () => _previewKey.currentState?.presentPhotoReview(),
          icon: const Icon(CupertinoIcons.photo),
          label: const Text('Review scan'),
        ),
      ),
      IconButton(
        tooltip: 'Keep draft in chat',
        icon: const Icon(CupertinoIcons.xmark),
        onPressed: _closeCapturePreview,
      ),
      ChatCaptureCard(
        nativeReviewHost: true,
        key: _previewKey,
        api: widget.api,
        conversationId: _currentConversationId!,
        draft: _previewDraft!,
        photo: _previewPhoto,
        embedded: true,
        reviewHeader: ScanPhotoFrame(
          image: _previewPhoto!,
          scanning: false,
          height: 180,
        ),
        onChanged: _onCaptureChanged,
        onSpaceCreated: widget.onInventoryMutated,
        onSaved: () {
          if (_previewDraft?['status'] != 'saved') return;
          _controller.clear();
          _publishPreview();
          widget.onInventoryMutated?.call();
        },
      ),
    ],
  );

  Widget _capturePreview() => _nativePhotoReview
      ? _nativeReviewLauncher()
      : ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                (_previewPhoto == null ? .64 : .78),
          ),
          child: LayoutBuilder(
            builder: (context, bounds) =>
                _scanningPreview &&
                    _previewPhoto != null &&
                    usesNativeScanProgress
                ? SizedBox(
                    height: bounds.maxHeight,
                    child: NativeScanProgress(
                      image: _previewPhoto!,
                      message: _scanProgress ?? 'Reading your photo...',
                      regions: _scanRegions,
                      onStop: _closeCapturePreview,
                    ),
                  )
                : _capturePreviewSurface(
                    bounds,
                    Material(
                      color: Colors.transparent,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding:
                                bounds.maxHeight < 160 ||
                                    MediaQuery.viewInsetsOf(context).bottom > 0
                                ? const EdgeInsets.fromLTRB(18, 0, 10, 0)
                                : const EdgeInsets.fromLTRB(18, 10, 10, 8),
                            child: Row(
                              children: [
                                const Spacer(),
                                IconButton(
                                  tooltip: _scanningPreview
                                      ? 'Stop scanning'
                                      : _previewDraft == null
                                      ? 'Cancel extraction'
                                      : 'Keep draft in chat',
                                  icon: const Icon(
                                    CupertinoIcons.xmark,
                                    size: 18,
                                  ),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: .05),
                                    minimumSize: const Size(44, 44),
                                  ),
                                  onPressed: _closeCapturePreview,
                                ),
                              ],
                            ),
                          ),
                          if (_previewPhoto != null &&
                              _previewDraft == null &&
                              bounds.maxHeight > 200)
                            ConstrainedBox(
                              // The frame animates its height while the keyboard and
                              // replies can shrink this viewport immediately.
                              constraints: BoxConstraints(
                                maxHeight: bounds.maxHeight - 80,
                              ),
                              child: ScanPhotoFrame(
                                image: _previewPhoto!,
                                scanning: _scanningPreview,
                                regions: _scanningPreview
                                    ? _scanRegions
                                    : const [],
                                height: _scanningPreview
                                    ? math.min(
                                        300,
                                        math.max(64, bounds.maxHeight - 200),
                                      )
                                    : math.min(
                                        128,
                                        math.max(48, bounds.maxHeight - 330),
                                      ),
                              ),
                            ),
                          if (_scanningPreview)
                            Flexible(
                              child: SingleChildScrollView(
                                child: ExtractionProgressPanel(
                                  message:
                                      _scanProgress ?? 'Reading your photo...',
                                  regions: _scanRegions,
                                ),
                              ),
                            ),
                          if (_previewDraft != null &&
                              _currentConversationId != null)
                            Flexible(
                              child: ChatCaptureCard(
                                key: _previewKey,
                                api: widget.api,
                                conversationId: _currentConversationId!,
                                draft: _previewDraft!,
                                embedded: true,
                                photo: _previewPhoto,
                                reviewHeader: _previewPhoto == null
                                    ? null
                                    : ScanPhotoFrame(
                                        image: _previewPhoto!,
                                        scanning: false,
                                        height: 180,
                                      ),
                                disabled: _scanningPreview,
                                onChanged: _onCaptureChanged,
                                onSpaceCreated: widget.onInventoryMutated,
                                onSaved: () {
                                  if (_previewDraft?['status'] != 'saved') {
                                    return;
                                  }
                                  _controller.clear();
                                  _publishPreview();
                                  widget.onInventoryMutated?.call();
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        );

  _ChatMessage? _captureOwner(Object? id) {
    if (id is! String) return null;
    _ChatMessage? first;
    for (final message in _session.messages) {
      if (message.answerContext?.chatCapture?['id'] != id) continue;
      if (message.messageId == id) return message;
      first ??= message;
    }
    return first;
  }

  void _onCaptureChanged(Map<String, dynamic> updated) {
    if (!mounted) return;
    final id = updated['id'];
    if (id is! String) return;
    // A later reply can carry a snapshot taken before the save completed.
    for (final previous in [
      _previewDraft,
      ..._session.messages.map((message) => message.answerContext?.chatCapture),
    ]) {
      if (previous == null || previous['id'] != id) continue;
      final wasSaved = previous['status'] == 'saved';
      final isSaved = updated['status'] == 'saved';
      if (wasSaved != isSaved) {
        if (wasSaved) updated = previous;
      } else if ((previous['revision'] as int? ?? 0) >
          (updated['revision'] as int? ?? 0)) {
        updated = previous;
      }
    }
    final action = completedCaptureAction(updated);
    if (action != null) widget.onSetupDone?.call(action);
    setState(() {
      if (_previewDraft?['id'] == updated['id']) _previewDraft = updated;
      for (var i = 0; i < _session.messages.length; i++) {
        final message = _session.messages[i];
        final data = message.answerContext;
        if (data?.chatCapture?['id'] != updated['id']) continue;
        _session.messages[i] = message.copyWith(
          answerContext: AskAnswerContext(
            chatCapture: updated,
            photoAttachment: data!.photoAttachment,
            question: data.question,
            worldActions: data.worldActions,
            resourceLinks: data.resourceLinks,
            sources: data.sources,
            rows: data.rows,
            rowsTruncated: data.rowsTruncated,
            photoUrl: data.photoUrl,
            pendingActions: data.pendingActions,
          ),
        );
      }
    });
  }

  void _onItemActionResult(ChatItemActionResult result) {
    if (!mounted) return;
    // ListView may dispose offscreen cards. Retain the actual receipt on the
    // message itself so scrolling back never shows a confirmed card as pending.
    setState(() {
      for (var i = 0; i < _session.messages.length; i++) {
        final message = _session.messages[i];
        final data = message.answerContext;
        if (data == null ||
            !data.pendingActions.any(
              (action) => action.id == result.action.id,
            )) {
          continue;
        }
        _session.messages[i] = message.copyWith(
          answerContext: AskAnswerContext(
            chatCapture: data.chatCapture,
            photoAttachment: data.photoAttachment,
            question: data.question,
            worldActions: data.worldActions,
            resourceLinks: data.resourceLinks,
            sources: data.sources,
            rows: data.rows,
            rowsTruncated: data.rowsTruncated,
            photoUrl: data.photoUrl,
            pendingActions: data.pendingActions
                .map(
                  (action) =>
                      action.id == result.action.id ? result.action : action,
                )
                .toList(),
          ),
        );
      }
    });
    if (result.action.status != 'confirmed') return;
    widget.onInventoryMutated?.call();
    unawaited(_prefetchInventorySnapshot());
    final text = result.assistantMessage;
    final replyId = result.replyId;
    if (text == null ||
        text.isEmpty ||
        replyId == null ||
        !_actionReplyIds.add(replyId)) {
      return;
    }
    final index = _session.messages.length;
    setState(
      () => _session.messages.add(
        _ChatMessage(
          role: 'assistant',
          content: '',
          timestamp: _nowTs(),
          isStreaming: true,
          live: true,
        ),
      ),
    );
    _enqueuePresentation(index, text);
    _completePresentation(index, null, canonical: text);
  }

  Future<void> _answerQuestion(
    ChatQuestion question, {
    String? selected,
    Future<void> Function()? browseSpaces,
  }) async {
    if (_sending || _questionOpen || _answeredQuestions.contains(question.id)) {
      return;
    }
    final generation = _requestGeneration;
    _questionOpen = true;
    _focusNode.unfocus();
    try {
      var browse = false;
      final reply =
          selected ??
          await showChatQuestion(
            context,
            question,
            onBrowseSpaces: browseSpaces == null ? null : () => browse = true,
          );
      if (!mounted || generation != _requestGeneration || _sending) return;
      if (browse) {
        await browseSpaces!();
        return;
      }
      if (reply == null) return;
      if (reply.isEmpty) {
        _focusNode.requestFocus();
        return;
      }
      setState(() => _answeredQuestions.add(question.id));
      unawaited(_submit(reply));
    } finally {
      _questionOpen = false;
    }
  }

  Widget _answerView(_ChatMessage message, bool isTyping) => AskAnswerView(
    key: ValueKey('answer-${message.timestamp}'),
    chatBubble: widget.inboxChat || widget.contextual,
    refined: widget.worldHeading != null || widget.contextual,
    answer: isTyping
        ? _renderableStreamingMarkdown(message.content)
        : message.content,
    contextData: message.answerContext,
    isLoading: isTyping,
    animateChunks: message.live,
    api: widget.api,
    onActionResult: _onItemActionResult,
    onOpenResource: widget.onOpenDestination == null
        ? null
        : (link) => unawaited(widget.onOpenDestination!(link.toJson())),
    pendingMessage: _progress ?? 'Checking your things...',
    onOpenSource:
        message.navHint?['type'] != 'project_kit' ||
            message.answerContext?.sources
                    .where((source) => source.kind == 'project')
                    .length !=
                1
        ? null
        : () => unawaited(_openNavHint(message.navHint!)),
  );

  Widget _buildAssistantMessage(_ChatMessage message, bool isTyping) {
    final draft = message.answerContext?.chatCapture;
    final question = message.answerContext?.question;
    final ownsDraft =
        draft != null &&
        _currentConversationId != null &&
        identical(message, _captureOwner(draft['id']));
    final draftHandlesSpace =
        ownsDraft &&
        draft['source_kind'] == 'text' &&
        question != null &&
        question.offersSpaces;
    final questionActive =
        !isTyping &&
        !message.failed &&
        question != null &&
        identical(message, _session.messages.last) &&
        !_answeredQuestions.contains(question.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (message.failed || message.onRetry != null && !isTyping)
          ChatCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                _answerView(message, isTyping),
                if (message.onRetry != null && !isTyping)
                  TextButton.icon(
                    onPressed: _sending ? null : message.onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry response'),
                  ),
              ],
            ),
          )
        else
          _answerView(message, isTyping),
        if (questionActive && !draftHandlesSpace)
          if (widget.worldHeading == null && !widget.contextual)
            TextButton(
              onPressed: () => _answerQuestion(question),
              child: const Text('Answer question'),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ChatQuestionOptions(
                question: question,
                inline: true,
                showPrompt: !message.content.contains(question.prompt),
                onReply: (reply) => _answerQuestion(question, selected: reply),
              ),
            ),
        if (!isTyping && ownsDraft)
          ChatCaptureCard(
            key: _captureKeys.putIfAbsent(
              draft['id'] as String,
              () => GlobalKey<ChatCaptureCardState>(),
            ),
            api: widget.api,
            conversationId: _currentConversationId!,
            draft: draft,
            onAsk: (question) => unawaited(_submit(question)),
            onChooseSuggestedSpace: draftHandlesSpace && questionActive
                ? (browse) => _answerQuestion(question, browseSpaces: browse)
                : null,
            onSpaceCreated: widget.onInventoryMutated,
            creationAction: _creationForCapture(draft),
            disabled: _sending,
            onChanged: _onCaptureChanged,
            onSaved: widget.onInventoryMutated,
            onOpenResource: widget.onOpenDestination == null
                ? null
                : (link) => unawaited(widget.onOpenDestination!(link.toJson())),
          ),
        if (!isTyping && message.answerContext?.photoAttachment != null)
          ChatPhotoAttachmentCard(
            key: ValueKey(message.answerContext!.photoAttachment!['id']),
            api: widget.api,
            attachment: message.answerContext!.photoAttachment!,
            onSaved: widget.onInventoryMutated,
            onChanged: (updated) {
              final target = message.answerContext!.photoAttachment!;
              target.clear();
              target.addAll(updated);
            },
          ),
        if (!isTyping)
          for (final action
              in message.answerContext?.worldActions ??
                  <Map<String, dynamic>>[])
            if (action['capture_destination'] is! Map ||
                !_session.messages.any(
                  (m) =>
                      m.answerContext?.chatCapture?['id'] ==
                      (action['capture_destination'] as Map)['capture_id'],
                ))
              WorldActionCard(
                key: ValueKey(action['id']),
                onCaptureChanged: _onCaptureChanged,
                api: widget.api,
                action: action,
                onOpenResource: widget.onOpenDestination == null
                    ? null
                    : (link) =>
                          unawaited(widget.onOpenDestination!(link.toJson())),
                onSaved: () {
                  final plan = action['plan'];
                  if (plan is Map &&
                      plan['inventories'] is List &&
                      (plan['inventories'] as List).whereType<Map>().any(
                        (i) =>
                            i['items'] is List &&
                            (i['items'] as List).isNotEmpty,
                      )) {
                    widget.onSetupDone?.call(FirstSpaceAction.chat);
                  }
                  widget.onInventoryMutated?.call();
                },
                onChanged: (updated) {
                  action.clear();
                  action.addAll(updated);
                },
              ),
      ],
    );
  }

  Map<String, dynamic>? _creationForCapture(Map<String, dynamic> draft) {
    for (final message in _session.messages.reversed) {
      for (final action
          in message.answerContext?.worldActions ?? <Map<String, dynamic>>[]) {
        final binding = action['capture_destination'];
        if (binding is Map &&
            binding['capture_id'] == draft['id'] &&
            (action['status'] == 'pending' ||
                action['status'] == 'confirmed')) {
          return action;
        }
      }
    }
    return null;
  }

  Widget _photoPreview() => Padding(
    key: const Key('ask-photo-preview'),
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        InkWell(
          onTap: _sending ? null : _attachPhoto,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _photo!.bytes,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              semanticLabel: 'Attached photo. Tap to replace.',
              errorBuilder: (_, _, _) => const SizedBox(
                width: 64,
                height: 64,
                child: Icon(
                  Icons.broken_image_outlined,
                  semanticLabel: 'Photo preview unavailable',
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Photo attached')),
        IconButton(
          tooltip: 'Remove photo',
          onPressed: _sending ? null : () => setState(() => _photo = null),
          icon: const Icon(Icons.close, size: 20),
        ),
      ],
    ),
  );

  Widget _worldLanding(bool canSend, bool compact) => LayoutBuilder(
    builder: (context, bounds) {
      final composer = ConstrainedBox(
        key: _landingComposerKey,
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _voiceDimmed(_buildEmptyState()),
              const SizedBox(height: 12),
              if (_previewDraft != null || _scanningPreview) _capturePreview(),
              if (_photo != null) _photoPreview(),
              WorldComposer(
                hintOverride: widget.inboxChat
                    ? 'Talk to your inventory'
                    : _firstChatHint && widget.onFirstSpaceStart != null
                    ? 'I have 22 bearings in the pit cart, bin A1'
                    : null,
                onCamera: widget.inboxChat || widget.contextual
                    ? () => unawaited(_selectChatSource('camera'))
                    : null,
                onFirstCamera: _cameraHint && !_sending && !_pickingPhoto
                    ? _firstCamera
                    : null,
                sourceChips: _sourceChips,
                menuOpen: _sourceMenuOpen,
                attachmentKey: _attachmentAnchor,
                onSourceSelected: (value) =>
                    unawaited(_selectChatSource(value)),
                controller: _controller,
                focusNode: _focusNode,
                onChanged: (_) => setState(() {}),
                onAttach: _sending || _pickingPhoto
                    ? null
                    : _worldAttachmentMenu,
                onVoice: _sending ? null : _toggleListening,
                onVoiceStart: _sending ? null : () => unawaited(_startVoice()),
                onVoiceEnd: () => unawaited(_voice.capture.release()),
                onVoiceCancel: _voice.cancel,
                voiceSession: _voice,
                onStop: _sending ? _stopResponse : null,
                onSend: canSend
                    ? () => unawaited(_submit(_controller.text))
                    : null,
                busy: (_sending && !_canQueueFollowUp) || _pickingPhoto,
                listening: _isListening,
                compact: compact,
              ),
            ],
          ),
        ),
      );
      if (widget.onFirstSpaceStart != null &&
          !compact &&
          _photo == null &&
          !_voice.active &&
          !_sending &&
          !_pickingPhoto) {
        return FirstSpaceAskLanding(
          composer: composer,
          height: bounds.maxHeight,
          composerLift: _firstSpaceLift,
          onStart: widget.onFirstSpaceStart!,
        );
      }
      final playReturn = _pendingFirstSpaceReturn && !compact;
      if (playReturn) {
        // A save can finish inside capture or chat. Play on the next Ask landing.
        _pendingFirstSpaceReturn = false;
        _firstSpaceReturnGeneration++;
      }
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_firstSpaceReturnGeneration),
              tween: Tween(begin: playReturn ? 0 : 1, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              child: composer,
              builder: (_, progress, child) => reduceMotion
                  ? Opacity(opacity: progress, child: child)
                  : Transform.translate(
                      offset: Offset(0, -_firstSpaceLift * (1 - progress)),
                      child: child,
                    ),
            ),
          ),
        ),
      );
    },
  );

  Widget _daySeparator(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final today = DateTime.now();
    final local = MaterialLocalizations.of(context);
    final label = DateUtils.isSameDay(date, today)
        ? local.currentDateLabel
        : local.formatMediumDate(date);
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 6, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: ShapeDecoration(
          color: colors.onSurface.withValues(alpha: .06),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _messageEntrance(_ChatMessage message, Widget child) {
    final queued =
        message.role == 'user' &&
        _queuedFollowUps.isNotEmpty &&
        _session.messages.reversed
            .where((m) => m.role == 'user')
            .take(_queuedFollowUps.length)
            .contains(message);
    if (queued) {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Opacity(opacity: .65, child: child),
          Text('Queued', style: Theme.of(context).textTheme.bodySmall),
        ],
      );
    } else if (!message.isStreaming &&
        !message.failed &&
        message.content.isNotEmpty) {
      final index = _session.messages.indexOf(message);
      int userIndex = index;
      while (userIndex >= 0 && _session.messages[userIndex].role != 'user') {
        userIndex--;
      }
      final prompt = userIndex >= 0 ? _session.messages[userIndex] : null;
      final answerIndex = message.role == 'assistant'
          ? index
          : (index + 1 < _session.messages.length &&
                    _session.messages[index + 1].role == 'assistant'
                ? index + 1
                : -1);
      final answer = answerIndex >= 0 ? _session.messages[answerIndex] : null;
      void retry() {
        if (_sending || prompt == null || answer == null) return;
        if (answer.onRetry != null) {
          answer.onRetry!();
          return;
        }
        if (answer.messageId == null) return;
        unawaited(
          _submit(
            prompt.content,
            userAlreadyAdded: true,
            requestId: answer.messageId,
            retryOf: answer.messageId,
            retryAssistantIndex: answerIndex,
          ),
        );
      }

      child = Column(
        crossAxisAlignment: message.role == 'user'
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          child,
          MessageActions(
            api: widget.api,
            content: message.content,
            timestamp: message.timestamp,
            isUser: message.role == 'user',
            messageId: message.messageId,
            rating: _responseRatings[message.messageId],
            onRating: (rating) =>
                setState(() => _responseRatings[message.messageId!] = rating),
            onRetry:
                !_sending &&
                    ((widget.api.worldKey != null &&
                            answer?.messageId != null) ||
                        answer?.onRetry != null)
                ? retry
                : null,
          ),
        ],
      );
    }
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey('${message.role}-${message.timestamp}'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, value, content) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: reduce ? Offset.zero : Offset(0, 6 * (1 - value)),
          child: content,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    widget.onRegisterAnnouncementIdle?.call(
      () =>
          mounted &&
          !_sending &&
          !_pickingPhoto &&
          !_scanningPreview &&
          _previewDraft == null &&
          !_voice.active &&
          _controller.text.trim().isEmpty,
    );
    super.build(context);
    return Theme(
      data: ChatPalette.of(context).theme(Theme.of(context)),
      child: Builder(builder: _buildChat),
    );
  }

  Widget _buildChat(BuildContext context) {
    if (_openingInboxThread) {
      return SafeArea(
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: BackButton(onPressed: _returnToHome),
            ),
            const Center(child: CupertinoActivityIndicator()),
          ],
        ),
      );
    }
    final keyboardVisible =
        View.of(context).viewInsets.bottom > 0 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final compactComposer =
        keyboardVisible &&
        (widget.contextual || MediaQuery.textScalerOf(context).scale(16) > 32);
    final canSend =
        !_savingCapture &&
        (!_scanningPreview || _scanConversationReady) &&
        (!_pickingPhoto || _scanningPreview) &&
        (_controller.text.trim().isNotEmpty ||
            _photo != null ||
            _sources.isNotEmpty) &&
        (!_sending || _canQueueFollowUp);

    if (usesNativeScanProgress &&
        _previewPhoto != null &&
        !_scannerReviewOpen &&
        (_scanningPreview || _scannerRetry != null || _previewDraft != null)) {
      return SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Center(
                    child: Text(
                      'Auto extract',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: AppTypography.weight,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: LiquidIconButton(
                      tooltip: _scanningPreview
                          ? 'Back, stop scanning'
                          : 'Back',
                      icon: CupertinoIcons.chevron_left,
                      onPressed: _closeCapturePreview,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: NativeScanProgress(
                key: ValueKey(_scanGeneration),
                image: _previewPhoto!,
                message: _scanProgress ?? 'Reading your photo...',
                regions: _scanRegions,
                draft: _previewDraft,
                complete:
                    !_scanningPreview &&
                    _scannerRetry == null &&
                    _previewDraft != null,
                onStop: _closeCapturePreview,
                onReview: () {
                  setState(() => _scannerReviewOpen = true);
                  final generation = _scanGeneration;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted &&
                        generation == _scanGeneration &&
                        _nativePhotoReview) {
                      unawaited(_previewKey.currentState?.presentPhotoReview());
                    }
                  });
                },
                onRetry: _scannerRetry,
                onScanAgain: () {
                  _publishPreview();
                  unawaited(_attachPhoto(autoExtract: true));
                },
              ),
            ),
          ],
        ),
      );
    }
    if (!widget.inboxChat &&
        widget.worldHeading != null &&
        (_worldHome ||
            (_session.messages.isEmpty && _currentConversationId == null)) &&
        _previewDraft == null &&
        !_scanningPreview) {
      return _worldLanding(canSend, keyboardVisible || compactComposer);
    }
    if (widget.worldHeading != null || widget.contextual) {
      return Scaffold(
        resizeToAvoidBottomInset: !widget.inPageView,
        backgroundColor: ChatPalette.of(context).canvas,
        body: ChatViewport(
          onReaderScroll: (atBottom) => _followTranscript = atBottom,
          header: _buildHeader(),
          controller: _scrollController,
          preview: _previewDraft != null || _scanningPreview
              ? _capturePreview()
              : null,
          messages: [
            if (_assistantThread &&
                widget.welcome != null &&
                _previewDraft == null)
              widget.welcome!(
                _session.messages.isEmpty && _currentConversationId == null,
              ),
            if (_session.messages.isEmpty &&
                _currentConversationId != null &&
                _previewDraft == null &&
                !_scanningPreview)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'No messages were saved in this chat. If a photo scan did not finish, attach the photo again to retry.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            if (widget.contextual &&
                _currentConversationId == null &&
                _session.messages.isEmpty &&
                !keyboardVisible)
              _buildEmptyState(),
            for (final (i, message) in _session.messages.indexed) ...[
              if ((widget.inboxChat || widget.contextual) &&
                  (i == 0 ||
                      !DateUtils.isSameDay(
                        DateTime.fromMillisecondsSinceEpoch(message.timestamp),
                        DateTime.fromMillisecondsSinceEpoch(
                          _session.messages[i - 1].timestamp,
                        ),
                      )))
                _daySeparator(message.timestamp),
              ..._summariesAt(i),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _messageEntrance(
                  message,
                  message.role == 'user'
                      ? AskQuestionCard(
                          inbox: widget.inboxChat,
                          answered:
                              i + 1 < _session.messages.length &&
                              _session.messages[i + 1].role == 'assistant' &&
                              !_session.messages[i + 1].failed &&
                              _session.messages[i + 1].content.isNotEmpty,
                          compact: true,
                          question: message.content,
                          voiceDuration: message.voiceDuration,
                          photoBytes: message.photo?.bytes,
                          photoUrl: message.photoUrl,
                        )
                      : _buildAssistantMessage(
                          message,
                          message.isStreaming ||
                              _session.messages.indexOf(message) ==
                                  _fakeTypingAssistantIndex,
                        ),
                ),
              ),
            ],
            ..._summariesAt(_session.messages.length),
          ],
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_photo != null) _photoPreview(),
              WorldComposer(
                conversation: true,
                hintOverride: widget.inboxChat
                    ? 'Talk to your inventory'
                    : _firstChatHint && widget.onFirstSpaceStart != null
                    ? 'I have 22 bearings in the pit cart, bin A1'
                    : null,
                onCamera: widget.inboxChat || widget.contextual
                    ? () => unawaited(_selectChatSource('camera'))
                    : null,
                onFirstCamera: _cameraHint && !_sending && !_pickingPhoto
                    ? _firstCamera
                    : null,
                sourceChips: _sourceChips,
                menuOpen: _sourceMenuOpen,
                attachmentKey: _attachmentAnchor,
                onSourceSelected: (value) =>
                    unawaited(_selectChatSource(value)),
                controller: _controller,
                focusNode: _focusNode,
                onChanged: (_) => setState(() {}),
                onAttach: _sending || _pickingPhoto
                    ? null
                    : widget.contextual && widget.api.chatSpaceId == null
                    ? _attachPhoto
                    : _worldAttachmentMenu,
                onVoice: _sending ? null : _toggleListening,
                onVoiceStart: _sending ? null : () => unawaited(_startVoice()),
                onVoiceEnd: () => unawaited(_voice.capture.release()),
                onVoiceCancel: _voice.cancel,
                voiceSession: _voice,
                onStop: _sending ? _stopResponse : null,
                onSend: canSend
                    ? () => unawaited(_submit(_controller.text))
                    : null,
                busy:
                    (_sending && !_canQueueFollowUp) ||
                    (_pickingPhoto && !_scanningPreview),
                listening: _isListening,
                compact: true,
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      resizeToAvoidBottomInset: !widget.inPageView,
      backgroundColor: ChatPalette.of(context).canvas,
      body: ChatViewport(
        onReaderScroll: (atBottom) => _followTranscript = atBottom,
        header: widget.contextual || _session.messages.isNotEmpty
            ? _buildHeader()
            : const SizedBox.shrink(),
        controller: _scrollController,
        preview: _previewDraft != null || _scanningPreview
            ? _capturePreview()
            : null,
        messages: [
          if (_session.messages.isEmpty &&
              !(widget.contextual && keyboardVisible)) ...[
            _buildEmptyState(),
          ],
          for (final (i, message) in _session.messages.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _messageEntrance(
                message,
                message.role == 'user'
                    ? AskQuestionCard(
                        inbox: widget.inboxChat,
                        answered:
                            i + 1 < _session.messages.length &&
                            _session.messages[i + 1].role == 'assistant' &&
                            !_session.messages[i + 1].failed &&
                            _session.messages[i + 1].content.isNotEmpty,
                        question: message.content,
                        voiceDuration: message.voiceDuration,
                        photoBytes: message.photo?.bytes,
                        photoUrl: message.photoUrl,
                      )
                    : _buildAssistantMessage(
                        message,
                        message.isStreaming ||
                            _session.messages.indexOf(message) ==
                                _fakeTypingAssistantIndex,
                      ),
              ),
            ),
        ],
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_sending &&
                _progress != null &&
                !_session.messages.any((message) => message.isStreaming)) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: ChatProgress(message: _progress!),
              ),
              const SizedBox(height: 10),
            ],
            if (_photo != null) _photoPreview(),
            if (_voice.active || _voice.errorText != null)
              WorldComposer(
                conversation: true,
                hintOverride: widget.inboxChat
                    ? 'Talk to your inventory'
                    : _firstChatHint && widget.onFirstSpaceStart != null
                    ? 'I have 22 bearings in the pit cart, bin A1'
                    : null,
                controller: _controller,
                focusNode: _focusNode,
                onChanged: (_) => setState(() {}),
                onAttach: _attachPhoto,
                onVoice: _toggleListening,
                onVoiceCancel: _voice.cancel,
                voiceSession: _voice,
                onStop: _sending ? _stopResponse : null,
                onSend: canSend
                    ? () => unawaited(_submit(_controller.text))
                    : null,
                busy: _sending,
                listening: _voice.active,
                compact: true,
              )
            else
              Container(
                constraints: const BoxConstraints(
                  minHeight: 48,
                  maxHeight: 150,
                ),
                padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
                decoration: BoxDecoration(
                  color: AppTheme.adaptive(context, const Color(0xFF171719)),
                  borderRadius: BorderRadius.circular(
                    widget.worldHeading != null ? 28 : 18,
                  ),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .08),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: widget.worldHeading != null
                          ? 'Capture or attach'
                          : 'Attach photo',
                      onPressed: _sending || _pickingPhoto
                          ? null
                          : widget.worldHeading != null
                          ? _worldAttachmentMenu
                          : _attachPhoto,
                      icon: _pickingPhoto
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                              ),
                            )
                          : Icon(
                              Icons.add_rounded,
                              color: _sending
                                  ? AppTheme.textSecondary(context)
                                  : AppTheme.accentForeground(context),
                              size: 22,
                            ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        minLines:
                            widget.worldHeading != null &&
                                (_worldHome || _session.messages.isEmpty) &&
                                !keyboardVisible &&
                                !compactComposer
                            ? 3
                            : 1,
                        maxLines: compactComposer ? 1 : 4,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        onChanged: (_) => setState(() {}),
                        style: AppTypography.bodyStyleOf(
                          context,
                          TextStyle(
                            color: AppTheme.foreground(context, Colors.white),
                            fontSize: 16,
                          ),
                        ),
                        decoration: InputDecoration(
                          hintText: compactComposer
                              ? 'Ask...'
                              : widget.worldHeading != null
                              ? 'Describe your world...'
                              : 'Ask a question',
                          hintMaxLines: 1,
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          hintStyle: AppTypography.bodyStyleOf(
                            context,
                            TextStyle(
                              fontSize: 16,
                              color: AppTheme.foreground(
                                context,
                                Color(0xFF636366),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 38,
                      ),
                      icon: Icon(
                        _isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        color: _isListening
                            ? AppTheme.foreground(
                                context,
                                const Color(0xFFF2F2F7),
                              )
                            : AppTheme.foreground(context, Colors.white38),
                        size: 21,
                      ),
                      onPressed: _toggleListening,
                    ),
                    Semantics(
                      container: true,
                      button: true,
                      label: _sending ? 'Stop response' : 'Send message',
                      child: Tooltip(
                        message: _sending ? 'Stop response' : 'Send message',
                        child: GestureDetector(
                          onTap: _sending
                              ? _stopResponse
                              : canSend
                              ? () => unawaited(_submit(_controller.text))
                              : null,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _sending && !_canQueueFollowUp
                                  ? AppTheme.adaptive(
                                      context,
                                      const Color(0xFF2C2C2E),
                                    )
                                  : canSend
                                  ? AppTheme.action
                                  : AppTheme.adaptive(
                                      context,
                                      const Color(0xFF2C2C2E),
                                    ),
                            ),
                            child: _sending && !_canQueueFollowUp
                                ? Padding(
                                    padding: EdgeInsets.all(9),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.7,
                                      color: AppTheme.adaptive(
                                        context,
                                        Color(0xFF8E8E93),
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.arrow_upward_rounded,
                                    color: canSend
                                        ? AppTheme.onAction
                                        : AppTheme.foreground(
                                            context,
                                            const Color(0xFF636366),
                                          ),
                                    size: 20,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  _ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isStreaming = false,
    this.live = false,
    this.navHint,
    this.answerContext,
    this.photo,
    this.photoUrl,
    this.onRetry,
    this.messageId,
    this.failed = false,
    this.voiceDuration,
  });

  final Duration? voiceDuration;
  final String? messageId;
  final bool failed;
  final VoidCallback? onRetry;
  final String role;
  final String content;
  final int timestamp;
  final bool isStreaming;
  final bool live;
  final Map<String, dynamic>? navHint;
  final AskAnswerContext? answerContext;
  final AskPhoto? photo;
  final String? photoUrl;

  _ChatMessage copyWith({
    String? content,
    int? timestamp,
    bool? isStreaming,
    Map<String, dynamic>? navHint,
    AskAnswerContext? answerContext,
    String? photoUrl,
    bool clearRetry = false,
    String? messageId,
  }) {
    return _ChatMessage(
      role: role,
      onRetry: clearRetry ? null : onRetry,
      messageId: messageId ?? this.messageId,
      failed: failed,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isStreaming: isStreaming ?? this.isStreaming,
      live: live,
      navHint: navHint ?? this.navHint,
      answerContext: answerContext ?? this.answerContext,
      photo: photo,
      voiceDuration: voiceDuration,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
