import 'package:mobile/features/world/home_petal.dart';
import 'package:mobile/features/chat/chat_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/features/world/organization_orders.dart';
import 'package:mobile/features/world/inventory_inbox.dart';
import 'dart:convert';
import 'package:mobile/core/ui/native_presentation.dart';
import 'package:mobile/features/scan/native_scan_camera.dart';
import 'package:mobile/features/announcements/announcement_host.dart';
import 'package:mobile/core/appearance_controller.dart';
import 'package:mobile/core/ui/skeleton.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/place_session.dart';
import 'package:mobile/features/world/world_shell.dart';
import 'package:mobile/core/ui/scroll_glass.dart';
import 'package:mobile/features/workspaces/hierarchy_page.dart';
import 'package:mobile/features/world/retained_tab_transition.dart';
import 'package:mobile/features/world/world_action_card.dart';
import 'package:mobile/features/world/world_composer.dart';
import 'package:mobile/features/chat/chat_capture_card.dart';
import 'package:mobile/features/chat/assistant_connections_page.dart';
import 'package:mobile/features/chat/chat_history_sheet.dart';
import 'package:mobile/features/workspaces/organization_pill.dart';
import 'support/hierarchy_fixture.dart';
import 'package:mobile/features/world/user_context.dart';
import 'package:mobile/features/inventory/inventory_page.dart'
    show LocationItemsPage;
import 'package:mobile/features/checkout/checkout_page.dart';

