import 'package:mobile/features/chat/voice_capture.dart';
import 'voice_capture_test.dart' show Recorder;
import 'package:mobile/features/world/world_composer.dart';
import 'package:mobile/features/chat/native_chat_menu_button.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/chat_source.dart';
import 'package:mobile/core/ask_answer.dart';
import 'package:mobile/features/chat/ask_answer_view.dart';
import 'package:mobile/features/chat/chat_page.dart';
import 'package:mobile/features/chat/chat_capture_card.dart';
import 'package:mobile/features/shell/home_navigation.dart';

Future<void> Function(String, List<int>)? previewAuditCapture;

final _context = AskAnswerContext.fromJson({
  'sources': [
    {
      'kind': 'project',
      'label': 'Loft shelving',
      'detail': 'Project requirements checked',
    },
    {
      'kind': 'inventory',
      'label': 'Garage',
      'detail': 'Current available stock checked',
    },
  ],
  'rows': [
    {
      'id': 'a',
      'name': '6 mm masonry bit',
      'available_quantity': 0,
      'required_quantity': 1,
    },
    {
      'id': 'b',
      'name': 'Shelf pin',
      'available_quantity': 0,
      'required_quantity': 24,
    },
    {
      'id': 'c',
      'name': 'Hex bolt, M4 x 20',
      'available_quantity': 14,
      'required_quantity': 40,
    },
    {
      'id': 'd',
      'name': 'Steel L bracket',
      'available_quantity': 8,
      'required_quantity': 8,
    },
  ],
});

class _AskApi extends ApiClient {
  _AskApi({
    this.fail = false,
    this.pending,
    this.pendingText,
    this.captureThenFail = false,
    this.previewRows = 1,
    bool world = false,
  }) : super(worldKey: world ? 'personal' : null, baseUrl: 'https://api.test');
  bool fail;
  final bool captureThenFail;
  final int previewRows;
  StreamController<AiStreamEvent>? pending;
  StreamController<AiStreamEvent>? pendingText;
  final List<String?> conversationIds = [];
  final List<String> commands = [];
  final List<String?> requestIds = [];
  final List<AskPhoto> photos = [];
  final List<String> photoQuestions = [];
  final List<String?> photoRequestIds = [];
  final List<String> retriedMessageIds = [];
  @override
  Stream<AiStreamEvent> retryChatResponse({
    required String message,
    required String conversationId,
    required String messageId,
  }) async* {
    retriedMessageIds.add(messageId);
    yield AiStreamEvent(
      type: 'done',
      conversationId: conversationId,
      messageId: 'retried-photo-answer',
      assistantMessage: 'Photo answer regenerated without saving items.',
    );
  }

  @override
  Stream<AiStreamEvent> aiPhotoQuestionStream({
    required String message,
    required AskPhoto photo,
    String? requestId,
    String? conversationId,
    List<ChatSource> sources = const [],
    bool previewOnly = false,
  }) async* {
    photos.add(photo);
    photoQuestions.add(message);
    photoRequestIds.add(requestId);
    if (fail) {
      throw const AskRequestException(
        'Your photo could not be analyzed. Please try again.',
      );
    }
    yield AiStreamEvent(type: 'status', message: 'Reading your photo...');
    if (captureThenFail) {
      yield AiStreamEvent(
        type: 'capture',
        conversationId: 'capture-chat',
        answerContext: AskAnswerContext.fromJson({
          'chat_capture': {
            'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
            'version': 1,
            'revision': 1,
            'status': 'draft',
            'items': [
              {
                'index': 0,
                'selected': true,
                'item': {'name': 'Drill', 'category': 'Tools', 'quantity': 1},
              },
            ],
          },
        }),
      );
      throw const AskRequestException('Reply interrupted');
    }

    if (pending != null) {
      yield* pending!.stream;
      return;
    }
    if (previewOnly) {
      yield AiStreamEvent(
        type: 'capture',
        conversationId: 'photo-conversation',
        answerContext: AskAnswerContext(
          chatCapture: {
            'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
            'version': 1,
            'revision': 1,
            'status': 'draft',
            'items': [
              for (var index = 0; index < previewRows; index++)
                {
                  'index': index,
                  'selected': true,
                  'item': {
                    'name': index == 0
                        ? 'Blue pen'
                        : 'Desktop computer and accessories $index',
                    'category': 'Stationery',
                    'quantity': 1,
                  },
                },
            ],
          },
        ),
      );
      yield AiStreamEvent(type: 'done', conversationId: 'photo-conversation');
      return;
    }
    yield AiStreamEvent(
      type: 'delta',
      delta: 'This appears to be a servo. No inventory item has been added.',
    );
    yield AiStreamEvent(
      type: 'done',
      conversationId: 'photo-conversation',
      messageId: 'photo-answer',
    );
  }

  @override
  Future<SearchItemsResult> searchItems({required String query}) async =>
      SearchItemsResult(items: const [], parsed: const {});
  @override
  Stream<AiStreamEvent> aiCommandStream({
    required String message,
    String? conversationId,
    String? requestId,
    List<ChatSource> sources = const [],
  }) async* {
    commands.add(message);
    conversationIds.add(conversationId);
    requestIds.add(requestId);
    if (pendingText != null || pending != null) {
      yield* (pendingText ?? pending)!.stream;
      return;
    }
    if (fail) throw StateError('SECRET internal failure');
    yield AiStreamEvent(
      type: 'delta',
      delta: 'You have enough stock for 1 of the 4 required parts.',
    );
    yield AiStreamEvent(
      type: 'done',
      answerContext: _context,
      conversationId: 'conversation-1',
    );
  }
}

class _CreateAndSaveApi extends _AskApi {
  _CreateAndSaveApi() : super(world: true);
  late Map<String, dynamic> draft;
  final itemsInSpace = <String>[];
  int spacesCreated = 0;
  int saveAttempts = 0;
  final inventory = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  final space = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';

