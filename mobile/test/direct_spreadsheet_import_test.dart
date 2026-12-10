import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/core/spreadsheet_file.dart';
import 'package:mobile/features/scan/import_sheet_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/core/place_session.dart';
import 'package:mobile/features/world/world_shell.dart';
import 'support/hierarchy_fixture.dart';

class TestSpreadsheetPicker extends FilePicker {
  FilePickerResult? result;
  int calls = 0;
  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    calls++;
    expectSync(type, FileType.custom);
    expectSync(allowedExtensions, spreadsheetExtensions);
    return result;
  }
}

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  test(
    'display filenames preserve ordinary names and remove only leading transfer IDs',
    () {
      expect(
        spreadsheetDisplayName('M3-0.5_hardware.v2.xlsx'),
        'M3-0.5_hardware.v2.xlsx',
      );
      expect(
        spreadsheetDisplayName(
          'ABCDEF12-3456-789A-BCDE-F0123456789A_Stock.csv',
        ),
        'Stock.csv',
      );
      expect(
        spreadsheetDisplayName('792fcd8033164703a11bd33892656ee5.xlsx'),
        'Spreadsheet.xlsx',
      );
    },
  );
  testWidgets(
    'a failed direct upload shows the import error and does not retry',
    (tester) async {
      final picker = TestSpreadsheetPicker()
        ..result = FilePickerResult([
          PlatformFile(
            name: 'items.json',
            size: 2,
            readStream: Stream.value([91, 93]),
          ),
        ]);
      FilePicker.platform = picker;
      var attempts = 0;
      fixture.requests.clear();
      fixture.respond = (request) {
        if (request.path.endsWith('/spaces')) {
          return {
            'spaces': [
              {'id': 'garage-space', 'name': 'Garage'},
            ],
          };
        }
        expect(
          request.path,
          '/inventories/inventory-a/import/spreadsheet/stocktake',
        );
        final form = request.data as dio.FormData;
        expect(Map.fromEntries(form.fields), {'location': 'Garage'});
        expect(form.files.single.key, 'file');
        attempts++;
        throw dio.DioException(requestOptions: request);
      };
      final api = ApiClient.forInventory(
        fixture.api,
        InventoryContext.fromJson(
          inventory('inventory-a'),
          accountId: 'actor-a',
          expectedInventory: 'inventory-a',
        ),
        isCurrent: () => true,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => ImportSheetPage(
                        api: api,
                        location: 'Garage',
                        spaceId: 'garage-space',
                      ),
                    ),
                  );
                  expect(saved, false);
                },
                child: const Text('Import'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose file'));
      await tester.pumpAndSettle();
      expect(find.text('Save to a space'), findsOneWidget);
      expect(attempts, 0);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save to space'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Garage'));
      await tester.pump();
      await tester.tap(find.text('Save to space'));
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(
        find.text(
          "Couldn't import that file. Try again or use a different file.",
        ),
        findsOneWidget,
      );
      expect(find.text('Import'), findsOneWidget);
      expect(AppTheme.lightBg, const Color(0xFFF6F7F9));
      expect(AppTheme.lightSurface, Colors.white);
    },
  );
  testWidgets(
    'first Space spreadsheet returns to Spaces on cancel without posting to Ask',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      FilePicker.platform = TestSpreadsheetPicker()
        ..result = FilePickerResult([
          PlatformFile(
            name: 'Bolts.csv',
            size: 10,
            bytes: Uint8List.fromList(utf8.encode('name\nBolts')),
          ),
        ]);
      fixture.requests.clear();
      fixture.status = 200;
      fixture.respond = (r) {
        if (r.path.endsWith('/directory')) {
          return {
            'world': 'personal',
            'inventories': [],
            'has_items': false,
            'can_create_space': true,
          };
        }
        if (r.path.endsWith('/spaces')) {
          return {'world': 'personal', 'inventories': []};
        }
        return <String, dynamic>{};
      };
      final session = PlaceSession(fixture.api, 'actor-a')
        ..loading = false
        ..navigationReady = true;
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(Brightness.light),
          home: WorldShell(session: session),
        ),
      );
      await tester.pumpAndSettle();
      if (find.byTooltip('Back').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Spaces'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Save to a space'), findsOneWidget);
      expect(find.text('Bolts'), findsOneWidget);
      expect(tester.getSize(find.byType(BottomSheet)).height, lessThan(450));
      tester.view.viewInsets = const FakeViewPadding(bottom: 302);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('Save to space')).dy,
        lessThan(844 - 302),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Search Spaces').hitTestable(), findsOneWidget);
      expect(
        fixture.requests.where(
          (r) =>
              r.method == 'POST' &&
              (r.path.contains('chat') ||
                  r.path.contains('capture') ||
                  r.path.contains('import')),
        ),
        isEmpty,
      );
    },
  );
  for (final mode in ['create', 'existing', 'duplicate', 'cancel']) {
    testWidgets('world spreadsheet modal: $mode with 295 rows', (tester) async {
      fixture.requests.clear();
      fixture.status = 200;
      final partRows = List.generate(295, (i) => 'Screw $i,1').join('\n');
      final file = PlatformFile(
        name: mode == 'cancel'
            ? '${'a' * 99}👩‍🔧 Inventory.csv'
            : '792fcd8033164703a11bd33892656ee5_47ff0b189ecd46838d82594dd4802075_Fastener and Mechanical Parts Database.csv',
        size: partRows.length + 14,
        bytes: Uint8List.fromList(utf8.encode('name,quantity\n$partRows')),
      );
      FilePicker.platform = TestSpreadsheetPicker()
        ..result = FilePickerResult([file]);
      final world = ApiClient.forWorld(
        fixture.api,
        'org-a',
        isCurrent: () => true,
      );
      var created = 0, uploaded = 0;
      fixture.respond = (r) {
        switch ((r.method, r.path)) {
          case ('GET', '/worlds/org-a/directory'):
            return {'world': 'org-a', 'can_create_space': true};
          case ('GET', '/worlds/org-a/spaces'):
            return {
              'world': 'org-a',
              'inventories': [
                {
                  'inventory_id': 'inventory-a',
                  'organization_id': 'org-a',
                  'can_edit': true,
                  'spaces': mode == 'existing' || mode == 'duplicate'
                      ? [
                          {'id': 'old', 'name': 'Garage'},
                        ]
                      : [],
                },
                {
                  'can_edit': false,
                  'spaces': [
                    {'id': 'blocked', 'name': 'Read only'},
                  ],
                },
              ],
            };
          case ('POST', '/worlds/org-a/spaces'):
            expect(r.data['name'], 'Fastener and Mechanical Parts Database');
            created++;
            return {
              'space': {
                'name': 'Fastener and Mechanical Parts Database',
                'id': 'new',
                'inventory_id': 'inventory-a',
                'organization_id': 'org-a',
              },
            };
          case ('GET', '/inventories/inventory-a'):
            return {'inventory': inventory('inventory-a')};
          case (
            'POST',
            '/inventories/inventory-a/import/spreadsheet/stocktake',
          ):
            final data = r.data as dio.FormData;
            expect(Map.fromEntries(data.fields), {
              'location': mode == 'create'
                  ? 'Fastener and Mechanical Parts Database'
                  : 'Garage',
            });
            expect(data.files.single.key, 'file');
            uploaded++;
            return {'inserted': 295, 'failures': 0, 'total_found': 295};
          default:
            throw StateError('Unexpected request ${r.method} ${r.path}');
        }
      };
      bool? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Start import'),
                onPressed: () async {
                  saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          ImportSheetPage(api: world, pickOnOpen: true),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Start import'));
      await tester.pumpAndSettle();
      expect(find.text('Read only'), findsNothing);
      expect(find.text('Save to a space'), findsOneWidget);
      if (mode == 'cancel') {
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'a' * 99,
        );
      } else {
        expect(
          find.text('Fastener and Mechanical Parts Database.csv'),
          findsOneWidget,
        );
      }
      expect(find.text('Choose file'), findsNothing);
      if (mode == 'create') {
        final field = find.byType(TextField);
        final proposed = tester.widget<TextField>(field).controller!.text;
        expect(proposed, 'Fastener and Mechanical Parts Database');
        expect(find.text('+ New space'), findsOneWidget);
        await tester.enterText(field, '👩‍🔧' * 34);
        await tester.pumpAndSettle();
        expect(find.text('Use 100 characters or fewer.'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Save to space'),
              )
              .onPressed,
          isNull,
        );
        await tester.enterText(field, '   ');
        await tester.pump();
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Save to space'),
              )
              .onPressed,
          isNull,
        );
        await tester.enterText(field, proposed);
        await tester.pump();
      }
      if (mode == 'duplicate') {
        await tester.tap(find.text('+ New space'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), '  gArAgE  ');
        await tester.pump();
      }
      if (mode == 'existing') {
        await tester.tap(find.text('Garage'));
        await tester.pumpAndSettle();
      }
      expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
      await tester.tap(
        mode == 'cancel' ? find.byTooltip('Close') : find.text('Save to space'),
      );
      await tester.pumpAndSettle();
      expect(saved, mode != 'cancel');
      expect(created, mode == 'create' ? 1 : 0);
      expect(uploaded, mode == 'cancel' ? 0 : 1);

      expect(
        fixture.requests.any(
          (r) => r.path.contains('captures') || r.path.contains('ai_command'),
        ),
        isFalse,
      );
    });
  }
}
