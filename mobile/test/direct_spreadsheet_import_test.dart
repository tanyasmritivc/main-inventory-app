import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/inventory_context.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/scan/import_sheet_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/core/place_session.dart';
import 'package:mobile/features/world/world_shell.dart';
import 'support/hierarchy_fixture.dart';

class _Picker extends FilePicker {
  FilePickerResult? result;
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
  }) async => result;
}

void main() {
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  testWidgets(
    'direct import fixes Space, bypasses review and resumes the same session after failure',
    (tester) async {
      final picker = _Picker()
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
        if (request.path.endsWith('/connectors/imports')) {
          final fields = Map.fromEntries((request.data as dio.FormData).fields);
          expect(fields['direct'], 'true');
          expect(fields['space_id'], 'garage-space');
          expect(fields['location'], 'Garage');
          return {'id': 'session', 'kind': 'inventory', 'status': 'review'};
        }
        expect(
          request.path,
          '/inventories/inventory-a/connectors/imports/session/import',
        );
        attempts++;
        if (attempts == 1) throw dio.DioException(requestOptions: request);
        return {
          'id': 'session',
          'status': 'complete',
          'counts': {
            'imported': 2,
            'skipped': 0,
            'failed': 0,
            'pending': 0,
            'total': 2,
          },
        };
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
                  expect(saved, true);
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
      expect(find.text('Save spreadsheet to a Space'), findsOneWidget);
      expect(attempts, 0);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Resume import'), findsOneWidget);
      expect(find.text('Review import'), findsNothing);
      await tester.tap(find.text('Resume import'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(
        fixture.requests
            .where((r) => r.path.endsWith('/connectors/imports'))
            .length,
        1,
      );
      expect(find.text('Import'), findsOneWidget);
      expect(AppTheme.lightBg, const Color(0xFFF6F7F9));
      expect(AppTheme.lightSurface, Colors.white);
    },
  );
  testWidgets(
    'first Space spreadsheet returns to Spaces on cancel without posting to Ask',
    (tester) async {
      FilePicker.platform = _Picker()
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
      await tester.tap(find.byTooltip('Spaces'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start now').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spreadsheet'));
      await tester.pumpAndSettle();
      expect(find.text('Save spreadsheet to a Space'), findsOneWidget);
      expect(find.text('Bolts'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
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
  for (final mode in ['create', 'existing', 'cancel']) {
    testWidgets('world spreadsheet modal: $mode with 295 rows', (tester) async {
      fixture.requests.clear();
      fixture.status = 200;
      final partRows = List.generate(295, (i) => 'Screw $i,1').join('\n');
      final file = PlatformFile(
        name: 'Hardware.csv',
        size: partRows.length + 14,
        bytes: Uint8List.fromList(utf8.encode('name,quantity\n$partRows')),
      );
      FilePicker.platform = _Picker()..result = FilePickerResult([file]);
      final world = ApiClient.forWorld(
        fixture.api,
        'org-a',
        isCurrent: () => true,
      );
      var created = 0, uploaded = 0, batches = 0;
      final target = mode == 'existing' ? 'old' : 'new';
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
                  'spaces': mode == 'existing'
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
            expect(r.data['name'], 'Hardware');
            created++;
            return {
              'space': {
                'name': 'Hardware',
                'id': 'new',
                'inventory_id': 'inventory-a',
                'organization_id': 'org-a',
              },
            };
          case ('GET', '/inventories/inventory-a'):
            return {'inventory': inventory('inventory-a')};
          case ('POST', '/inventories/inventory-a/connectors/imports'):
            final data = r.data as dio.FormData;
            expect(
              Map.fromEntries(data.fields),
              containsPair('space_id', target),
            );
            expect(
              Map.fromEntries(data.fields),
              containsPair('direct', 'true'),
            );
            uploaded++;
            return {'id': 'session', 'status': 'review'};
          case (
            'POST',
            '/inventories/inventory-a/connectors/imports/session/import',
          ):
            batches++;
            return {
              'id': 'session',
              'status': batches == 1 ? 'importing' : 'complete',
              'counts': {
                'imported': batches == 1 ? 200 : 295,
                'pending': batches == 1 ? 95 : 0,
                'skipped': 0,
                'failed': 0,
              },
            };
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
      expect(find.text('Save spreadsheet to a Space'), findsOneWidget);
      if (mode == 'existing') {
        await tester.tap(find.text('Garage'));
        await tester.pumpAndSettle();
      }
      expect(fixture.requests.every((r) => r.method == 'GET'), isTrue);
      await tester.tap(find.text(mode == 'cancel' ? 'Cancel' : 'Save'));
      await tester.pumpAndSettle();
      expect(saved, mode != 'cancel');
      expect(created, mode == 'create' ? 1 : 0);
      expect(uploaded, mode == 'cancel' ? 0 : 1);
      expect(batches, mode == 'cancel' ? 0 : 2);
      expect(
        fixture.requests.any(
          (r) => r.path.contains('captures') || r.path.contains('ai_command'),
        ),
        isFalse,
      );
    });
  }
}
