import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:mobile/core/ui/native_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/ask_answer.dart';
import 'package:mobile/features/chat/chat_capture_card.dart';
import 'support/hierarchy_fixture.dart';

Future<void> Function(String)? captureAuditCapture;

const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    inv = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    space = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
Map<String, dynamic> draft() => {
  'id': id,
  'version': 1,
  'revision': 1,
  'status': 'draft',
  'items': [
    {
      'index': 0,
      'selected': true,
      'item': {'name': 'Drill', 'category': 'Tools', 'quantity': 1},
    },
    {
      'index': 1,
      'selected': true,
      'item': {
        'name': 'Unknown fastener',
        'category': 'Hardware',
        'quantity': 0,
        'scan_evidence': {'needs_review': true},
      },
    },
  ],
};
void main() {
  final f = HierarchyFixture();
  late Map<String, dynamic> value;
  late ApiClient api;
  setUpAll(f.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() {
    value = draft();
    f.status = 200;
    f.requests.clear();
    api = ApiClient.forWorld(f.api, 'personal', isCurrent: () => true);
    f.respond = (r) {
      if (r.path.endsWith('/spaces')) {
        return {
          'inventories': [
            {
              'inventory_id': inv,
              'name': 'Tools',
              'workspace_name': 'Home',
              'can_edit': true,
              'spaces': [
                {'id': space, 'name': 'Garage'},
              ],
            },
          ],
        };
      }
      if (r.method == 'PATCH') {
        value = jsonDecode(jsonEncode(value));
        final changes = r.data['changes'] as Map;
        if (changes['inventory_id'] != null) {
          value.addAll({
            'inventory_id': inv,
            'space_id': space,
            'location': 'Garage',
            'destination_label': 'Home / Tools',
          });
        }
        for (final item in changes['items'] as List? ?? []) {
          final row = value['items'][item['index']];
          if (item.containsKey('selected')) row['selected'] = item['selected'];
          for (final key in ['quantity', 'name', 'category']) {
            if (item.containsKey(key)) row['item'][key] = item[key];
            if (key == 'quantity' && item.containsKey(key)) {
              (value['summary']?['unknown_quantity_indices'] as List?)?.remove(
                item['index'],
              );
            }
          }
        }
        value['revision']++;
      }
      if (r.path.endsWith('/save')) {
        value = {
          ...value,
          'status': 'saved',
          'receipt': {
            'saved_count': 1,
            'review_count': 1,
            'resource_links': [],
            'failures': [],
          },
        };
      }
      return {'capture': value};
    };
  });
  Future<void> mount(
    WidgetTester t, {
    Brightness brightness = Brightness.light,
    double scale = 1,
    ValueChanged<AskResourceLink>? onOpen,
    Map<String, dynamic>? creation,
  }) async {
    final nativePixelRatio = t.view.devicePixelRatio;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            // The fixture uses logical pixels while native keyboard metrics
            // still arrive in the simulator display's physical pixels.
            padding: MediaQuery.of(context).padding / nativePixelRatio,
            viewPadding: MediaQuery.of(context).viewPadding / nativePixelRatio,
            viewInsets: MediaQuery.of(context).viewInsets / nativePixelRatio,
          ),
          child: RepaintBoundary(
            key: const ValueKey('capture-audit-frame'),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatCaptureCard(
              api: api,
              conversationId: 'conversation',
              draft: value,
              creationAction: creation,
              onChanged: (_) {},
              onOpenResource: onOpen,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('one scanned item shows the category leaf and one destination', (
    tester,
  ) async {
    value.addAll({
      'source_kind': 'photo',
      'inventory_id': inv,
      'space_id': space,
      'location': 'Garage',
    });
    value['items'] = [value['items'][0]];
    value['items'][0]['item']['category'] = 'Hardware > Power tools > Drills';
    await mount(tester, brightness: Brightness.dark);
    expect(find.text('Drills · Qty 1'), findsOneWidget);
    expect(find.text('Garage'), findsOneWidget);
    expect(find.text('Uncheck all'), findsNothing);
    expect(find.textContaining('Ready to save'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await captureAuditCapture?.call('single-draft');
    f.respond = (request) => {
      'capture': {
        ...value,
        'status': 'saved',
        'receipt': {'saved_count': 1, 'review_count': 0, 'failures': []},
      },
    };
    await tester.tap(find.widgetWithText(FilledButton, 'Save items'));
    await tester.pumpAndSettle();
    expect(find.text('1 item saved to Garage.'), findsOneWidget);
    expect(find.text('Saved to Garage'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Save items'), findsNothing);
    await captureAuditCapture?.call('single-saved');
  });

  testWidgets(
    'a partial save reports only confirmed rows and keeps the retry available',
    (tester) async {
      value.addAll({
        'source_kind': 'text',
        'status': 'saving',
        'inventory_id': inv,
        'space_id': space,
        'location': 'Garage',
        'receipt': {
          'saved_count': 1,
          'review_count': 0,
          'failures': [
            {'reason': 'Item limit reached'},
          ],
        },
      });
      await mount(tester);
      expect(find.text('1 saved · 1 remaining'), findsOneWidget);
      expect(find.text('Retry save safely'), findsOneWidget);
      expect(find.textContaining('Ready to save'), findsNothing);
    },
  );

  testWidgets(
    'native scan review can uncheck an item and dismiss without saving',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const codec = StandardMethodCodec();
      final closed = Completer<Object?>();
      late Map model;
      messenger.setMockMethodCallHandler(NativePresentation.channel, (
        call,
      ) async {
        model = call.arguments as Map;
        return closed.future;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          NativePresentation.channel,
          null,
        ),
      );
      await mount(tester);
      final review = tester
          .state<ChatCaptureCardState>(find.byType(ChatCaptureCard))
          .presentPhotoReview();
      await tester.pumpAndSettle();
      expect(model['title'], 'Review scan');
      expect((model['sections'][0]['rows'] as List).map((row) => row['id']), [
        'all',
        'details',
        'save',
      ]);
      expect(model['sections'][1]['title'], '2 of 2 selected');
      final reply = Completer<dynamic>();
      final toggle = messenger.handlePlatformMessage(
        NativePresentation.channel.name,
        codec.encodeMethodCall(
          MethodCall('action', {'token': model['token'], 'id': 'toggle-0'}),
        ),
        (bytes) => reply.complete(codec.decodeEnvelope(bytes!)),
      );
      for (var frame = 0; frame < 30 && !reply.isCompleted; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(reply.isCompleted, isTrue);
      await toggle;
      final refreshed = await reply.future;
      expect(refreshed['sections'][1]['title'], '1 of 2 selected');
      expect(value['items'][0]['selected'], false);
      closed.complete(null);
      await tester.pumpAndSettle();
      await review;
      expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
    },
  );

  for (final allowed in [true, false]) {
    testWidgets('empty organization can create a draft destination: $allowed', (
      t,
    ) async {
      api = ApiClient.forWorld(f.api, 'org-a', isCurrent: () => true);
      final original = f.respond;
      f.respond = (r) {
        if (r.path.endsWith('/directory')) return {'can_create_space': allowed};
        if (r.path.endsWith('/spaces')) {
          if (r.method == 'POST') {
            return {
              'space': {'inventory_id': inv, 'id': space, 'name': 'Workshop'},
            };
          }
          return {
            'inventories': [
              {'can_edit': true, 'inventory_id': inv, 'spaces': []},
            ],
          };
        }
        return original(r);
      };
      await mount(t);
      final choose = find.widgetWithText(FilledButton, 'Choose a Space');
      await t.ensureVisible(choose);
      await t.tap(choose);
      await t.pumpAndSettle();
      final create = find.text('Create new Space');
      if (!allowed) {
        expect(create, findsNothing);
        expect(find.textContaining('need edit access'), findsOneWidget);
        expect(f.requests.where((r) => r.method != 'GET'), isEmpty);
        return;
      }
      await t.tap(create);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Workshop');
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final post = f.requests.singleWhere(
        (r) => r.method == 'POST' && r.path.endsWith('/spaces'),
      );
      expect(post.path, '/worlds/org-a/spaces');
      expect(post.data, {'name': 'Workshop'});
      final patch = f.requests.singleWhere((r) => r.method == 'PATCH');
      expect(patch.data['changes'], {'inventory_id': inv, 'space_id': space});
      final save = f.requests.singleWhere((r) => r.path.endsWith('/save'));
      expect(save.data['confirm_items'], isTrue);
      expect(save.data['revision'], 2);
      expect(find.text('Saved to Garage'), findsOneWidget);
    });
  }

  testWidgets('review photo scrolls away with extracted items', (t) async {
    value['source_kind'] = 'photo';
    value['items'] = List.generate(
      20,
      (i) => {
        'index': i,
        'selected': true,
        'item': {'name': 'Tool $i', 'quantity': 1, 'category': 'Tools'},
      },
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 500,
            child: ChatCaptureCard(
              api: api,
              conversationId: 'conversation',
              draft: value,
              embedded: true,
              reviewHeader: const SizedBox(
                key: Key('review-photo-test'),
                height: 180,
                child: Text('Source photo'),
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.byKey(const Key('review-photo-test')).hitTestable(),
      findsOneWidget,
    );
    await t.drag(
      find.byKey(const Key('extraction-preview-scroll')),
      const Offset(0, -600),
    );
    await t.pumpAndSettle();
    expect(
      find.byKey(const Key('review-photo-test')).hitTestable(),
      findsNothing,
    );
    expect(
      find.widgetWithText(FilledButton, 'Choose a Space').hitTestable(),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'bulk controls deselect unknown rows without changing recognized rows',
    (t) async {
      value['source_kind'] = 'photo';
      await mount(t);
      await t.tap(find.text('Uncheck unknown items'));
      await t.pumpAndSettle();
      expect(value['items'][0]['selected'], true);
      expect(value['items'][1]['selected'], false);
      await t.tap(find.text('Select all'));
      await t.pumpAndSettle();
      expect(value['items'].every((row) => row['selected'] == true), true);
      await t.tap(find.text('Uncheck all'));
      await t.pumpAndSettle();
      expect(value['items'].every((row) => row['selected'] == false), true);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'one creation action selects the new Space and saves the same draft',
    (t) async {
      final action = <String, dynamic>{
        'id': 'creation',
        'status': 'pending',
        'capture_destination': {
          'capture_id': id,
          'place': 'Beauty',
          'revision': 1,
        },
      };
      final regular = f.respond;
      f.respond = (r) {
        if (r.path.endsWith('/structure-actions/creation')) {
          value = {
            ...value,
            'revision': 2,
            'inventory_id': inv,
            'space_id': space,
            'location': 'Beauty',
          };
          return {
            'action': {...action, 'status': 'confirmed'},
            'capture': value,
          };
        }
        return regular(r);
      };
      await mount(t, creation: action);
      expect(find.text('New Space: Beauty'), findsOneWidget);
      await t.ensureVisible(find.text('Create Space & save items'));
      await t.tap(find.text('Create Space & save items'));
      await t.pumpAndSettle();
      expect(value['status'], 'saved');
      final writes = f.requests.where((r) => r.method == 'POST').toList();
      expect(writes.map((r) => r.path), [
        '/worlds/personal/structure-actions/creation',
        '/worlds/personal/conversations/conversation/captures/$id/save',
      ]);
      expect(writes.last.data['revision'], 2);
    },
  );

  testWidgets(
    'created Space stays selected when item save fails and retry does not recreate it',
    (t) async {
      final action = <String, dynamic>{
        'id': 'creation',
        'status': 'pending',
        'capture_destination': {
          'capture_id': id,
          'place': 'Beauty',
          'revision': 1,
        },
      };
      final regular = f.respond;
      var failSave = true;
      f.respond = (r) {
        if (r.path.endsWith('/structure-actions/creation')) {
          value = {
            ...value,
            'revision': 2,
            'inventory_id': inv,
            'space_id': space,
            'location': 'Beauty',
          };
          return {
            'action': {...action, 'status': 'confirmed'},
            'capture': value,
          };
        }
        if (r.path.endsWith('/save') && failSave) throw StateError('offline');
        return regular(r);
      };
      await mount(t, creation: action);
      await t.ensureVisible(find.text('Create Space & save items'));
      await t.tap(find.text('Create Space & save items'));
      await t.pumpAndSettle();
      expect(value['space_id'], space);
      expect(value['status'], 'draft');
      expect(find.textContaining('Save unconfirmed'), findsOneWidget);
      failSave = false;
      await t.ensureVisible(find.text('Retry save safely'));
      await t.tap(find.text('Retry save safely'));
      await t.pumpAndSettle();
      expect(value['status'], 'saved');
      expect(
        f.requests.where((r) => r.path.endsWith('/structure-actions/creation')),
        hasLength(1),
      );
    },
  );

  testWidgets(
    'chat save confirms once and a failed save is not retried silently',
    (t) async {
      value.addAll({
        'inventory_id': inv,
        'space_id': space,
        'location': 'Garage',
      });
      await mount(t);
      final saving = t
          .state<ChatCaptureCardState>(find.byType(ChatCaptureCard))
          .saveFromChat();
      await t.pumpAndSettle();
      await saving;
      expect(value['status'], 'saved');
      expect(
        find.text('1 item saved to Garage. 1 sent to Review.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('Saved to Garage'), findsOneWidget);
      expect(f.requests.where((r) => r.path.endsWith('/save')).length, 1);
      await t
          .state<ChatCaptureCardState>(find.byType(ChatCaptureCard))
          .saveFromChat();
      expect(f.requests.where((r) => r.path.endsWith('/save')).length, 1);
    },
  );

  testWidgets(
    'chat save failure keeps draft editable without claiming success',
    (t) async {
      value.addAll({
        'inventory_id': inv,
        'space_id': space,
        'location': 'Garage',
      });
      f.status = 503;
      f.respond = (_) => {'detail': 'Temporarily unavailable'};
      await mount(t);
      final saving = t
          .state<ChatCaptureCardState>(find.byType(ChatCaptureCard))
          .saveFromChat();
      await t.pumpAndSettle();
      await saving;
      expect(value['status'], 'draft');
      expect(find.text('Saved to Garage'), findsNothing);
      expect(f.requests.where((r) => r.path.endsWith('/save')).length, 1);
    },
  );

  testWidgets(
    'an empty receipt cannot dismiss the draft or report an item saved',
    (t) async {
      value.addAll({
        'inventory_id': inv,
        'space_id': space,
        'location': 'Garage',
      });
      f.respond = (_) => {
        'capture': {
          ...value,
          'status': 'saved',
          'receipt': {'saved_count': 0, 'review_count': 0, 'failures': []},
        },
      };
      await mount(t);
      await t.tap(find.text('Save items'));
      await t.pumpAndSettle();
      expect(find.textContaining('Save unconfirmed'), findsOneWidget);
      expect(find.text('Retry save safely'), findsOneWidget);
      expect(find.text('Saved to Garage'), findsNothing);
    },
  );

  testWidgets(
    'spreadsheet save resumes checkpointed batches without another tap',
    (t) async {
      value = {
        ...draft(),
        'source_kind': 'spreadsheet',
        'inventory_id': inv,
        'space_id': space,
        'location': 'Garage',
      };
      final original = f.respond;
      var saves = 0;
      f.respond = (r) {
        if (!r.path.endsWith('/save')) return original(r);
        saves++;
        value = {
          ...value,
          'status': saves == 3 ? 'saved' : 'saving',
          'processed_count': saves * 200,
          'receipt': {
            'saved_count': saves * 200,
            'review_count': 0,
            'resource_links': [],
            'failures': [],
          },
        };
        return {'capture': value};
      };
      await mount(t);
      await t.tap(find.widgetWithText(FilledButton, 'Save items'));
      await t.pumpAndSettle();
      expect(saves, 3);
      expect(value['status'], 'saved');
      expect(value['receipt']['saved_count'], 600);
    },
  );

  test('invalid capture cannot render editable data', () {
    expect(parseChatCapture(draft()), isNotNull);
    expect(parseChatCapture({...draft(), 'revision': '1'}), isNull);
    expect(
      parseChatCapture({
        ...draft(),
        'items': [
          {'index': 2},
        ],
      }),
      isNull,
    );
  });
  for (final brightness in Brightness.values) {
    testWidgets('explicit capture selection and saving $brightness', (t) async {
      await mount(t, brightness: brightness);
      expect(find.text('Needs Review'), findsOneWidget);
      await captureAuditCapture?.call('draft-${brightness.name}');
      expect(find.byType(ActionChip), findsNothing);
      expect(
        find.widgetWithText(FilledButton, 'Choose a Space'),
        findsOneWidget,
      );
      await t.tap(find.byType(Checkbox).last);
      await t.pumpAndSettle();
      expect(find.text('1 of 2 selected · Not saved yet'), findsOneWidget);
      expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
      await t.tap(find.widgetWithText(FilledButton, 'Choose a Space'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ListTile, 'Garage'));
      await t.pumpAndSettle();
      expect(find.text('Garage'), findsOneWidget);
      expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
      await t.tap(find.text('Save items'));
      await t.pumpAndSettle();
      expect(find.text('Saved to Garage'), findsOneWidget);
      expect(find.text('Drill · Qty 1 · 1 in Review'), findsOneWidget);
      await captureAuditCapture?.call('saved-${brightness.name}');
      expect(f.requests.where((r) => r.path.endsWith('/save')).length, 1);
      expect(t.takeException(), isNull);
    });
  }
  for (final brightness in Brightness.values) {
    testWidgets(
      '1000 saved items stay compact and details are lazy $brightness',
      (t) async {
        value.addAll({
          'status': 'saved',
          'inventory_id': inv,
          'space_id': space,
          'location': 'Garage',
          'items': List.generate(
            1000,
            (i) => {
              'index': i,
              'selected': true,
              'item': {
                'name': 'Part $i',
                'category': 'Hardware',
                'quantity': 1,
              },
            },
          ),
          'receipt': {
            'saved_count': 1000,
            'review_count': 0,
            'failures': [],
            'resource_links': List.generate(
              1000,
              (i) => AskResourceLink(
                kind: 'item',
                id: 'dddddddd-dddd-4ddd-8ddd-${i.toString().padLeft(12, '0')}',
                inventoryId: inv,
                label: 'Part $i',
              ).toJson(),
            ),
          },
        });
        AskResourceLink? opened;
        await mount(t, brightness: brightness, onOpen: (link) => opened = link);
        expect(find.text('1000 items saved'), findsOneWidget);
        expect(find.text('Part 0'), findsNothing);
        expect(find.text('Open Part 0'), findsNothing);
        expect(find.text('Open Part 999'), findsNothing);
        expect(t.getSize(find.byType(ChatCaptureCard)).height, lessThan(300));
        await captureAuditCapture?.call('compact-1000-${brightness.name}');
        await t.tap(find.text('Open Garage'));
        expect(opened?.id, space);
        expect(opened?.kind, 'space');
        await t.tap(find.text('View 1000 extracted items'));
        await t.pumpAndSettle();
        expect(find.text('Extraction details'), findsOneWidget);
        expect(find.text('Part 0'), findsOneWidget);
        expect(find.text('Part 999'), findsNothing);
        expect(find.byType(ListTile).evaluate().length, lessThan(30));
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('large text stays scrollable', (t) async {
    await mount(t, scale: 2);
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.widgetWithText(FilledButton, 'Choose a Space'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'unknown quantity is explicit and can be omitted without saving',
    (t) async {
      value['source_kind'] = 'text';
      value['summary'] = {
        'unknown_quantity_indices': [1],
      };
      value['items'][1]['item']['name'] = 'Peas';
      value['items'][1]['item']['quantity'] = 1;
      await mount(t);
      expect(find.textContaining('Quantity needed'), findsOneWidget);
      await captureAuditCapture?.call('unknown-quantity');
      await t.tap(find.text('Add quantity'));
      await t.pumpAndSettle();
      expect(
        t.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
        '',
      );
      await t.ensureVisible(find.text('Leave this item out for now'));
      await t.pumpAndSettle();
      await t.tap(find.text('Leave this item out for now'));
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(value['items'][1]['selected'], false);
      expect(
        find.widgetWithText(FilledButton, 'Choose a Space'),
        findsOneWidget,
      );
      expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
    },
  );
  testWidgets('Save accepts unknown quantities without opening an editor', (
    t,
  ) async {
    value.addAll({
      'inventory_id': inv,
      'space_id': space,
      'location': 'Pantry',
      'summary': {
        'unknown_quantity_indices': [0],
      },
    });
    await mount(t);
    await t.tap(find.widgetWithText(FilledButton, 'Save items'));
    await t.pumpAndSettle();
    final saves = f.requests.where((r) => r.path.endsWith('/save')).toList();
    expect(saves, hasLength(1));
    expect(saves.single.data['confirm_items'], isTrue);
    expect(find.byType(TextFormField), findsNothing);
    expect(value['items'][0]['item']['quantity'], 1);
  });
  testWidgets('explicitly entering one clears the unknown quantity', (t) async {
    value.addAll({
      'inventory_id': inv,
      'space_id': space,
      'location': 'Pantry',
      'summary': {
        'unknown_quantity_indices': [0],
      },
    });
    await mount(t);
    await t.tap(find.text('Add quantity'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '1');
    await t.ensureVisible(find.text('Update quantity'));
    await t.pumpAndSettle();
    await t.tap(find.text('Update quantity'));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(value['summary']['unknown_quantity_indices'], isEmpty);
    expect(find.widgetWithText(FilledButton, 'Save items'), findsOneWidget);
    expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
  });
  testWidgets('zero quantity correction retains uncertainty', (t) async {
    await mount(t);
    await t.tap(find.byTooltip('Edit Unknown fastener'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Quantity'), '0');
    await t.tap(find.text('Update draft'));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(value['items'][1]['item']['quantity'], 0);
    expect(value['items'][1]['item']['scan_evidence']['needs_review'], true);
    expect(f.requests.where((r) => r.path.endsWith('/save')), isEmpty);
  });
  testWidgets('duplicate save needs a second explicit choice', (t) async {
    value.addAll({
      'inventory_id': inv,
      'space_id': space,
      'location': 'Garage',
      'destination_label': 'Tools',
    });
    final normal = f.respond;
    f.respond = (r) {
      if (r.path.endsWith('/save') && r.data['allow_duplicates'] != true) {
        f.status = 409;
        return {
          'detail': {
            'code': 'capture_duplicates',
            'resource_links': [
              AskResourceLink(
                kind: 'item',
                id: id,
                inventoryId: inv,
                label: 'Computer mouse',
              ).toJson(),
            ],
          },
        };
      }
      f.status = 200;
      return normal(r);
    };
    await mount(t);
    await t.tap(find.text('Save items'));
    await t.pumpAndSettle();
    expect(find.text('Possible existing items'), findsOneWidget);
    expect(find.text('Computer mouse'), findsOneWidget);
    expect(find.text('Saving…'), findsNothing);
    await t.tap(find.text('Keep draft'));
    await t.pumpAndSettle();
    expect(value['status'], 'draft');
    await t.tap(find.text('Save items'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save separately'));
    await t.pumpAndSettle();
    expect(value['status'], 'saved');
    expect(f.requests.last.data['allow_duplicates'], true);
  });
}