Future<void> Function(String)? worldAuditCapture;

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('inbox-assistant:${fixture.account}:personal');
    fixture.status = 200;
    fixture.requests.clear();
    fixture.respond = (request) {
      if (request.path.endsWith('/profile/me')) {
        return {'user_id': 'actor-a', 'display_name': 'Alex'};
      }
      if (request.path.endsWith('/directory')) {
        return {
          'has_items': false,
          'can_create_space': true,
          'inventories': [],
        };
      }
      if (request.path.endsWith('/spaces')) return {'inventories': []};
      return <String, dynamic>{};
    };
  });
  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
    AppTextSize appTextSize = AppTextSize.standard,
    EdgeInsets safeArea = const EdgeInsets.only(top: 44, bottom: 34),
    double? keyboard,
    Brightness brightness = Brightness.light,
    bool bold = false,
    bool returning = true,
    String? organizationId,
    Widget? home,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final key = 'inbox-welcome:${fixture.account}';
    if (returning) {
      await preferences.setBool(key, true);
    } else {
      await preferences.remove(key);
    }
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = PlaceSession(fixture.api, 'actor-a')
      ..organizationId = organizationId
      ..loading = false
      ..navigationReady = true;
    addTearDown(session.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('world-audit-frame'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.create(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: safeArea,
              viewPadding: safeArea,
              textScaler: AppTextScaler(
                TextScaler.linear(scale),
                appTextSize.factor,
              ),
              boldText: bold,
              viewInsets: keyboard == null
                  ? MediaQuery.viewInsetsOf(context)
                  : EdgeInsets.only(bottom: keyboard),
            ),
            child: child!,
          ),
          home: home ?? WorldShell(session: session),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a returning account sees the welcome once per empty organization',
    (tester) async {
      for (final (organization, firstVisit) in [
        ('first-qa', true),
        ('second-qa', true),
        ('first-qa', false),
      ]) {
        await mount(tester, organizationId: organization);
        await tester.pump(const Duration(seconds: 4));
        expect(
          find.textContaining("I'm FindEZ."),
          firstVisit ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  Future<void> revealInboxRow(WidgetTester tester, Finder row) async {
    final scroll = find
        .descendant(
          of: find.byType(InventoryInbox),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(row, 180, scrollable: scroll);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
  }

  Future<void> openInboxChat(WidgetTester tester) async {
    final chat = find.byKey(const ValueKey('open-inbox-chat'));
    await revealInboxRow(tester, chat);
    await tester.tap(chat);
    await tester.pumpAndSettle();
  }

  Future<void> openHistory(WidgetTester tester) async {
    await openInboxChat(tester);
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    final history = find.widgetWithText(PopupMenuItem<String>, 'Chat history');
    await tester.ensureVisible(history);
    await tester.tap(history);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Home rechecks the capture receipt even when the chat timestamp stays the same',
    (tester) async {
      const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      final chat = {
        'id': 'test-chat',
        'title': 'Fasteners',
        'updated_at': '2026-12-14T22:00:00Z',
      };
      var status = 'draft';
      final fallback = fixture.respond;
      fixture.respond = (r) {
        if (r.path.endsWith('/directory')) {
          return {'has_items': true, 'inventories': []};
        }
        if (r.path.endsWith('/continuity')) {
          return {'world': 'personal', 'review_conversation_id': chat['id']};
        }
        if (r.path.endsWith('/conversations')) return [chat];
        if (r.path.endsWith('/conversations/test-chat')) {
          final capture = {
            'id': id,
            'version': 1,
            'revision': 1,
            'status': status,
            'items': [
              {
                'index': 0,
                'selected': true,
                'item': {
                  'name': 'Bearing',
                  'category': 'Hardware',
                  'quantity': 4,
                },
              },
            ],
          };
          return {
            'conversation': chat,
            'messages': [
              for (var i = 0; i < 18; i++)
                {
                  'id': 'before-$i',
                  'role': 'user',
                  'content': 'Earlier message $i',
                },
              {
                'id': id,
                'role': 'assistant',
                'content': '',
                'answer_context': {'chat_capture': capture},
              },
              {
                'id': 'older-copy',
                'role': 'assistant',
                'content': '',
                'answer_context': {
                  'chat_capture': {...capture, 'status': 'draft'},
                },
              },
              for (var i = 0; i < 18; i++)
                {
                  'id': 'after-$i',
                  'role': 'user',
                  'content': 'Later message $i',
                },
            ],
          };
        }
        return fallback(r);
      };
      await mount(tester);
      expect(find.textContaining('1 item not saved'), findsOneWidget);
      expect(find.text('Review your draft'), findsNothing);
      await tester.tap(find.textContaining('1 item not saved'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatCaptureCard).hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      status = 'saved';
      final refresh = tester
          .widget<InventoryInbox>(find.byType(InventoryInbox))
          .onRefresh();
      await tester.pumpAndSettle();
      await refresh;
      await tester.pumpAndSettle();
      expect(find.textContaining('1 item not saved'), findsNothing);
    },
  );

  testWidgets(
    'stocked Home uses a full-width summary and scaled secondary headings',
    (tester) async {
      final inbox = Scaffold(
        body: InventoryInbox(
          organization: 'Superpowered Jalapenos',
          items: 298,
          spaces: 1,
          hasStock: true,
          done: const {},
          otherChats: const [],
          canEditStock: true,
          onAction: (_) {},
          onChat: () {},
          onOverview: () {},
          onRefresh: () async {},
          onOpenThread: (_) {},
          onStockAction: (_) {},
        ),
      );
      for (final mode in Brightness.values) {
        for (final size in AppTextSize.values) {
          for (final systemScale in [1.0, 2.0]) {
            await mount(
              tester,
              brightness: mode,
              appTextSize: size,
              scale: systemScale,
              home: UserContext(
                hasStock: true,
                itemName: 'M4x40mm Half Threaded Screw',
                child: inbox,
              ),
            );
            final stock = find.textContaining('298 items');
            expect(find.text('Needs you.'), findsNothing);
            expect(stock, findsNothing);
            expect(find.textContaining('ways tried'), findsNothing);
            final label = find.text('Suggested');
            final theme = Theme.of(tester.element(label));
            final style = tester.widget<Text>(label).style!;
            expect(style.color, theme.colorScheme.onSurfaceVariant);
            expect(style.fontWeight, FontWeight.w400);
            expect(style.fontSize, theme.textTheme.bodySmall!.fontSize);
            final prompt = find.text('Add a shelf from a photo');
            final card = tester.getRect(
              find.ancestor(of: prompt, matching: find.byType(Card)).first,
            );
            expect(tester.getTopLeft(label).dx, closeTo(card.left + 4, .01));
            expect(
              tester.getBottomRight(prompt).dy,
              lessThan(card.bottom - 10),
            );
            final overview = find.widgetWithText(TextButton, 'Overview');
            final overviewStyle = tester
                .widget<Text>(find.text('Overview'))
                .style!;
            expect(overviewStyle.fontWeight, FontWeight.w400);
            expect(
              overviewStyle.color,
              mode == Brightness.dark
                  ? const Color(0xFFA5B4FC)
                  : const Color(0xFF434FA8),
            );
            await revealInboxRow(tester, overview);
            await tester.tap(overview);
            await tester.pumpAndSettle();
            expect(find.text('1 space so far'), findsOneWidget);
            expect(
              tester.widget<Text>(stock).style!.fontSize,
              theme.textTheme.headlineSmall!.fontSize,
            );
            final stockRect = tester.getRect(
              find.ancestor(of: stock, matching: find.byType(Card)).first,
            );
            expect(stockRect.width, closeTo(390 - 32, .01));
            if (size == AppTextSize.standard && systemScale == 1) {
              await worldAuditCapture?.call('compact-stock-${mode.name}');
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    },
  );

  testWidgets('Ask home uses light display headings above spaced chats', (
    tester,
  ) async {
    final now = DateTime.now();
    await mount(
      tester,
      size: const Size(390, 844),
      brightness: Brightness.dark,
      home: Scaffold(
        body: InventoryInbox(
          organization: 'Superpowered Jalapenos',
          items: 320,
          spaces: 1,
          hasStock: true,
          done: const {},
          canEditStock: true,
          drafts: const {'Show me two timing pulleys': 12},
          onAction: (_) {},
          onChat: () {},
          onOverview: () {},
          onRefresh: () async {},
          onOpenThread: (_) {},
          onStockAction: (_) {},
          otherChats: [
            for (final title in [
              'What items do I have?',
              'Show me two timing pulleys',
            ])
              ConversationSummary(
                id: title,
                title: title,
                updatedAt: now,
                createdAt: now,
              ),
          ],
        ),
      ),
    );
    final countStyle = Theme.of(
      tester.element(find.text('Suggested')),
    ).textTheme.headlineSmall!;
    for (final title in ['Snap a shelf']) {
      final label = find.text(title);
      final style = tester.widget<Text>(label).style!;
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontFamily, countStyle.fontFamily);
      expect(style.letterSpacing, countStyle.letterSpacing);
      expect(
        find.ancestor(
          of: label,
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.header == true,
          ),
        ),
        findsWidgets,
      );
    }
    final firstChat = tester.getRect(
      find.byKey(const ValueKey('open-inbox-chat')),
    );
    final nextChat = tester.getRect(
      find.byKey(const ValueKey('inbox-thread-What items do I have?')),
    );
    expect(nextChat.top - firstChat.bottom, greaterThan(12));
    expect(find.text('My inventory'), findsNothing);
    expect(find.text('Chat history'), findsNothing);
    expect(find.textContaining('12 items not saved'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(
            find.byKey(const ValueKey('inbox-thread-What items do I have?')),
          )
          .subtitle,
      isNull,
    );
    expect(find.text('Talk to your inventory'), findsOneWidget);
    expect(find.text('320 items.'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await worldAuditCapture?.call('ask-home-headings');
    expect(tester.takeException(), isNull);
  });

  for (final (model, size, insets) in [
    ('SE', const Size(375, 667), const EdgeInsets.only(top: 20)),
    (
      '16 Pro Max',
      const Size(440, 956),
      const EdgeInsets.only(top: 62, bottom: 34),
    ),
  ]) {
    for (final mode in Brightness.values) {
      for (final textSize in AppTextSize.values) {
        testWidgets(
          'Home controls remain reachable at $model $mode ${textSize.name}',
          (tester) async {
            final fallback = fixture.respond;
            var unavailable = true;
            fixture.respond = (r) => r.path.endsWith('/conversations')
                ? (unavailable ? throw StateError('Offline fixture') : [])
                : fallback(r);
            for (final systemScale in [1.0, 3.1]) {
              unavailable = true;
              await mount(
                tester,
                size: size,
                safeArea: insets,
                brightness: mode,
                appTextSize: textSize,
                scale: systemScale,
              );
              expect(find.text('My inventory'), findsNothing);
              expect(find.byTooltip('Spaces').hitTestable(), findsOneWidget);
              await openHistory(tester);
              expect(find.text("Couldn't load history."), findsOneWidget);
              unavailable = false;
              final retry = find.widgetWithText(TextButton, 'Retry');
              await tester.ensureVisible(retry);
              await tester.tap(retry);
              await tester.pumpAndSettle();
              expect(find.text('Start your first chat'), findsOneWidget);
              await tester.pumpWidget(const SizedBox());
              await tester.pumpAndSettle();
            }
          },
        );
      }
    }
  }

  for (final (need, action) in [
    ('counts', StockSuggestion.lowStock),
    ('shared', StockSuggestion.loans),
    ('dupes', StockSuggestion.beforeBuying),
  ]) {
    testWidgets('stocked Home opens the right destination for $need', (
      tester,
    ) async {
      fixture.onboarding = {
        'used_by': need == 'shared' ? 'team' : 'solo',
        'main_need': need,
      };
      await fixture.signIn(fixture.account);
      addTearDown(() async {
        fixture.onboarding = {};
        await fixture.signIn(fixture.account);
      });
      final fallback = fixture.respond;
      fixture.respond = (r) {
        if (r.path.endsWith('/directory')) {
          return {
            'has_items': true,
            'inventories': [
              {'inventory_id': 'inv', 'item_count': 3},
            ],
          };
        }
        if (r.path.endsWith('/worlds/personal/spaces')) {
          return {
            'inventories': [
              {
                'inventory_id': 'inv',
                'workspace_id': 'personal',
                'can_edit': true,
                'spaces': [
                  {'space_id': 'shelf', 'name': 'Shelf 4', 'item_count': 2},
                ],
              },
            ],
          };
        }
        if (r.path.endsWith('/inventories/inv')) {
          return {'inventory': inventory('inv', workspace: 'personal')};
        }
        if (r.path.endsWith('/search_items')) {
          return {
            'items': [
              {
                'item_id': 'a',
                'name': 'Bottle',
                'quantity': 4,
                'space_id': 'shelf',
                'location': 'Old shelf',
              },
              {
                'item_id': 'b',
                'name': 'Box',
                'quantity': 2,
                'location': 'Shelf 4',
              },
              {
                'item_id': 'c',
                'name': 'Other item',
                'quantity': 1,
                'space_id': 'other',
                'location': 'Shelf 4',
              },
            ],
          };
        }
        return fallback(r);
      };
      await mount(tester);
      final row = find.text(action.title);
      await revealInboxRow(tester, row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      if (action == StockSuggestion.beforeBuying) {
        expect(
          tester
              .widgetList<TextField>(find.byType(TextField))
              .map((f) => f.controller?.text),
          contains('Do we already have '),
        );
      } else {
        await tester.tap(find.text('Shelf 4'));
        await tester.pumpAndSettle();
        if (action == StockSuggestion.loans) {
          expect(find.byType(CheckoutPage), findsOneWidget);
        } else {
          final opened = tester.widget<LocationItemsPage>(
            find.byType(LocationItemsPage),
          );
          expect(opened.spaceId, 'shelf');
          expect(opened.openLowQuantity, isTrue);
          expect(
            opened.items.map((i) => i.itemId),
            unorderedEquals(['a', 'b']),
          );
          expect(find.text('Low quantity'), findsWidgets);
        }
      }
      expect(
        fixture.requests.where(
          (r) => r.method != 'GET' && !r.path.endsWith('/search_items'),
        ),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  for (final mode in Brightness.values) {
    for (final profile in ['robotics', 'products', 'home', 'stockroom']) {
      testWidgets('v2 inventory profile $profile in ${mode.name}', (
        tester,
      ) async {
        final stocked = profile == 'stockroom';
        fixture.onboarding = {
          'keep_track': stocked ? 'warehouse' : profile,
          'tracked_in': switch (profile) {
            'products' => 'shopify',
            'robotics' => 'spreadsheet',
            _ => 'nowhere',
          },
        };
        await fixture.signIn(fixture.account);
        addTearDown(() async {
          fixture.onboarding = {};
          await fixture.signIn(fixture.account);
        });
        if (stocked) {
          final fallback = fixture.respond;
          fixture.respond = (request) {
            if (request.path.endsWith('/directory')) {
              return {
                'has_items': true,
                'inventories': [
                  {'inventory_id': 'fixture-stock', 'item_count': 8},
                ],
              };
            }
            if (request.path.endsWith('/spaces')) {
              return {
                'inventories': [
                  {
                    'inventory_id': 'fixture-stock',
                    'spaces': [
                      {
                        'id': 'fixture-shelf',
                        'name': 'Receiving shelf',
                        'item_count': 8,
                      },
                    ],
                  },
                ],
              };
            }
            return fallback(request);
          };
        }
        await mount(tester, returning: stocked, brightness: mode);
        if (!stocked) {
          await tester.pump(const Duration(seconds: 4));
          final expected = profile == 'products'
              ? 'Import from Shopify'
              : profile == 'robotics'
              ? 'Import a sheet'
              : 'Snap a shelf';
          final options = find.descendant(
            of: find.byType(InventoryWelcome),
            matching: find.byType(ListTile),
          );
          for (var tick = 0; options.evaluate().isEmpty && tick < 80; tick++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(
            tester.widget<ListTile>(options.first).title,
            isA<Text>().having((text) => text.data, 'first option', expected),
          );
          await worldAuditCapture?.call('v2-$profile-welcome-${mode.name}');
          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();
        }
        expect(find.text('Needs you.'), findsNothing);
        expect(find.widgetWithText(TextButton, 'Overview'), findsOneWidget);
        await worldAuditCapture?.call('v2-$profile-home-${mode.name}');
        if (stocked) {
          await openInboxChat(tester);
          expect(find.textContaining("I'm FindEZ."), findsOneWidget);
          await worldAuditCapture?.call('v2-$profile-chat-${mode.name}');
        }
        // A saved empty Space also has to work after onboarding or with stock elsewhere.
        await tester.pumpWidget(const SizedBox());
        final previous = fixture.respond;
        fixture.respond = (request) {
          if (request.path.endsWith('/worlds/personal/spaces')) {
            return {
              'inventories': [
                {
                  'inventory_id': 'fixture-stock',
                  'workspace_id': 'personal',
                  'can_edit': true,
                  'spaces': [
                    if (stocked)
                      {
                        'id': 'receiving',
                        'name': 'Receiving shelf',
                        'item_count': 8,
                      },
                    {'id': 'empty-bin', 'name': 'Shelf B', 'item_count': 0},
                  ],
                },
              ],
            };
          }
          if (request.path.endsWith('/inventories/fixture-stock')) {
            return {
              'inventory': inventory('fixture-stock', workspace: 'personal'),
            };
          }
          if (request.path.endsWith('/search_items')) {
            return {
              'items': [
                if (stocked)
                  {
                    'item_id': 'item-a',
                    'name': 'Shipping cartons',
                    'quantity': 8,
                    'space_id': 'receiving',
                    'location': 'Receiving shelf',
                  },
              ],
            };
          }
          return previous(request);
        };
        await mount(tester, brightness: mode);
        await tester.tap(find.byTooltip('Spaces'));
        await tester.pumpAndSettle();
        await worldAuditCapture?.call('v2-$profile-spaces-${mode.name}');
        await tester.tap(find.text('Shelf B'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<LocationItemsPage>(find.byType(LocationItemsPage))
              .spaceId,
          'empty-bin',
        );
        final noun = switch (profile) {
          'products' => 'products',
          'robotics' => 'parts',
          'home' => 'things',
          _ => 'stock',
        };
        expect(find.text('Add $noun here when you are ready.'), findsOneWidget);
        await worldAuditCapture?.call('v2-$profile-empty-space-${mode.name}');
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('sample preview can be canceled without creating inventory', (
    tester,
  ) async {
    await mount(tester, returning: false);
    await tester.pump(const Duration(seconds: 4));
    final action = find.text('Just looking? Try sample stuff');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Try sample stuff?'), findsOneWidget);
    expect(find.textContaining('Small box'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    expect(
      fixture.requests.where(
        (r) =>
            ['POST', 'PATCH', 'DELETE'].contains(r.method) &&
            (r.path.contains('/import') || r.path.endsWith('/spaces')),
      ),
      isEmpty,
    );
  });

  testWidgets(
    'Empty account sees the first-open welcome once and returns to Home',
    (tester) async {
      await mount(tester, returning: false);
      await tester.pump(const Duration(seconds: 4));
      expect(find.textContaining("I'm FindEZ."), findsOneWidget);
      expect(find.byTooltip('Spaces'), findsNothing);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Suggested'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('inbox-welcome:${fixture.account}'), isTrue);
      await mount(tester);
      expect(find.text('Suggested'), findsOneWidget);
      expect(find.textContaining("I'm FindEZ."), findsNothing);
    },
  );

  testWidgets(
    'center Add opens the shared item menu from a populated Spaces tab',
    (tester) async {
      final original = fixture.respond;
      fixture.respond = (r) {
        if (r.path.endsWith('/spaces')) {
          return {
            'inventories': [
              {
                'name': 'Workshop',
                'spaces': [
                  {'id': 'space-a', 'name': 'Tools'},
                ],
              },
            ],
          };
        }
        return original(r);
      };
      await mount(tester);
      await tester.tap(find.byTooltip('Spaces'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      for (final text in [
        'Add stuff',
        'Snap a shelf',
        'Import a sheet',
        'Just tell FindEZ',
      ]) {
        expect(find.text(text).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('Just tell FindEZ').hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).hitTestable())
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
    },
  );

  testWidgets('camera lookup opens the full saved item directly', (
    tester,
  ) async {
    const item = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    const inv = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
    final defaults = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/captures/barcode')) {
        return {
          'found_in_inventory': true,
          'inventory_id': inv,
          'existing_item': {'item_id': item, 'name': 'Lookup summary'},
        };
      }
      if (request.path.endsWith('/resources/$inv/item/$item')) {
        return {
          'inventory_id': inv,
          'workspace_id': 'personal',
          'resource': {
            'item_id': item,
            'name': 'Dial test indicator',
            'part_number': 'DT-251',
            'location': 'Tool room',
            'quantity': 1,
          },
        };
      }
      if (request.path.endsWith('/inventories/$inv')) {
        return {
          'inventory': inventory(inv, workspace: 'personal', role: 'viewer'),
        };
      }
      return defaults(request);
    };
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      NativeScanCamera.channel,
      (call) async => call.method == 'present'
          ? {'barcode': 'https://findez.ai/inventory?item=$item&inventory=$inv'}
          : null,
    );
    addTearDown(() {
      debugNativePresentationOverride = null;
      messenger.setMockMethodCallHandler(NativeScanCamera.channel, null);
    });
    await mount(tester);
    debugNativePresentationOverride = true;
    tester.widget<AnnouncementGate>(find.byType(AnnouncementGate)).onCapture();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.text('DT-251'),
      findsWidgets,
      reason: fixture.requests.map((r) => r.path).join(', '),
    );
    expect(find.text('Lookup summary'), findsNothing);
    expect(
      fixture.requests.where((r) => r.path.endsWith('/captures/barcode')),
      hasLength(1),
    );
    expect(
      fixture.requests.where(
        (r) => r.path.endsWith('/add_item') || r.path.endsWith('/update_item'),
      ),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  for (final canManage in [true, false]) {
    testWidgets('Empty Orders explains the next step, manage=$canManage', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      fixture.respond = (request) => {
        'can_manage': canManage,
        'order_lines': [],
        'recorded_inventory': [],
      };
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            canManage ? Brightness.dark : Brightness.light,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: OrganizationOrders(api: fixture.api, organizationId: 'org-a'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          canManage ? 'Add your first order' : 'No supplier orders yet',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Import order'),
        canManage ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'absent');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(fixture.requests.last.queryParameters['query'], 'absent');
      final orderList = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('No matching order lines on this page.'),
        180,
        scrollable: orderList,
      );
      expect(
        find.text('No matching order lines on this page.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byTooltip('Clear search'),
        -180,
        scrollable: orderList,
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          canManage ? 'Add your first order' : 'No supplier orders yet',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Orders keeps supplier quantities separate from matching Space stock',
    (tester) async {
      fixture.respond = (request) => {
        'can_manage': false,
        'order_lines': [
          {
            'name': 'M4 screws',
            'supplier': 'goBILDA',
            'sku': 'S12',
            'order_number': 'G42',
            'received': 25,
            'outstanding': 75,
            'ordered': 100,
          },
        ],
        'recorded_inventory': [
          {
            'name': 'M4 screws',
            'recorded_quantity': 65,
            'space_name': 'Fasteners',
            'location': 'A1',
          },
        ],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: OrganizationOrders(api: fixture.api, organizationId: 'org-a'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'M4');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.textContaining('65 recorded'), findsOneWidget);
      expect(
        find.textContaining('100 ordered · 25 received · 75 outstanding'),
        findsOneWidget,
      );
      expect(find.text('Import or receive an order'), findsNothing);
    },
  );

  testWidgets('Spaces follows web rename and deletion while already visible', (
    tester,
  ) async {
    var rows = <Map<String, dynamic>>[
      {'id': 'space-a', 'name': 'Workbench'},
    ];
    final fallback = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/spaces')) {
        return {
          'inventories': [
            {
              'name': 'Workshop tools',
              'workspace_name': 'Personal',
              'spaces': rows,
            },
          ],
        };
      }
      return fallback(request);
    };
    await mount(tester);
    await tester.tap(find.byTooltip('Spaces'));
    await tester.pumpAndSettle();
    expect(find.text('Workbench'), findsOneWidget);
    rows = [
      {'id': 'space-a', 'name': 'Renamed on web'},
    ];
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Workbench'), findsNothing);
    expect(find.text('Renamed on web'), findsOneWidget);
    rows = [];
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Renamed on web'), findsNothing);
    expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  for (final brightness in Brightness.values) {
    testWidgets('Organization menu opens profile preferences $brightness', (
      tester,
    ) async {
      await mount(tester, brightness: brightness);
      await tester.tap(find.byType(OrganizationPill));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(' · Settings'));
      await tester.pumpAndSettle();
      await worldAuditCapture?.call('settings-${brightness.name}');
      expect(find.text('Theme'), findsNothing);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(find.text('Theme').hitTestable(), findsOneWidget);
      expect(find.text('Text size').hitTestable(), findsOneWidget);
      expect(find.text('Notifications').hitTestable(), findsOneWidget);
      expect(find.text('Account and settings'), findsNothing);
      await worldAuditCapture?.call('avatar-${brightness.name}');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('Ask retains light text with OS Bold Text $brightness', (
      tester,
    ) async {
      await mount(tester, brightness: brightness, bold: true);
      final overview = find.widgetWithText(TextButton, 'Overview');
      await revealInboxRow(tester, overview);
      await tester.tap(overview);
      await tester.pumpAndSettle();
      final heading = tester.widget<Text>(
        find.text("Let's fill your inventory."),
      );
      expect(heading.style?.fontWeight, FontWeight.w500);
      expect(heading.style?.fontFamily, 'CupertinoSystemDisplay');
      expect(heading.style?.letterSpacing, 0);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openInboxChat(tester);
      expect(find.text('Talk to your inventory'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'My tools');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .style
            .fontWeight,
        FontWeight.w400,
      );
      expect(
        MediaQuery.textScalerOf(
          tester.element(find.byType(WorldComposer)),
        ).scale(17),
        closeTo(17.68, .001),
      );
      expect(tester.takeException(), isNull);
      await worldAuditCapture?.call('typography-${brightness.name}');
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('inbox scrolls behind floating controls in $brightness', (
      tester,
    ) async {
      await mount(tester, brightness: brightness, size: const Size(390, 490));
      final list = find.descendant(
        of: find.byType(InventoryInbox),
        matching: find.byType(ListView),
      );
      final switcher = find.byTooltip('Switch organization');
      final tabs = find.byTooltip('Spaces');
      final headerAtRest = tester.getRect(switcher);
      final tabsAtRest = tester.getRect(tabs);
      final viewport = tester.getRect(list);
      expect(viewport.contains(headerAtRest.center), isTrue);
      expect(viewport.contains(tabsAtRest.center), isTrue);
      expect(viewport.right - headerAtRest.right, inInclusiveRange(16, 20));
      expect(
        find.ancestor(of: switcher, matching: find.byType(ScrollGlass)),
        findsOneWidget,
      );
      expect(
        find.ancestor(of: tabs, matching: find.byType(ScrollGlass)),
        findsOneWidget,
      );
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)).first,
      );
      await tester.dragFrom(viewport.center, const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(0));
      expect(tester.getRect(switcher), headerAtRest);
      expect(tester.getRect(tabs), tabsAtRest);
      expect(find.byTooltip('Search inventory'), findsNothing);
    });
  }

  for (final brightness in Brightness.values) {
    for (final profile in [
      (const Size(390, 844), 1.0, 0.0),
      (const Size(320, 568), 1.0, 0.0),
      (const Size(390, 844), 2.0, 0.0),
      (const Size(390, 844), 1.0, 340.0),
      (const Size(1024, 768), 1.0, 0.0),
    ]) {
      testWidgets('Ask layout $brightness $profile', (tester) async {
        await mount(
          tester,
          size: profile.$1,
          scale: profile.$2,
          keyboard: profile.$3,
          brightness: brightness,
        );
        expect(find.byType(InventoryInbox), findsOneWidget);
        await openInboxChat(tester);
        expect(find.byType(WorldComposer), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.text('Dashboard'), findsNothing);
        expect(find.text('What is running low?'), findsNothing);
        expect(find.text('What did I add recently?'), findsNothing);
        if (profile.$1 == const Size(390, 844) &&
            profile.$2 == 1 &&
            profile.$3 == 0) {
          await worldAuditCapture?.call('ask-${brightness.name}');
        }
        await tester.ensureVisible(find.byTooltip('Capture or attach'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Capture or attach'));
        await tester.pumpAndSettle();
        for (final label in [
          'Auto Extract',
          'Attach',
          'Inventory tools',
          'Add context',
        ]) {
          await tester.scrollUntilVisible(
            find.text(label),
            80,
            scrollable: find
                .descendant(
                  of: find.byType(ListView).last,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(find.text(label), findsOneWidget);
        }
        expect(find.byType(BottomSheet), findsNothing);
        if (profile.$1 == const Size(390, 844) &&
            profile.$2 == 1 &&
            profile.$3 == 0) {
          await worldAuditCapture?.call('attachments-${brightness.name}');
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets('page settles without outgoing content or footer relayout', (
    tester,
  ) async {
    final fallback = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/directory')) {
        return {
          'has_items': false,
          'can_create_space': true,
          'inventories': [
            {
              'inventory_id': 'inventory-a',
              'name': 'Workshop',
              'can_edit': true,
            },
          ],
        };
      }
      return fallback(request);
    };
    await mount(tester);
    final ask = tester.getCenter(find.byTooltip('Ask'));
    final add = tester.getCenter(find.byTooltip('Add'));
    final spaces = tester.getCenter(find.byTooltip('Spaces'));
    expect(add.dx, closeTo((ask.dx + spaces.dx) / 2, 1));
    expect(add.dy, ask.dy);
    expect(spaces.dy, ask.dy);
    expect(find.byTooltip('More'), findsNothing);
    final heading = find.text('Suggested');
    await tester.tap(find.byTooltip('Spaces'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(SkeletonPage), findsNothing);
    // The inactive page must stop painting on the first tab frame.
    expect(heading, findsNothing);
    final transition = find.byType(RetainedTabTransition);
    expect(
      find
          .descendant(of: transition, matching: find.byType(OrganizationPill))
          .hitTestable(),
      findsNothing,
    );
    expect(
      find.descendant(
        of: transition,
        matching: find.byTooltip('Search Spaces'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transition,
        matching: find.byKey(const Key('add-another-space')),
      ),
      findsNothing,
    );
    final content = tester.getRect(find.byKey(const ValueKey('world-content')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ask'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.getRect(find.byKey(const ValueKey('world-content'))),
      content,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Spaces is reachable and does not replace Ask with a dashboard', (
    tester,
  ) async {
    final fallback = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/spaces')) {
        return {
          'inventories': [
            {
              'name': 'Workshop tools',
              'workspace_name': 'Personal',
              'spaces': [
                {'name': 'Workbench', 'space_id': 'space-a'},
                {'name': 'Parts drawers', 'space_id': 'space-b'},
              ],
            },
          ],
        };
      }
      return fallback(request);
    };
    await mount(tester);
    await tester.tap(find.byTooltip('Spaces'));
    await tester.pumpAndSettle();
    final title = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.header == true,
      ),
      matching: find.text('Spaces'),
    );
    expect(find.textContaining(' · 2 spaces'), findsNothing);
    expect(title, findsOneWidget);
    expect(
      tester.getCenter(title).dy,
      closeTo(tester.getCenter(find.byTooltip('Search Spaces')).dy, 1),
    );
    expect(
      find.ancestor(of: title, matching: find.byType(ListView)),
      findsNothing,
    );
    expect(find.text('Search Spaces'), findsNothing);
    expect(find.byTooltip('Account'), findsNothing);
    await tester.tap(find.byTooltip('Search Spaces'));
    await tester.pumpAndSettle();
    expect(find.text('Search Spaces'), findsOneWidget);
    expect(find.text('Workbench'), findsOneWidget);
    expect(find.byType(OrganizationPill), findsNothing);
    expect(
      tester.getTopLeft(title).dy,
      lessThan(tester.getTopLeft(find.text('Workbench')).dy),
    );
    await worldAuditCapture?.call('spaces');
    await tester.enterText(find.byType(TextField).last, 'drawers');
    await tester.pumpAndSettle();
    expect(find.text('Workbench'), findsNothing);
    expect(find.text('Parts drawers'), findsOneWidget);
    await tester.tap(find.byTooltip('Close Space search'));
    await tester.pumpAndSettle();
    final more = find.byTooltip('More Spaces options');
    expect(
      tester.getCenter(more).dx,
      greaterThan(tester.getCenter(find.byTooltip('Search Spaces')).dx),
    );
    for (final label in ['Documents and notes', 'People', 'Account settings']) {
      expect(find.text(label), findsNothing);
    }
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Workspaces'), findsNothing);
    expect(find.text('People'), findsOneWidget);
    expect(find.byTooltip('More'), findsNothing);
    for (final removed in ['Overview', 'Review', 'Projects', 'Lent items']) {
      expect(find.text(removed), findsNothing);
    }
    expect(find.byType(OrganizationPill), findsNothing);
    await worldAuditCapture?.call('more');
    await tester.tap(find.text('Documents and notes'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a Space'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<HierarchyPage>(find.byType(HierarchyPage)).panel,
      HierarchyPanel.people,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ask'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('chat title opens its four destinations and preserves drafts', (
    tester,
  ) async {
    final fallback = fixture.respond;
    fixture.respond = (r) {
      if (r.path.endsWith('/conversations')) return [];
      if (r.path.endsWith('/spaces')) {
        return {
          'inventories': [
            {
              'inventory_id': 'inv',
              'spaces': [
                {'space_id': 'shelf', 'name': 'Shelf 4'},
              ],
            },
          ],
        };
      }
      return fallback(r);
    };
    await mount(tester);
    await openInboxChat(tester);
    final field = find.byType(TextField).first;
    await tester.enterText(field, 'Draft for my shelf');
    await tester.pump();
    Future<void> select(String label) async {
      await tester.tap(find.byTooltip('Chat options'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, label));
      await tester.pumpAndSettle();
    }

    await select('Chat history');
    expect(find.byType(ChatHistorySheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(ChatHistorySheet))).pop();
    await tester.pumpAndSettle();
    await select('Inventory overview');
    expect(find.text('Choose a Space'), findsOneWidget);
    expect(find.text('Shelf 4'), findsOneWidget);
    Navigator.of(tester.element(find.text('Choose a Space'))).pop();
    await tester.pumpAndSettle();
    await select('Connections');
    expect(find.byType(AssistantConnectionsPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(AssistantConnectionsPage))).pop();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      'Draft for my shelf',
    );
    await select('New chat');
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('each inbox row slides into its own conversation', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'inbox-assistant:${fixture.account}:personal',
      'primary',
    );
    final fallback = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/conversations')) {
        return [
          {'id': 'photo', 'title': 'Photo'},
          {'id': 'primary', 'title': 'Inventory'},
          {'id': 'hi', 'title': 'hi'},
        ];
      }
      final id = request.path.split('/').last;
      if (['primary', 'photo', 'hi'].contains(id)) {
        return {
          'conversation': {'id': id, 'title': id},
          'messages': [
            {'id': 'q-$id', 'role': 'user', 'content': 'Message from $id'},
          ],
        };
      }
      return fallback(request);
    };
    await mount(tester);
    for (final id in ['photo', 'hi', 'primary']) {
      final primary = id == 'primary';
      final row = find.byKey(
        ValueKey(primary ? 'open-inbox-chat' : 'inbox-thread-$id'),
      );
      await revealInboxRow(tester, row);
      final leading = tester.widget<ListTile>(row).leading;
      if (primary) {
        expect((leading as HomePetal).art, HomePetalArt.mark);
        expect(
          find.descendant(
            of: row,
            matching: find.byIcon(Icons.arrow_forward_ios_rounded),
          ),
          findsOneWidget,
        );
      } else {
        expect(leading, isNull);
      }
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final destination = find.byType(ChatPage);
      final during = tester.getTopLeft(destination).dx;
      await tester.pumpAndSettle();
      expect(during, greaterThan(tester.getTopLeft(destination).dx));
      expect(find.text('Message from $id'), findsWidgets);
      expect(
        find.textContaining("I'm FindEZ."),
        primary ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'edge-back follows the drag, can cancel and returns Home to its top inset',
    (tester) async {
      await mount(tester, size: const Size(375, 600));
      await openInboxChat(tester);
      final gesture = await tester.startGesture(const Offset(3, 320));
      await gesture.moveBy(const Offset(20, 0));
      await gesture.moveBy(const Offset(45, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.byType(WorldComposer)).dx, greaterThan(35));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back'), findsOneWidget);
      await tester.dragFrom(const Offset(3, 320), const Offset(235, 0));
      await tester.pumpAndSettle();
      final list = tester.widget<ListView>(
        find.descendant(
          of: find.byType(InventoryInbox),
          matching: find.byType(ListView),
        ),
      );
      expect(list.controller!.offset, 0);
      expect(find.byTooltip('Back'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('Home swipe deletes only the confirmed chat', (tester) async {
    final fallback = fixture.respond;
    final ids = ['main', 'photo'];
    fixture.respond = (request) {
      if (request.path.endsWith('/conversations')) {
        return [
          for (final id in ids) {'id': id, 'title': id},
        ];
      }
      if (request.method == 'DELETE' && request.path.endsWith('/photo')) {
        ids.remove('photo');
        return {};
      }
      return fallback(request);
    };
    await mount(tester);
    final row = find.byKey(const ValueKey('inbox-thread-photo'));
    for (final confirm in [false, true]) {
      await revealInboxRow(tester, row);
      await tester.drag(row, const Offset(-270, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete chat?'), findsOneWidget);
      await tester.tap(find.text(confirm ? 'Delete' : 'Cancel'));
      await tester.pumpAndSettle();
      expect(ids, confirm ? ['main'] : ['main', 'photo']);
    }
    expect(row, findsNothing);
    expect(fixture.requests.where((r) => r.method == 'DELETE'), hasLength(1));
  });

  testWidgets('History search filters titles and opens the selected chat', (
    tester,
  ) async {
    final fallback = fixture.respond;
    fixture.respond = (request) {
      if (request.path.endsWith('/conversations')) {
        return [
          {'id': 'chat-tools', 'title': 'Workshop tools'},
          {'id': 'chat-books', 'title': 'Classroom books'},
        ];
      }
      if (request.path.endsWith('/conversations/chat-books')) {
        return {
          'conversation': {'id': 'chat-books', 'title': 'Classroom books'},
          'messages': [
            {'id': 'q1', 'role': 'user', 'content': 'Where are the books?'},
            {
              'id': 'a1',
              'role': 'assistant',
              'content': 'On the classroom shelf.',
            },
          ],
        };
      }
      return fallback(request);
    };
    await mount(tester, brightness: Brightness.dark);
    expect(find.byTooltip('Search inventory'), findsNothing);
    expect(find.byTooltip('Switch organization'), findsOneWidget);
    expect(find.byTooltip('Chat history'), findsNothing);
    await openHistory(tester);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Workshop tools'),
      ),
      findsOneWidget,
    );
    expect(find.byType(BottomSheet), findsOneWidget);
    await worldAuditCapture?.call('history-dark');
    await tester.tap(find.byTooltip('Search chats'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'BOOKS');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Workshop tools'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Classroom books'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'missing');
    await tester.pumpAndSettle();
    expect(find.text('No matching chats'), findsOneWidget);
    await tester.tap(find.byTooltip('Search chats'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Workshop tools'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Classroom books'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('On the classroom shelf.'), findsWidgets);
    expect(find.byTooltip('Spaces'), findsNothing);
    expect(
      fixture.requests.map((r) => r.path),
      contains('/worlds/personal/conversations/chat-books'),
    );
    await worldAuditCapture?.call('conversation-dark');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Photo history opens an empty failed scan and a later load failure preserves the retry prompt',
    (tester) async {
      final fallback = fixture.respond;
      fixture.respond = (request) {
        if (request.path.endsWith('/conversations')) {
          return [
            {'id': 'empty-photo', 'title': 'Photo'},
            {'id': 'saved-photo', 'title': 'Saved photo'},
            {'id': 'unavailable', 'title': 'Unavailable photo'},
          ];
        }
        if (request.path.endsWith('/conversations/saved-photo')) {
          return {
            'conversation': {'id': 'saved-photo', 'title': 'Saved photo'},
            'messages': [
              {
                'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
                'role': 'assistant',
                'content':
                    'Auto Extract found 1 item(s). Review the draft before saving.',
                'answer_context': {
                  'chat_capture': {
                    'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
                    'version': 1,
                    'revision': 1,
                    'status': 'draft',
                    'items': [
                      {
                        'index': 0,
                        'selected': true,
                        'item': {
                          'name': 'Drill',
                          'category': 'Tools',
                          'quantity': 1,
                        },
                      },
                    ],
                  },
                },
              },
            ],
          };
        }
        if (request.path.endsWith('/conversations/empty-photo')) {
          return {
            'conversation': {'id': 'empty-photo', 'title': 'Photo'},
            'messages': [],
          };
        }
        if (request.path.endsWith('/conversations/unavailable')) {
          fixture.status = 503;
          return {'detail': 'Please try again.'};
        }
        return fallback(request);
      };
      await mount(tester, brightness: Brightness.dark);
      await openHistory(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Saved photo'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChatCaptureCard), findsOneWidget);
      expect(
        tester
            .widget<ChatCaptureCard>(find.byType(ChatCaptureCard))
            .conversationId,
        'saved-photo',
      );
      expect(
        fixture.requests.where((request) => request.method != 'GET'),
        isEmpty,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Photo'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No messages were saved in this chat.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Spaces'), findsNothing);
      expect(find.byTooltip('Capture or attach'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'Keep my retry prompt',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch organization'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(' · Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chat history').hitTestable().last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Unavailable photo'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Keep my retry prompt'), findsOneWidget);
      expect(tester.takeException(), isNull);
      fixture.status = 200;
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Glass navigation and history fit narrow screens at large text', (
    tester,
  ) async {
    final fallback = fixture.respond;
    fixture.respond = (request) =>
        request.path.endsWith('/conversations') ? [] : fallback(request);
    await mount(tester, size: const Size(320, 568), scale: 2);
    for (final label in ['Spaces', 'Ask']) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await openHistory(tester);
    expect(find.text('Start your first chat'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Search chats'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'restored assistant import opens its Space and supplies the first follow-up',
    (tester) async {
      // This navigation check exercises the import handoff with static artwork.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      const inventoryId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      const spaceId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
      final prefs = await SharedPreferences.getInstance();
      final key = 'inbox-assistant:${fixture.account}:personal:imports';
      await prefs.setStringList(key, [
        jsonEncode({
          'count': 295,
          'space': 'Parts',
          'space_id': spaceId,
          'inventory_id': inventoryId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      ]);
      addTearDown(() => prefs.remove(key));
      final fallback = fixture.respond;
      fixture.respond = (r) {
        if (r.path.endsWith('/worlds/personal/spaces')) {
          return {
            'inventories': [
              {
                'inventory_id': inventoryId,
                'spaces': [
                  {'id': spaceId, 'name': 'Parts', 'item_count': 295},
                ],
              },
            ],
          };
        }
        if (r.path.endsWith('/resources/$inventoryId/space/$spaceId')) {
          return {
            'inventory_id': inventoryId,
            'resource': {'id': spaceId, 'name': 'Parts'},
          };
        }
        if (r.path.endsWith('/inventories/$inventoryId')) {
          return {'inventory': inventory(inventoryId, workspace: 'personal')};
        }
        if (r.path.contains('/inventories/$inventoryId/')) return {'items': []};
        return fallback(r);
      };
      final requests = <http.Request>[];
      await http.runWithClient(
        () async {
          await mount(tester);
          await openInboxChat(tester);
          expect(find.text('Imported 295 items into Parts.'), findsOneWidget);
          await Scrollable.ensureVisible(
            tester.element(find.text('View Space')),
            alignment: .5,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('View Space'));
          await tester.pumpAndSettle();
          expect(
            fixture.requests.any(
              (r) => r.path.endsWith('/resources/$inventoryId/space/$spaceId'),
            ),
            isTrue,
          );
          expect(find.byType(LocationItemsPage), findsOneWidget);
          await tester.tap(find.byTooltip('Ask FindEZ'));
          await tester.pumpAndSettle();
          expect(find.text('View Space'), findsOneWidget);
          await tester.enterText(
            find.byType(EditableText).hitTestable(),
            'So is it saved?',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Send message').hitTestable());
          for (var i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
          }
          final payload = jsonDecode(requests.single.body);
          expect(payload['message'], 'So is it saved?');
          expect(
            payload['sources'].single['text'],
            'Imported 295 items into Parts.',
          );
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 7));
        },
        () => MockClient((request) async {
          requests.add(request);
          return http.Response(
            'data: {"type":"done","assistant_message":"Yes, 295 items.","conversation_id":"10000000-0000-4000-8000-000000000001","answer_context":{}}\n\ndata: [DONE]\n\n',
            200,
          );
        }),
      );
    },
  );

  for (final fromSheet in [false, true]) {
    testWidgets('First Space keeps chat input connected, fromSheet=$fromSheet', (
      tester,
    ) async {
      addTearDown(tester.view.resetViewInsets);
      const question = 'Can I track my bearings here?';
      final requests = <http.Request>[];
      await http.runWithClient(
        () async {
          await mount(tester);
          if (fromSheet) {
            await tester.tap(find.byTooltip('Add'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Just tell FindEZ'));
            await tester.pumpAndSettle();
          } else {
            await openInboxChat(tester);
          }
          final editable = find.byType(EditableText).hitTestable();
          final original = tester.state<EditableTextState>(editable);
          await tester.tap(editable);
          await tester.pumpAndSettle();
          expect(original.widget.focusNode.hasPrimaryFocus, isTrue);
          for (final inset in [96.0, 220.0, 300.0]) {
            tester.view.viewInsets = FakeViewPadding(bottom: inset);
            await tester.pump();
            expect(tester.state<EditableTextState>(editable), same(original));
            expect(original.widget.focusNode.hasPrimaryFocus, isTrue);
            expect(tester.testTextInput.hasAnyClients, isTrue);
          }
          expect(find.byTooltip('Spaces'), findsNothing);
          tester.testTextInput.enterText('Can I');
          await tester.pump();
          await tester.tap(find.byTooltip('Hide keyboard'));
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          expect(editable, findsOneWidget);
          expect(original.widget.controller.text, 'Can I');
          await tester.tap(editable);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pump();
          expect(original.widget.focusNode.hasPrimaryFocus, isTrue);
          tester.testTextInput.enterText(question);
          await tester.pump();
          expect(original.widget.controller.text, question);
          await tester.tap(find.byTooltip('Send message').hitTestable());
          tester.view.resetViewInsets();
          for (var i = 0; i < 25; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
          }
          expect(requests.single.url.path, '/worlds/personal/ai_command');
          expect(jsonDecode(requests.single.body)['message'], question);
          final prefs = await SharedPreferences.getInstance();
          expect(
            prefs.getString('inbox-assistant:${fixture.account}:personal'),
            '10000000-0000-4000-8000-000000000001',
          );
          expect(find.textContaining('You can track bearings.'), findsWidgets);
          await tester.pumpWidget(const SizedBox());
          // Let decoded WebP frame timers expire after removing their listeners.
          await tester.pump(const Duration(seconds: 7));
        },
        () => MockClient((request) async {
          requests.add(request);
          return http.Response(
            'data: {"type":"done","assistant_message":"You can track bearings.","conversation_id":"10000000-0000-4000-8000-000000000001","answer_context":{}}\n\ndata: [DONE]\n\n',
            200,
          );
        }),
      );
    });
  }

  testWidgets('Ask focuses chat and retains the draft on Back', (tester) async {
    final requests = <http.Request>[];
    final haptics = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add(call.arguments as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await http.runWithClient(
      () async {
        await mount(tester);
        await openInboxChat(tester);
        await tester.enterText(
          find.byType(TextField).first,
          'Where is my drill?',
        );
        await tester.pump();
        await tester.tap(find.byTooltip('Send message'));
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 2)),
          );
        }
        expect(requests.single.url.path, '/worlds/personal/ai_command');
        expect(
          haptics,
          containsAllInOrder([
            'HapticFeedbackType.lightImpact',
            'HapticFeedbackType.selectionClick',
            'HapticFeedbackType.lightImpact',
          ]),
        );
        expect(find.byTooltip('Spaces'), findsNothing);
        expect(find.byTooltip('Account'), findsNothing);
        expect(find.textContaining('Your drill is on Shelf 2.'), findsWidgets);
        final list = find.byType(ListView).first;
        expect(
          tester.getTopLeft(list).dy,
          lessThan(tester.getBottomLeft(find.byTooltip('Back')).dy),
        );
        await tester.drag(list, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(list).dy,
          lessThan(tester.getBottomLeft(find.byTooltip('Back')).dy),
        );
        // Placeholder suggestions rotate on native wall-clock time. Assert the
        // empty, usable composer rather than a particular animation frame.
        final composer = tester.widget<TextField>(find.byType(TextField).first);
        expect(composer.controller!.text, isEmpty);
        expect(
          composer.decoration!.hint ?? composer.decoration!.hintText,
          isNotNull,
        );
        expect(find.byTooltip('Send message'), findsNothing);
        await worldAuditCapture?.call('conversation-clearance');
        await tester.enterText(
          find.byType(TextField).first,
          'What about the charger?',
        );
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Spaces'), findsOneWidget);
        expect(find.byType(InventoryInbox), findsOneWidget);
        await openInboxChat(tester);
        expect(find.text('What about the charger?'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        requests.add(request);
        final delta = jsonEncode({
          'type': 'delta',
          'delta': 'Your drill is on Shelf 2.',
        });
        final done = jsonEncode({
          'type': 'done',
          'conversation_id': '10000000-0000-4000-8000-000000000001',
          'assistant_message': 'Your drill is on Shelf 2.',
          'answer_context': {},
        });
        return http.Response(
          'data: $delta\n\ndata: $done\n\ndata: [DONE]\n\n',
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      }),
    );
  });
  testWidgets('New chat clears the completed conversation ID', (tester) async {
    final requests = <http.Request>[];
    final prefs = await SharedPreferences.getInstance();
    const firstId = '10000000-0000-4000-8000-000000000001';
    const nextId = '10000000-0000-4000-8000-000000000002';
    final fallback = fixture.respond;
    fixture.respond = (r) {
      if (r.path.endsWith('/conversations')) {
        return [
          {'id': nextId, 'title': 'Second question'},
          {'id': firstId, 'title': 'First question'},
        ];
      }
      if (r.path.endsWith('/conversations/$firstId')) {
        return {
          'conversation': {'id': firstId, 'title': 'First question'},
          'messages': [
            {'id': 'm1', 'role': 'user', 'content': 'First question'},
          ],
        };
      }
      return fallback(r);
    };
    await http.runWithClient(
      () async {
        await mount(tester);
        await openInboxChat(tester);
        for (final question in ['First question', 'Second question']) {
          await tester.enterText(find.byType(TextField).first, question);
          await tester.pump();
          await tester.tap(find.byTooltip('Send message'));
          for (var i = 0; i < 25; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
          }
          if (question == 'First question') {
            expect(find.textContaining('Completed answer'), findsWidgets);
            await tester.tap(find.byTooltip('New chat'));
            await tester.pump();
            expect(find.text('First question'), findsNothing);
            expect(find.textContaining('Completed answer'), findsNothing);
          }
        }
        expect(requests, hasLength(2));
        expect(
          jsonDecode(requests.last.body).containsKey('conversation_id'),
          isFalse,
        );
        expect(
          prefs.getString('inbox-assistant:${fixture.account}:personal'),
          firstId,
        );
        await tester.pumpWidget(const SizedBox());
        await mount(tester);
        await openInboxChat(tester);
        expect(find.textContaining("I'm FindEZ."), findsOneWidget);
        expect(find.text('First question'), findsOneWidget);
        expect(find.text('Second question'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        requests.add(request);
        return http.Response(
          'data: {"type":"done","assistant_message":"Completed answer","conversation_id":"${requests.length == 1 ? firstId : nextId}","answer_context":{}}\n\ndata: [DONE]\n\n',
          200,
        );
      }),
    );
  });

  testWidgets(
    'New chat cancels an in-flight answer and sends without old conversation',
    (tester) async {
      final requests = <http.BaseRequest>[];
      final old = StreamController<List<int>>();
      var cancelled = false;
      old.onCancel = () {
        cancelled = true;
      };
      await http.runWithClient(
        () async {
          await mount(tester);
          await openInboxChat(tester);
          await tester.enterText(find.byType(TextField).first, 'Old question');
          await tester.pump();
          await tester.tap(find.byTooltip('Send message'));
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
          }
          old.add(
            utf8.encode('data: {"type":"status","message":"Thinking..."}\n\n'),
          );
          await tester.pump();
          await tester.tap(find.byTooltip('New chat'));
          await tester.pump();
          expect(find.text('Old question'), findsNothing);
          await tester.enterText(
            find.byType(TextField).first,
            'Fresh question',
          );
          await tester.pump();
          await tester.tap(find.byTooltip('Send message'));
          for (var i = 0; i < 25; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
          }
          expect(requests, hasLength(2));
          expect(
            jsonDecode(
              (requests.last as http.Request).body,
            ).containsKey('conversation_id'),
            isFalse,
          );
          expect(find.textContaining('Fresh answer'), findsWidgets);
          expect(find.text('Old question'), findsNothing);
          expect(cancelled, isTrue);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient.streaming((request, body) async {
          requests.add(request);
          if (requests.length == 1) {
            return http.StreamedResponse(old.stream, 200);
          }
          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                'data: {"type":"done","assistant_message":"Fresh answer","conversation_id":"10000000-0000-4000-8000-000000000002","answer_context":{}}\n\ndata: [DONE]\n\n',
              ),
            ),
            200,
          );
        }),
      );
      await tester.runAsync(old.close);
    },
  );

  test(
    'world API routes history and refuses stale organization clients',
    () async {
      var current = true;
      final api = ApiClient.forWorld(
        fixture.api,
        'org-a',
        isCurrent: () => current,
      );
      expect(api.inventoryPath('/ai_command'), '/worlds/org-a/ai_command');
      fixture.respond = (_) => [];
      await api.listConversations();
      expect(fixture.requests.last.path, '/worlds/org-a/conversations');
      current = false;
      expect(
        () => api.inventoryPath('/ai_command'),
        throwsA(isA<AskRequestException>()),
      );
    },
  );
  testWidgets(
    'structure card shows exact destination and waits for durable confirmation',
    (tester) async {
      final action = {
        'id': 'review',
        'status': 'pending',
        'workspace_label': 'Workshop',
        'plan': {
          'inventories': [
            {
              'name': 'Hardware',
              'spaces': ['Bolts'],
            },
          ],
        },
      };
      final api = ApiClient.forWorld(
        fixture.api,
        'org-a',
        isCurrent: () => true,
      );
      var changes = 0;
      fixture.respond = (_) => {
        'action': {...action, 'status': 'confirmed'},
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorldActionCard(
              api: api,
              action: action,
              onSaved: () => changes++,
            ),
          ),
        ),
      );
      expect(find.text('Workshop'), findsOneWidget);
      expect(changes, 0);
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(changes, 1);
      expect(find.text('Created Hardware'), findsOneWidget);
      expect(
        fixture.requests.single.path,
        '/worlds/org-a/structure-actions/review',
      );
    },
  );
  testWidgets(
    'one creation card displays dependent items and opens saved Space',
    (tester) async {
      const inventory = '11111111-1111-4111-8111-111111111111';
      const space = '22222222-2222-4222-8222-222222222222';
      final action = <String, dynamic>{
        'id': 'task',
        'version': 2,
        'status': 'pending',
        'plan': {
          'inventories': [
            {
              'name': 'Test',
              'spaces': ['Storage'],
              'items': [
                {'name': 'AA batteries', 'quantity': 10, 'location': 'Storage'},
              ],
            },
          ],
        },
      };
      final api = ApiClient.forWorld(
        fixture.api,
        'org-a',
        isCurrent: () => true,
      );
      fixture.respond = (_) => {
        'action': {
          ...action,
          'status': 'confirmed',
          'receipt': {
            'resource_links': [
              {
                'kind': 'space',
                'id': space,
                'inventory_id': inventory,
                'label': 'Storage',
                'href': 'findez://space/$inventory/$space',
              },
            ],
          },
        },
      };
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorldActionCard(
              api: api,
              action: action,
              onOpenResource: (_) => opened = true,
            ),
          ),
        ),
      );
      expect(find.text('AA batteries · Qty 10 · Storage'), findsOneWidget);
      await tester.tap(find.text('Create & complete'));
      await tester.pumpAndSettle();
      expect(fixture.requests.length, 1);
      expect(find.text('Create & complete'), findsNothing);
      await tester.tap(find.text('Open Storage'));
      expect(opened, isTrue);
      expect(fixture.requests.length, 1);
    },
  );
}