  @override
  Future<Map<String, dynamic>> collaboration(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) async {
    if (path.endsWith('/directory')) return {'can_create_space': true};
    if (path.endsWith('/spaces')) {
      if (method == 'GET') return {'inventories': []};
      spacesCreated++;
      expect(data?['name'], 'Workbench');
      return {
        'space': {'id': space, 'inventory_id': inventory, 'name': 'Workbench'},
      };
    }
    if (method == 'PATCH') {
      expect(data?['changes'], {'space_id': space, 'inventory_id': inventory});
      draft = {
        ...draft,
        'revision': 2,
        'location': 'Workbench',
        'inventory_id': inventory,
        'space_id': space,
      };
      return {'capture': draft};
    }
    expect(
      path,
      '/worlds/personal/conversations/photo-conversation/captures/${draft['id']}/save',
    );
    expect(method, 'POST');
    expect(data?['revision'], 2);
    expect(data?['confirm_items'], true);
    saveAttempts++;
    if (saveAttempts == 1) {
      throw const AskRequestException('Check your connection and try again.');
    }
    for (final row in draft['items']) {
      if (row['selected'] == true) itemsInSpace.add(row['item']['name']);
    }
    return {
      'capture': {
        ...draft,
        'status': 'saved',
        'receipt': {
          'saved_count': itemsInSpace.length,
          'review_count': 0,
          'failures': [],
        },
      },
    };
  }
}

Widget _page(
  _AskApi api, {
  String? initialMessage,
  VoiceRecorder? voiceRecorder,
  bool inboxChat = false,
  TextScaler scaler = TextScaler.noScaling,
  Future<AskPhoto?> Function(bool camera)? photoPicker,
  Brightness brightness = Brightness.dark,
  ValueChanged<bool>? onChatStateChanged,
  void Function(VoidCallback)? onRegisterScan,
}) => MaterialApp(
  theme: AppTheme.create(brightness),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: scaler,
      // Synthetic device sizes must not inherit the simulator's physical-pixel
      // safe area after overriding its devicePixelRatio to one.
      padding: const EdgeInsets.only(top: 44),
      viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
    ),
    child: child!,
  ),
  home: Scaffold(
    body: ChatPage(
      api: api,
      inboxChat: inboxChat,
      inPageView: true,
      initialMessage: initialMessage,
      photoPicker: photoPicker,
      voiceRecorder: voiceRecorder,
      worldHeading: api.worldKey == null ? null : 'Find your things.',
      onChatStateChanged: onChatStateChanged,
      onRegisterScan: onRegisterScan,
    ),
    bottomNavigationBar: api.worldKey != null
        ? null
        : HomeNavigation(selectedIndex: 2, onSelected: (_) {}),
  ),
);

