import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'direct_spreadsheet_import_test.dart' show TestSpreadsheetPicker;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile/core/ui/native_menu_button.dart';
import 'package:mobile/core/ui/native_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/features/inventory/inventory_page.dart';
import 'package:mobile/features/inventory/item_editor_sheet.dart';
import 'package:mobile/features/scan/import_sheet_page.dart';
import 'package:mobile/features/scan/label_link_page.dart';
import 'package:mobile/features/scan/scan_page.dart';
import 'package:mobile/features/scan/space_barcode_flow.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'support/hierarchy_fixture.dart';

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  const scanner = MethodChannel(
    'dev.steenbakker.mobile_scanner/scanner/method',
  );
  const events = MethodChannel('dev.steenbakker.mobile_scanner/scanner/event');
  const orientation = MethodChannel(
    'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
  );
  setUp(() {
    fixture.requests.clear();
    fixture.respond = (_) => <String, dynamic>{};
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(scanner, (call) async {
      if (call.method == 'state') return 1;
      if (call.method == 'start') {
        return {
          'textureId': 1,
          'cameraDirection': 0,
          'numberOfCameras': 1,
          'size': {'width': 390.0, 'height': 844.0},
        };
      }
      return null;
    });
    messenger.setMockMethodCallHandler(events, (_) async => null);
    messenger.setMockMethodCallHandler(orientation, (_) async => null);
  });
  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in [scanner, events, orientation]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  Future<ApiClient> mount(
    WidgetTester tester, {
    bool readOnly = false,
    bool viewer = false,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiClient.forInventory(
      fixture.api,
      InventoryContext.fromJson(
        inventory('capture-inventory', role: viewer ? 'viewer' : 'editor'),
        accountId: 'actor-a',
        expectedInventory: 'capture-inventory',
      ),
      isCurrent: () => true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => LocationItemsPage(
              api: api,
              location: 'Garage',
              spaceId: 'garage-space',
              items: const [],
              thresholds: const {},
              allItems: const [],
              readOnly: readOnly,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
  }

  void expectChoices() {
    for (final label in ['Scan Photo', 'Scan Barcode', 'Import Spreadsheet']) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
    expect(find.text('Manual Add'), findsNothing);
    expect(find.byType(ItemEditorSheet), findsNothing);
  }

  testWidgets('Space add menu opens progressively and handles rapid reversal', (
    tester,
  ) async {
    await mount(tester);
    final button = find.byType(FloatingActionButton);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final fade = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('Scan Photo'),
            matching: find.byType(FadeTransition),
          ),
        )
        .first;
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Scan Photo').hitTestable(), findsNothing);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expectChoices();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Space options use the Flutter menu on iOS and retain import scope',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final api = await mount(tester);
      final menu = find.byWidgetPredicate(
        (widget) => widget is AppMenuButton && widget.label == 'Space options',
      );
      expect(
        find.descendant(of: menu, matching: find.byType(NativeToolbarButton)),
        findsNothing,
      );
      await tester.tap(find.byTooltip('Space options'));
      await tester.pumpAndSettle();
      expect(find.text('Print Bin Label'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Import Spreadsheet'),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.widget<ImportSheetPage>(find.byType(ImportSheetPage));
      expect(page.api, same(api));
      expect(page.location, 'Garage');
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'empty Space Add Item opens an editor in that Space without a write',
    (tester) async {
      await mount(tester);
      final add = find.widgetWithText(OutlinedButton, 'Add Item');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ItemEditorSheet>(find.byType(ItemEditorSheet))
            .initialLocation,
        'Garage',
      );
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    },
  );

  testWidgets('plus opens the same capture choices', (tester) async {
    await mount(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expectChoices();
  });

  testWidgets(
    'photo action opens camera/library choice and cancel stays in Space',
    (tester) async {
      await mount(tester);
      await open(tester);
      await tester.tap(find.text('Scan Photo'));
      await tester.pumpAndSettle();
      expect(find.text('Take photo'), findsOneWidget);
      expect(find.text('Choose photo'), findsOneWidget);
      expect(find.byType(ItemEditorSheet), findsNothing);
      // The photo source sheet dismisses when its backdrop is tapped.
      await tester.tapAt(const Offset(40, 100));
      await tester.pumpAndSettle();
      expect(find.byType(LocationItemsPage), findsOneWidget);
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    },
  );

  testWidgets('barcode action opens the scanner and Back preserves Space', (
    tester,
  ) async {
    await mount(tester);
    await open(tester);
    await tester.tap(find.text('Scan Barcode'));
    await tester.pumpAndSettle();
    expect(find.byType(MobileScanner), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(LocationItemsPage), findsOneWidget);
    expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'standalone scanner opens one destination and retains its route on Back',
    (tester) async {
      final api = fixture.api;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(Brightness.light),
          home: ScanPage(api: api, onSaved: () {}),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Scan Barcode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final detect = tester
          .widget<MobileScanner>(find.byType(MobileScanner))
          .onDetect!;
      const scan = BarcodeCapture(
        barcodes: [
          Barcode(rawValue: 'https://www.findez.ai/inventory?space=Example'),
        ],
      );
      final lookup = Completer<Object?>();
      fixture.respond = (_) => lookup.future;
      detect(scan);
      detect(scan);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LabelLinkPage), findsOneWidget);
      expect(find.text('Checking you have access'), findsOneWidget);
      lookup.complete({'spaces': []});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('This label isn’t available'), findsOneWidget);
      final requestsBeforeRetry = fixture.requests.length;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(fixture.requests.length, greaterThan(requestsBeforeRetry));
      await tester.tap(find.text('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ScanPage), findsOneWidget);
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Space barcode route retains the caller’s permission and refresh callback',
    (tester) async {
      var refreshed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => runSpaceBarcodeFlow(
                  context: context,
                  api: fixture.api,
                  preselectedSpace: 'Garage',
                  permission: 'view',
                  detectedBarcode:
                      'https://www.findez.ai/inventory?item=item-1',
                  onItemsSaved: () async {
                    refreshed++;
                  },
                ),
                child: const Text('Open scanned item'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open scanned item'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final page = tester.widget<LabelLinkPage>(find.byType(LabelLinkPage));
      expect(page.permission, 'view');
      expect(refreshed, 0);
      page.onItemUpdated!();
      expect(refreshed, 1);
      expect(
        fixture.requests.where((r) => r.path.contains('barcode_lookup')),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'unknown barcode offers native label or manual entry and cancels without saving',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      Map<dynamic, dynamic>? model;
      messenger.setMockMethodCallHandler(NativePresentation.channel, (
        call,
      ) async {
        if (call.method == 'present') model = call.arguments as Map;
        return null;
      });
      final previous = debugNativePresentationOverride;
      debugNativePresentationOverride = true;
      addTearDown(() {
        debugNativePresentationOverride = previous;
        messenger.setMockMethodCallHandler(NativePresentation.channel, null);
      });
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => runSpaceBarcodeFlow(
                context: context,
                api: fixture.api,
                preselectedSpace: 'Garage',
                detectedBarcode: '123456789',
                onItemsSaved: () async {
                  saves++;
                },
              ),
              child: const Text('Look up'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Look up'));
      await tester.pumpAndSettle();
      expect(model?['kind'], 'actionSheet');
      expect(model?['actions'], [
        {'id': 'label', 'title': 'Scan Product Label'},
        {'id': 'manual', 'title': 'Enter details manually'},
      ]);
      expect(saves, 0);
      expect(fixture.requests.map((request) => request.path), [
        '/barcode_lookup',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancelling the spreadsheet picker returns to the current Space',
    (tester) async {
      final picker = TestSpreadsheetPicker();
      FilePicker.platform = picker;
      await mount(tester);
      await open(tester);
      await tester.tap(find.text('Import Spreadsheet'));
      await tester.pumpAndSettle();
      expect(picker.calls, 1);
      expect(find.byType(ImportSheetPage), findsNothing);
      expect(find.byType(LocationItemsPage), findsOneWidget);
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    },
  );

  for (final viewer in [false, true]) {
    testWidgets('read-only $viewer does not expose capture entry points', (
      tester,
    ) async {
      await mount(tester, readOnly: !viewer, viewer: viewer);
      expect(find.text('Add Item'), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(fixture.requests.where((r) => r.method != 'GET'), isEmpty);
    });
  }

  testWidgets('capture choices remain usable at narrow width and large text', (
    tester,
  ) async {
    await mount(tester, size: const Size(320, 844), textScale: 1.8);
    await open(tester);
    expectChoices();
    expect(tester.takeException(), isNull);
  });
}