void main() {
  testWidgets(
    'bottom Scan opens camera directly and cancellation makes no AI request',
    (tester) async {
      final api = _AskApi(world: true);
      late VoidCallback scan;
      final sources = <bool>[];
      await tester.pumpWidget(
        _page(
          api,
          onRegisterScan: (callback) => scan = callback,
          photoPicker: (camera) async {
            sources.add(camera);
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();
      scan();
      await tester.pumpAndSettle();
      expect(sources, [true]);
      expect(find.text('Choose photo'), findsNothing);
      expect(find.text('Auto Extract'), findsNothing);
      expect(api.photos, isEmpty);
      expect(api.commands, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('inbox camera and hold-to-transcribe survive the composer swap', (
    tester,
  ) async {
    final api = _AskApi(world: true);
    final photos = <bool>[];
    await tester.pumpWidget(
      _page(
        api,
        inboxChat: true,
        voiceRecorder: Recorder(),
        photoPicker: (camera) async {
          photos.add(camera);
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attach camera photo'));
    await tester.pumpAndSettle();
    expect(photos, [true]);
    final hold = await tester.startGesture(
      tester.getCenter(find.byTooltip('Tap to speak')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Listening'), findsOneWidget);
    await hold.up();
    await tester.pump();
    expect(find.text('Sending · tap text to edit'), findsOneWidget);
    expect(api.commands, isEmpty);
    await tester.tap(find.byKey(const Key('voice-transcript')));
    await tester.pump(const Duration(seconds: 3));
    expect(api.commands, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('voice editing sends through chat and labels the message', (
    tester,
  ) async {
    final recorder = Recorder();
    final api = _AskApi(world: true);
    await tester.pumpWidget(_page(api, voiceRecorder: recorder));
    await tester.pumpAndSettle();
    final composer = tester.widget<WorldComposer>(find.byType(WorldComposer));
    composer.controller.text = 'Please help.';
    composer.onVoice!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('Listening'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-transcript')));
    await tester.pumpAndSettle();
    expect(find.text('Please help. Where are my screws?'), findsOneWidget);
    expect(api.commands, isEmpty);
    expect(find.text('Now recording'), findsNothing);
    await tester.tap(find.byKey(const Key('voice-send')));
    await tester.pumpAndSettle();
    expect(api.commands, ['Please help. Where are my screws?']);
    expect(find.text('Voice · 0:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('background cancels recording and preserves typed draft', (
    tester,
  ) async {
    final recorder = Recorder()..pendingStop = Completer<void>();
    final api = _AskApi(world: true);
    await tester.pumpWidget(_page(api, voiceRecorder: recorder));
    await tester.pumpAndSettle();
    final composer = tester.widget<WorldComposer>(find.byType(WorldComposer));
    composer.controller.text = 'Keep this';
    composer.onVoice!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tap(find.byKey(const Key('voice-send')));
    await tester.pump();
    expect(find.text('Transcribing...'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    recorder.pendingStop!.complete();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Supabase.instance.client.auth.stopAutoRefresh();
    await tester.pumpAndSettle();
    expect(composer.controller.text, 'Keep this');
    expect(api.commands, isEmpty);
    expect(find.text('Transcribing...'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final change in ['tab', 'account']) {
    testWidgets('voice countdown cancels on $change change', (tester) async {
      final recorder = Recorder();
      final api = _AskApi(world: true);
      await tester.pumpWidget(
        TickerMode(enabled: true, child: _page(api, voiceRecorder: recorder)),
      );
      await tester.pumpAndSettle();
      final composer = tester.widget<WorldComposer>(find.byType(WorldComposer));
      composer.onVoice!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await composer.voiceSession!.capture.release();
      await tester.pump();
      expect(composer.voiceSession!.status, 'Sending · tap text to edit');
      await tester.pumpWidget(
        TickerMode(
          enabled: change != 'tab',
          child: _page(
            change == 'account' ? _AskApi(world: true) : api,
            voiceRecorder: recorder,
          ),
        ),
      );
      await tester.pump();
      expect(composer.voiceSession!.active, false);
      await tester.pump(const Duration(seconds: 3));
      expect(api.commands, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final world in [true, false]) {
    for (final partial in [false, true]) {
      testWidgets(
        'stop response ${world ? 'world' : 'context'} ${partial ? 'streaming' : 'thinking'} preserves draft and accepts next message',
        (tester) async {
          var canceled = false;
          final pending = StreamController<AiStreamEvent>(
            onCancel: () {
              canceled = true;
            },
          );
          final api = _AskApi(world: world, pending: pending);
          await tester.pumpWidget(
            _page(api, initialMessage: 'Where is my lantern?'),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          if (partial) {
            pending.add(
              AiStreamEvent(
                type: 'delta',
                delta: 'The lantern is on the shelf.',
              ),
            );
            await tester.pump();
          }
          await tester.enterText(
            find.byType(TextField),
            'Keep my next question',
          );
          await tester.pump();
          expect(find.byTooltip('Stop response'), findsOneWidget);
          await tester.tap(find.byTooltip('Stop response'));
          await tester.pumpAndSettle();
          expect(canceled, true);
          expect(find.byTooltip('Stop response'), findsNothing);
          expect(find.textContaining('Response stopped.'), findsOneWidget);
          if (partial) {
            expect(
              find.textContaining('The lantern is on the shelf.'),
              findsOneWidget,
            );
          }
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Keep my next question',
          );
          pending.add(
            AiStreamEvent(
              type: 'done',
              assistantMessage: 'Late response must stay hidden',
              conversationId: 'stale',
            ),
          );
          await tester.runAsync(pending.close);
          api.pending = null;
          await tester.tap(find.byTooltip('Send message'));
          await tester.pumpAndSettle();
          expect(api.commands, [
            'Where is my lantern?',
            'Keep my next question',
          ]);
          expect(
            find.textContaining('Late response must stay hidden'),
            findsNothing,
          );
          expect(find.textContaining('response was interrupted'), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
  testWidgets('empty Ask has one prompt and no duplicated brand heading', (
    tester,
  ) async {
    await tester.pumpWidget(_page(_AskApi()));
    await tester.pumpAndSettle();
    expect(find.text('What would you like to know?'), findsOneWidget);
    expect(find.byKey(const Key('ask-heading')), findsNothing);
    expect(find.text('Ask FindEZ'), findsNothing);
    expect(
      find.text('Ask about your things, places, or projects.'),
      findsNothing,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration!.hintText,
      'Ask a question',
    );
  });
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.6]) {
      testWidgets('${brightness.name} Ask supports $scale text at 320pt', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          _page(
            _AskApi(),
            initialMessage: 'What do I need?',
            brightness: brightness,
            scaler: TextScaler.linear(scale),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('What do I need?'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('You have enough stock'),
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.textContaining('You have enough stock'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.byType(ColorFiltered), findsNothing);
      });
    }
  }
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGP4DwQACfsD/fteaysAAAAASUVORK5CYII=',
  );
  Future<void> attach(WidgetTester tester, {bool camera = false}) async {
    await tester.tap(find.byTooltip('Attach photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(camera ? 'Take photo' : 'Choose photo'));
    await tester.pumpAndSettle();
  }

  Future<void> attachWorld(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Capture or attach'));
    await tester.pumpAndSettle();
    if (find.byType(NativeChatMenuButton).evaluate().isNotEmpty) {
      tester
          .widget<NativeChatMenuButton>(find.byType(NativeChatMenuButton))
          .onSelected('library');
    } else {
      await tester.tap(find.text('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photo library'));
    }
    await tester.pumpAndSettle();
  }

  setUpAll(() async {
    for (final entry in {
      'PlusJakartaSans': 'assets/fonts/PlusJakartaSans.ttf',
      for (final weight in ['regular', 'medium', 'semiBold', 'bold'])
        'PlusJakartaSans_$weight': 'assets/fonts/PlusJakartaSans.ttf',
      'Ahem': 'assets/fonts/PlusJakartaSans.ttf',
      'Roboto': 'assets/fonts/PlusJakartaSans.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-anon-key',
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );
  });
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (_) async => false,
        );
  });

  test(
    'structured rows derive badges from counts and reject invalid input',
    () {
      final data = AskAnswerContext.fromJson({
        'sources': [
          {'kind': 'internal_tool', 'label': 'SECRET'},
          {'kind': 'inventory', 'label': 'Inventory'},
        ],
        'rows': [
          {
            'name': 'Bolt',
            'available_quantity': 2,
            'required_quantity': 10,
            'status': 'have',
          },
          {'name': 'Invalid', 'available_quantity': -1},
          {'name': 'Fractional', 'available_quantity': 0.5},
          {'name': 'Broken', 'available_quantity': '1'},
        ],
      });
      expect(data.sources.single.kind, 'inventory');
      expect(data.rows.single.status, 'low');
    },
  );

  test('unknown quantity retains location and allowlisted match evidence', () {
    final context = AskAnswerContext.fromJson({
      'rows': [
        {
          'name': 'Drill',
          'available_quantity': null,
          'location': 'Garage',
          'match_basis': 'possible name match',
        },
        {
          'name': 'Bolt',
          'available_quantity': 0,
          'match_basis': 'invented visual match',
        },
        {'name': 'Invalid'},
      ],
    });
    expect(context.rows, hasLength(2));
    expect(context.rows.first.availableQuantity, isNull);
    expect(context.rows.first.location, 'Garage');
    expect(context.rows.first.matchBasis, 'possible name match');
    expect(context.rows.last.matchBasis, isNull);
  });

  testWidgets(
    'Retry response reuses request ID without sending a new user command',
    (tester) async {
      final api = _AskApi(fail: true, world: true);
      await tester.pumpWidget(_page(api, initialMessage: 'I used 3 batteries'));
      await tester.pumpAndSettle();
      expect(api.requestIds, hasLength(1));
      expect(api.requestIds.single, isNotNull);
      await tester.ensureVisible(find.text('Retry response'));
      await tester.tap(find.text('Retry response'));
      await tester.pumpAndSettle();
      expect(api.requestIds, hasLength(2));
      expect(api.requestIds.first, api.requestIds.last);
      expect(find.text('I used 3 batteries'), findsOneWidget);
      expect(
        find.text('This response was interrupted. Please retry.'),
        findsOneWidget,
      );
      expect(find.text('Retry response'), findsOneWidget);
      api.fail = false;
      await tester.ensureVisible(find.text('Retry response'));
      await tester.tap(find.text('Retry response'));
      await tester.pumpAndSettle();
      expect(api.requestIds, hasLength(3));
      expect(api.requestIds.toSet(), hasLength(1));
      expect(find.text('I used 3 batteries'), findsOneWidget);
      expect(
        find.text('This response was interrupted. Please retry.'),
        findsNothing,
      );
      expect(find.text('Retry response'), findsNothing);
    },
  );

  test(
    'world response failure is recoverable without claiming a service outage',
    () async {
      final events = decodeAiCommandEvents(
        Stream.value(
          utf8.encode(
            'data: {"type":"error","code":"world_chat_failed","message":"SECRET"}\n\n',
          ),
        ),
      );
      await expectLater(
        events.toList(),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('Retry') &&
                !e.toString().contains('unavailable') &&
                !e.toString().contains('SECRET'),
          ),
        ),
      );
    },
  );
  test('SSE decoder preserves fragmented UTF-8 and additive context', () async {
    final text =
        'data: {"content":"Drill - café"}\n\n'
        'data: ${jsonEncode({
          'type': 'done',
          'conversation_id': 'conversation-1',
          'answer_context': {'sources': [], 'rows': []},
        })}\n\n'
        'data: [DONE]\n\n';
    final bytes = utf8.encode(text);
    final events = await decodeAiCommandEvents(
      Stream.fromIterable(bytes.map((b) => [b])),
    ).toList();
    expect(events.first.delta, 'Drill - café');
    expect(events[1].conversationId, 'conversation-1');
    expect(events[1].answerContext, isNotNull);
  });

  test('SSE error never exposes internal server exception', () async {
    final events = decodeAiCommandEvents(
      Stream.value(utf8.encode('data: {"error":"SECRET provider stack"}\n\n')),
    );
    await expectLater(
      events.toList(),
      throwsA(predicate((e) => !e.toString().contains('SECRET'))),
    );
  });

  test('saved conversation restores its original source snapshot', () {
    final message = ConversationMessage.fromJson({
      'id': 'message-1',
      'role': 'assistant',
      'content': 'Answer',
      'created_at': '2026-09-30T12:00:00Z',
      'answer_context': {
        'sources': [
          {'kind': 'inventory', 'label': 'Garage'},
        ],
        'rows': [
          {'name': 'Bolt', 'available_quantity': 14, 'required_quantity': 40},
        ],
      },
    });
    expect(message.answerContext?.sources.single.label, 'Garage');
    expect(message.answerContext?.rows.single.status, 'low');
  });

  test('local conversation scope resets on account switch and sign-out', () {
    final scope = AskSessionScope();
    expect(scope.selectAccount('account-a'), isTrue);
    expect(scope.selectAccount('account-a'), isFalse);
    expect(scope.selectAccount('account-b'), isTrue);
    expect(scope.selectAccount(null), isTrue);
    expect(scope.selectAccount(null), isTrue);
    expect(scope.selectAccount('account-a'), isTrue);
  });

  testWidgets(
    'reference has question card, collapsed sources and grounded readiness rows',
    (tester) async {
      await tester.pumpWidget(
        _page(
          _AskApi(),
          initialMessage: 'What do I still need to finish the loft shelving?',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ask-heading')), findsOneWidget);
      expect(find.byType(AskQuestionCard), findsOneWidget);
      expect(find.text('What it read'), findsOneWidget);
      expect(find.byKey(const Key('ask-sources')), findsNothing);
      expect(find.text('14 of 40'), findsOneWidget);
      expect(find.text('missing'), findsNWidgets(2));
      expect(find.text('low'), findsOneWidget);
      expect(find.text('have'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
      await tester.ensureVisible(find.text('What it read'));
      await tester.tap(find.text('What it read'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ask-sources')), findsOneWidget);
      expect(find.text('Loft shelving'), findsOneWidget);
      await tester.tap(find.text('What it read'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ask-sources')), findsNothing);
    },
  );

  testWidgets(
    'missing context stays a plain answer without invented evidence or rows',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AskAnswerView(answer: 'Tell me which project you mean.'),
          ),
        ),
      );
      expect(find.text('What it read'), findsNothing);
      expect(find.text('missing'), findsNothing);
    },
  );

  testWidgets('stream failure is visible and never produces a success table', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(_AskApi(fail: true), initialMessage: 'Where is my drill?'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('This response was interrupted. Please retry.'),
      findsOneWidget,
    );
    expect(find.textContaining('SECRET'), findsNothing);
    expect(find.text('What it read'), findsNothing);
  });

  testWidgets('conversation ID survives follow-ups and new chat clears it', (
    tester,
  ) async {
    // This fixture injects editing state, so use one input owner. A live IME
    // can send its older value back over the injected value after reset.
    if (!tester.testTextInput.isRegistered) {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
    }
    final api = _AskApi();
    await tester.pumpWidget(
      _page(api, initialMessage: 'What do I need for loft shelving?'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'And the bolts?');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(api.conversationIds, [null, 'conversation-1']);
    await tester.scrollUntilVisible(
      find.text('New chat'),
      -250,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('New chat'));
    await tester.pumpAndSettle();
    expect(find.byType(AskQuestionCard), findsNothing);
    await tester.enterText(find.byType(TextField), 'A fresh question');
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'A fresh question',
    );
    await tester.ensureVisible(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
      reason: 'Send must consume the fresh draft',
    );
    expect(api.commands.last, 'A fresh question');
    expect(api.conversationIds, [null, 'conversation-1', null]);
  });

  testWidgets('new chat ignores late events from a reset request', (
    tester,
  ) async {
    final pending = StreamController<AiStreamEvent>();
    await tester.pumpWidget(
      _page(_AskApi(pending: pending), initialMessage: 'Question'),
    );
    await tester.pump();
    await tester.tap(find.text('New chat'));
    pending.add(AiStreamEvent(type: 'delta', delta: 'Stale answer'));
    await tester.runAsync(pending.close);
    await tester.pumpAndSettle();
    expect(find.textContaining('Stale answer'), findsNothing);
    expect(find.byType(AskQuestionCard), findsNothing);
  });

  testWidgets('narrow large-text result stays scrollable above pill', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _page(
        _AskApi(),
        initialMessage: 'What do I still need to finish the loft shelving?',
        scaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Steel L bracket'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('generated answer images cannot load third-party content', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AskAnswerView(
            answer: '![tracker](https://untrusted.test/track.png)',
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
  });

  test(
    'photo sources restore and previews reject arbitrary origins and owners',
    () {
      final path =
          '/storage/v1/object/public/item-images/account-a/ask-${'a' * 32}.jpg';
      final url = 'https://api.test$path';
      String? safe(String? value, {String? owner = 'account-a'}) =>
          trustedAskPhotoUrl(
            value,
            owner: owner,
            origins: ['https://api.test', ''],
          );
      expect(safe(url), url);
      expect(
        safe('${url.replaceFirst('/public/', '/sign/')}?token=valid'),
        isNotNull,
      );
      for (final value in [
        url.replaceFirst('api.test', 'evil.test'),
        url.replaceFirst('https:', 'http:'),
        url.replaceFirst('account-a', 'account-b'),
        url.replaceFirst('ask-', '../ask-'),
        url.replaceFirst('ask-', 'item-'),
        'https://api.test@evil.test$path',
        '$url#fragment',
      ]) {
        expect(safe(value), isNull);
      }
      expect(safe(url, owner: null), isNull);
      final context = AskAnswerContext.fromJson({
        'photo_url': url,
        'sources': [
          {'kind': 'photo', 'label': 'Attached photo'},
        ],
      });
      expect(context.photoUrl, url);
      expect(context.sources.single.kind, 'photo');
    },
  );

  test(
    'photo stream errors are safe, specific, and never expose raw details',
    () async {
      await expectLater(
        decodeAiCommandEvents(
          Stream.value(
            utf8.encode(
              'data: {"type":"error","code":"photo_timeout","message":"SECRET"}\n\n',
            ),
          ),
        ).toList(),
        throwsA(
          predicate(
            (e) =>
                e is AskRequestException &&
                e.message.contains('too long') &&
                !e.message.contains('SECRET'),
          ),
        ),
      );
      await expectLater(
        ApiClient(baseUrl: 'https://api.test')
            .aiPhotoQuestionStream(
              message: 'What is this?',
              photo: AskPhoto(bytes: Uint8List(AskPhoto.maxBytes + 1)),
            )
            .toList(),
        throwsA(isA<AskRequestException>()),
      );
    },
  );

  testWidgets(
    'stop response cancels photo thinking without discarding the sent photo',
    (tester) async {
      final pending = StreamController<AiStreamEvent>();
      final api = _AskApi(world: true, pending: pending);
      await tester.pumpWidget(
        _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
      );
      await tester.pumpAndSettle();
      await attachWorld(tester);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byTooltip('Stop response'));
      await tester.pumpAndSettle();
      expect(api.photos, hasLength(1));
      expect(find.textContaining('Response stopped.'), findsOneWidget);
      expect(
        tester.widget<AskQuestionCard>(find.byType(AskQuestionCard)).photoBytes,
        isNotNull,
      );
      await tester.runAsync(pending.close);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('photo preview can be removed, replaced, and sent without text', (
    tester,
  ) async {
    final api = _AskApi();
    var picks = 0;
    await tester.pumpWidget(
      _page(
        api,
        photoPicker: (_) async {
          picks++;
          return AskPhoto(bytes: png);
        },
      ),
    );
    await attach(tester);
    expect(find.byKey(const Key('ask-photo-preview')), findsOneWidget);
    await tester.tap(find.byTooltip('Remove photo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
    await attach(tester);
    await tester.tap(find.bySemanticsLabel('Attached photo. Tap to replace.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    expect(picks, 3);
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(api.photos, hasLength(1));
    expect(api.photoQuestions.single, isEmpty);
    expect(api.conversationIds, isEmpty);
    expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
    expect(find.byType(AskQuestionCard), findsOneWidget);
    expect(
      tester.widget<AskQuestionCard>(find.byType(AskQuestionCard)).photoBytes,
      png,
    );
    expect(
      find.textContaining('No inventory item has been added'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera choice and typed question use the photo endpoint', (
    tester,
  ) async {
    final api = _AskApi();
    bool? camera;
    await tester.pumpWidget(
      _page(
        api,
        photoPicker: (value) async {
          camera = value;
          return AskPhoto(bytes: png);
        },
      ),
    );
    await attach(tester, camera: true);
    await tester.enterText(find.byType(TextField), 'What is this used for?');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(camera, isTrue);
    expect(api.photoQuestions.single, 'What is this used for?');
    expect(api.conversationIds, isEmpty);
  });

  testWidgets('picker cancellation leaves composer unchanged', (tester) async {
    await tester.pumpWidget(_page(_AskApi(), photoPicker: (_) async => null));
    await tester.enterText(find.byType(TextField), 'Keep this question');
    await attach(tester);
    expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
    expect(find.text('Keep this question'), findsOneWidget);
  });

  testWidgets('photo permission errors are visible without internal details', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        _AskApi(),
        photoPicker: (_) async => throw StateError('SECRET permission stack'),
      ),
    );
    await attach(tester);
    expect(find.textContaining('Check camera or photo access'), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);
    expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
  });

  testWidgets('photo analysis failure is visible and keeps the sent photo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        _AskApi(fail: true),
        photoPicker: (_) async => AskPhoto(bytes: png),
      ),
    );
    await attach(tester);
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be analyzed'), findsOneWidget);
    expect(
      tester.widget<AskQuestionCard>(find.byType(AskQuestionCard)).photoBytes,
      png,
    );
  });

  testWidgets(
    'failed photo-only retry reuses photo and request without duplicates',
    (tester) async {
      final api = _AskApi(fail: true, world: true);
      await tester.pumpWidget(
        _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
      );
      await attachWorld(tester);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.text('Retry response'), findsOneWidget);
      api.fail = false;
      await tester.tap(find.text('Retry response'));
      await tester.pumpAndSettle();
      expect(api.photos, hasLength(2));
      expect(api.photos.last.bytes, png);
      expect(api.photoQuestions, ['', '']);
      expect(api.photoRequestIds.first, isNotNull);
      expect(api.photoRequestIds.last, api.photoRequestIds.first);
      expect(api.commands, isEmpty);
      expect(find.byType(AskQuestionCard), findsOneWidget);
      expect(find.textContaining('could not be analyzed'), findsNothing);
      expect(
        find.textContaining('No inventory item has been added'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('completed photo-only response retries through saved message', (
    tester,
  ) async {
    final api = _AskApi(world: true);
    await tester.pumpWidget(
      _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
    );
    await attachWorld(tester);
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retry response'));
    await tester.pumpAndSettle();
    expect(api.retriedMessageIds, ['photo-answer']);
    expect(api.photos, hasLength(1));
    expect(api.commands, isEmpty);
    expect(find.byType(AskQuestionCard), findsOneWidget);
    expect(
      find.text('Photo answer regenerated without saving items.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 390.0]) {
      for (final scale in [1.0, 2.6]) {
        testWidgets(
          'extraction keeps composer visible with keyboard ${brightness.name} $width scale$scale',
          (tester) async {
            final height = width == 320 ? 568.0 : 844.0;
            final keyboard = width == 320 ? 216.0 : 336.0;
            tester.view.physicalSize = Size(width, height);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetViewInsets);
            final focused = <bool>[];
            await tester.pumpWidget(
              RepaintBoundary(
                key: const Key('preview-audit-frame'),
                child: _page(
                  _AskApi(world: true, previewRows: 8),
                  brightness: brightness,
                  scaler: TextScaler.linear(scale),
                  photoPicker: (_) async => AskPhoto(bytes: png),
                  onChatStateChanged: focused.add,
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('Capture or attach'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Auto Extract'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Choose photo'));
            await tester.pumpAndSettle();
            expect(focused.last, isTrue);
            expect(find.byTooltip('Keep draft in chat'), findsOneWidget);
            expect(find.text('Auto Extract'), findsNothing);
            expect(find.byType(LinearProgressIndicator), findsNothing);
            if (width == 390 && scale == 1) {
              expect(
                find
                    .widgetWithText(FilledButton, 'Choose a Space')
                    .hitTestable(),
                findsOneWidget,
              );
              final actionRect = tester.getRect(
                find.widgetWithText(FilledButton, 'Choose a Space'),
              );
              await tester.drag(
                find.byKey(const Key('extraction-preview-scroll')),
                const Offset(0, -160),
              );
              await tester.pumpAndSettle();
              expect(
                tester.getRect(
                  find.widgetWithText(FilledButton, 'Choose a Space'),
                ),
                actionRect,
              );
              if (previewAuditCapture != null) {
                final boundary = tester.renderObject<RenderRepaintBoundary>(
                  find.byKey(const Key('preview-audit-frame')),
                );
                final image = await boundary.toImage(pixelRatio: 1);
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await previewAuditCapture!(
                  'extraction-review-${brightness.name}',
                  data!.buffer.asUint8List(),
                );
                image.dispose();
              }
            }
            tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
            await tester.enterText(
              find.byType(TextField).first,
              'Make the blue pen quantity 2',
            );
            await tester.pumpAndSettle();
            final input = tester.getRect(find.byType(TextField).first);
            final send = tester.getRect(find.byTooltip('Send message'));
            expect(input.bottom, lessThanOrEqualTo(height - keyboard));
            expect(send.bottom, lessThanOrEqualTo(height - keyboard));
            expect(
              find.byTooltip('Send message').hitTestable(),
              findsOneWidget,
            );
            expect(
              find.byTooltip('Hide keyboard').hitTestable(),
              findsOneWidget,
            );
            expect(
              find.byTooltip('Keep draft in chat').hitTestable(),
              findsOneWidget,
            );
            expect(
              tester
                  .getRect(find.byKey(const Key('extraction-preview-scroll')))
                  .bottom,
              lessThan(input.top),
            );
            expect(tester.takeException(), isNull);
            if (previewAuditCapture != null) {
              final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(const Key('preview-audit-frame')),
              );
              final image = await boundary.toImage(pixelRatio: 1);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await previewAuditCapture!(
                'extraction-keyboard-${brightness.name}-${width.toInt()}-$scale',
                data!.buffer.asUint8List(),
              );
              image.dispose();
            }
            await tester.tap(find.byTooltip('Hide keyboard'));
            await tester.pump();
            expect(
              tester
                  .widget<TextField>(find.byType(TextField).first)
                  .focusNode!
                  .hasFocus,
              isFalse,
            );
            expect(find.text('Make the blue pen quantity 2'), findsOneWidget);
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }

  testWidgets('chat and scanning have independent progress and cancellation', (
    tester,
  ) async {
    final scan = StreamController<AiStreamEvent>();
    final chat = StreamController<AiStreamEvent>();
    addTearDown(scan.close);
    addTearDown(chat.close);
    final api = _AskApi(world: true, pending: scan, pendingText: chat);
    await tester.pumpWidget(
      _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Capture or attach'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto Extract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));
    await tester.pump(const Duration(milliseconds: 300));
    scan.add(
      AiStreamEvent(
        type: 'status',
        conversationId: 'same-chat',
        message: 'Checking photo sections',
      ),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'Where is my drill?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    expect(api.commands, ['Where is my drill?']);
    expect(api.conversationIds, ['same-chat']);
    chat.add(
      AiStreamEvent(type: 'delta', delta: 'Your drill is in the garage.'),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Checking photo sections'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop response'));
    await tester.pump();
    scan.add(AiStreamEvent(type: 'status', message: 'Checked 2 objects'));
    await tester.pump();
    expect(find.text('Checked 2 objects'), findsOneWidget);
    expect(scan.hasListener, true);
    expect(find.byTooltip('Stop scanning'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop scanning'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Stop scanning'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'scanning preview has one status and stops without losing typed text',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pending = StreamController<AiStreamEvent>();
      addTearDown(pending.close);
      final focused = <bool>[];
      final api = _AskApi(world: true, pending: pending);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('preview-audit-frame'),
          child: _page(
            api,
            photoPicker: (_) async => AskPhoto(bytes: png),
            onChatStateChanged: focused.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Capture or attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auto Extract'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose photo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(focused.last, isTrue);
      expect(find.text('Reading your photo...'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('scan-photo-frame')), findsOneWidget);
      expect(find.byTooltip('Stop scanning').hitTestable(), findsOneWidget);
      if (previewAuditCapture != null) {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('preview-audit-frame')),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await previewAuditCapture!(
          'extraction-loading-dark',
          data!.buffer.asUint8List(),
        );
        image.dispose();
      }

      expect(find.byKey(const ValueKey('scan-region-0')), findsNothing);
      pending.add(
        AiStreamEvent(
          type: 'scan_regions',
          result: {
            'regions': [
              {
                'id': 0,
                'box': [100, 100, 900, 900],
                'state': 'pending',
              },
            ],
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.byKey(const ValueKey('scan-region-0')), findsOneWidget);
      pending.add(
        AiStreamEvent(
          type: 'scan_regions',
          result: {
            'states': [
              {'id': 0, 'state': 'checking'},
            ],
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.bySemanticsLabel('Object 1, Reading details'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'Keep this draft');
      await tester.pump();
      await tester.tap(find.byTooltip('Stop scanning'));
      await tester.pumpAndSettle();
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(find.text('Review extraction'), findsNothing);
      expect(focused.last, isFalse);
      expect(find.text('Find your things.'), findsOneWidget);
      pending.add(
        AiStreamEvent(
          type: 'scan_regions',
          result: {
            'states': [
              {'id': 0, 'state': 'checked'},
            ],
          },
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('scan-region-0')), findsNothing);
      api.pending = null;
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(api.commands, ['Keep this draft']);
      expect(api.conversationIds, [null]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('closing extraction preserves an existing conversation', (
    tester,
  ) async {
    final api = _AskApi(world: true);
    final focused = <bool>[];
    late VoidCallback scan;
    await tester.pumpWidget(
      _page(
        api,
        initialMessage: 'Where are my tools?',
        photoPicker: (_) async => AskPhoto(bytes: png),
        onRegisterScan: (callback) => scan = callback,
        onChatStateChanged: focused.add,
      ),
    );
    await tester.pumpAndSettle();
    final pending = StreamController<AiStreamEvent>();
    addTearDown(pending.close);
    api.pending = pending;
    scan();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Stop scanning'));
    await tester.pumpAndSettle();
    expect(find.text('Review extraction'), findsNothing);
    expect(find.text('Where are my tools?'), findsOneWidget);
    expect(focused.last, isTrue);
    api.pending = null;
    await tester.enterText(find.byType(TextField).first, 'And the drill?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(api.conversationIds, [null, 'conversation-1']);
    expect(api.commands.last, 'And the drill?');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reset ignores late photo picker completion', (tester) async {
    final picker = Completer<AskPhoto?>();
    await tester.pumpWidget(
      _page(
        _AskApi(),
        initialMessage: 'Question',
        photoPicker: (_) => picker.future,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attach photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('New chat'));
    picker.complete(AskPhoto(bytes: png));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
  });

  testWidgets('narrow large-text photo composer stays above the pill', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _page(
        _AskApi(),
        scaler: const TextScaler.linear(2),
        photoPicker: (_) async => AskPhoto(bytes: png),
      ),
    );
    await attach(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('ask-photo-preview')), findsOneWidget);
  });
  testWidgets(
    'Auto Extract is first in plus and starts after choosing a photo',
    (tester) async {
      final api = _AskApi(world: true);
      await tester.pumpWidget(
        _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Capture or attach'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Auto Extract')).dy,
        lessThan(tester.getTopLeft(find.text('Attach')).dy),
      );
      await tester.tap(find.text('Auto Extract'));
      await tester.pumpAndSettle();
      expect(api.photos, isEmpty);
      await tester.tap(find.text('Choose photo'));
      await tester.pumpAndSettle();
      expect(api.photos, hasLength(1));
      expect(api.photos.single.autoExtract, isTrue);
      expect(api.photoQuestions.single, isEmpty);
      expect(find.byTooltip('Keep draft in chat'), findsOneWidget);
      expect(find.byType(AskQuestionCard), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.enterText(
        find.byType(TextField).first,
        'Increase the blue pen quantity to 2',
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.text('Review extraction'), findsNothing);
      expect(api.conversationIds.single, 'photo-conversation');
      expect(api.commands.single, 'Increase the blue pen quantity to 2');
      expect(find.byKey(const Key('ask-photo-preview')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Ask keeps the first Space and draft on failure, then shows the item receipt',
    (tester) async {
      final api = _CreateAndSaveApi();
      await tester.pumpWidget(
        _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Capture or attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auto Extract'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose photo'));
      await tester.pumpAndSettle();
      api.draft = tester
          .widget<ChatCaptureCard>(find.byType(ChatCaptureCard))
          .draft;
      final choose = find.widgetWithText(FilledButton, 'Choose a Space');
      await tester.ensureVisible(choose);
      await tester.tap(choose);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create new Space'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Workbench');
      await tester.pump();
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      expect(api.spacesCreated, 1);
      expect(api.saveAttempts, 1);
      expect(api.itemsInSpace, isEmpty);
      expect(find.text('Saved to Workbench'), findsNothing);
      expect(find.textContaining('Save unconfirmed'), findsOneWidget);
      expect(find.byTooltip('Keep draft in chat'), findsOneWidget);
      final retry = find.text('Retry save safely');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(api.itemsInSpace, ['Blue pen']);
      expect(api.saveAttempts, 2);
      expect(api.spacesCreated, 1);
      expect(find.byTooltip('Keep draft in chat'), findsNothing);
      expect(find.text('Saved to Workbench').hitTestable(), findsOneWidget);
      expect(find.text('Blue pen · Qty 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final saved in [false, true]) {
    testWidgets(
      'later replies keep the original capture in place (saved=$saved)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(520, 1800);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
        final draft = {
          'id': id,
          'version': 1,
          'revision': 1,
          'status': 'draft',
          'items': [
            {
              'index': 0,
              'selected': true,
              'item': {'name': 'Wipes', 'quantity': 1},
            },
          ],
        };
        final incoming = StreamController<AiStreamEvent>();
        final api = _AskApi(world: true, pendingText: incoming);
        await tester.pumpWidget(_page(api, initialMessage: 'Scan the wipes'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        incoming.add(
          AiStreamEvent(
            type: 'done',
            messageId: id,
            assistantMessage: 'Wipes scanned.',
            conversationId: 'photo-conversation',
            answerContext: AskAnswerContext(
              chatCapture: {
                ...draft,
                if (saved) ...{
                  'status': 'saved',
                  'receipt': {
                    'saved_count': 1,
                    'review_count': 0,
                    'failures': [],
                  },
                },
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final next = StreamController<AiStreamEvent>();
        api.pendingText = next;
        const screws = 'I have three screws';
        await tester.enterText(find.byType(TextField).first, screws);
        await tester.pump();
        await tester.tap(find.byTooltip('Send message'));
        await tester.pump();
        next.add(
          AiStreamEvent(
            type: 'done',
            messageId: 'screws-reply',
            assistantMessage: 'Three screws.',
            conversationId: 'photo-conversation',
            answerContext: AskAnswerContext(chatCapture: draft),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.byType(ChatCaptureCard);
        expect(card, findsOneWidget);
        expect(
          tester.widget<ChatCaptureCard>(card).draft['status'],
          saved ? 'saved' : 'draft',
        );
        expect(
          tester.getBottomLeft(card).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.text(screws)).dy),
        );
        api.pendingText = null;
        await tester.enterText(find.byType(TextField).first, 'save it');
        await tester.pump();
        await tester.tap(find.byTooltip('Send message'));
        await tester.pumpAndSettle();
        expect(api.commands.last, 'save it');
        await tester.runAsync(incoming.close);
        await tester.runAsync(next.close);
      },
    );
  }
  testWidgets('typed photo question waits for Send', (tester) async {
    final api = _AskApi(world: true);
    await tester.pumpWidget(
      _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Do I have this?');
    await tester.tap(find.byTooltip('Capture or attach'));
    await tester.pumpAndSettle();
    if (find.byType(NativeChatMenuButton).evaluate().isNotEmpty) {
      tester
          .widget<NativeChatMenuButton>(find.byType(NativeChatMenuButton))
          .onSelected('library');
    } else {
      if (find.byType(NativeChatMenuButton).evaluate().isNotEmpty) {
        tester
            .widget<NativeChatMenuButton>(find.byType(NativeChatMenuButton))
            .onSelected('library');
      } else {
        await tester.tap(find.text('Attach'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Photo library'));
      }
    }
    await tester.pumpAndSettle();
    expect(api.photos, isEmpty);
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(api.photos.single.autoExtract, isFalse);
    expect(api.photoQuestions.single, 'Do I have this?');
  });
  testWidgets(
    'ordinary image-only attachment waits for Send and never auto-extracts',
    (tester) async {
      final api = _AskApi(world: true);
      await tester.pumpWidget(
        _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Capture or attach'));
      await tester.pumpAndSettle();
      if (find.byType(NativeChatMenuButton).evaluate().isNotEmpty) {
        tester
            .widget<NativeChatMenuButton>(find.byType(NativeChatMenuButton))
            .onSelected('library');
      } else {
        await tester.tap(find.text('Attach'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Photo library'));
      }
      await tester.pumpAndSettle();
      expect(api.photos, isEmpty);
      expect(find.text('Photo attached'), findsOneWidget);
      final preview = find.byKey(const Key('ask-photo-preview'));
      expect(preview, findsOneWidget);
      final thumbnail = tester.widget<Image>(
        find.descendant(of: preview, matching: find.byType(Image)),
      );
      expect(thumbnail.image, isA<MemoryImage>());
      expect((thumbnail.image as MemoryImage).bytes, png);
      // Keep the image visible after typing the accompanying question.
      await tester.enterText(
        find.byType(TextField).first,
        'Describe this photo',
      );
      await tester.pump();
      expect(preview, findsOneWidget);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(api.photos, hasLength(1));
      expect(api.photos.single.autoExtract, isFalse);
      expect(api.photoQuestions.single, contains('Describe this photo'));
    },
  );
  testWidgets('completed extraction stays visible if the model reply fails', (
    tester,
  ) async {
    final api = _AskApi(world: true, captureThenFail: true);
    await tester.pumpWidget(
      _page(api, photoPicker: (_) async => AskPhoto(bytes: png)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Capture or attach'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto Extract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byTooltip('Stop scanning'), findsNothing);
    expect(find.byTooltip('Keep draft in chat'), findsOneWidget);
    expect(find.byType(AskQuestionCard), findsNothing);
    expect(find.byTooltip('Keep draft in chat'), findsOneWidget);
    expect(find.text('1 of 1 selected · Not saved yet'), findsOneWidget);
  });
}
