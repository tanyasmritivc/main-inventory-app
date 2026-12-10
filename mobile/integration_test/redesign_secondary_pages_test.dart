import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/auth/password_recovery_page.dart';
import 'package:mobile/features/scan/connector_review_page.dart';
import 'package:mobile/features/inventory/space_directory.dart';
import 'package:mobile/features/checkout/checkout_page.dart';
import 'package:mobile/features/documents/documents_page.dart';
import 'package:mobile/features/scan/project_kits_page.dart';
import 'package:mobile/features/sharing/review_invitation_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile/features/scan/import_sheet_page.dart';
import 'package:mobile/features/shopping/shopping_list_page.dart';
import '../test/support/hierarchy_fixture.dart';
import '../test/checkout_recovery_test.dart' show CheckoutApi;

class _DesignApi extends CheckoutApi {
  final kit = ProjectKitDetail.fromJson({
    'id': 'kit-fixture',
    'name': 'Bench assembly',
    'location': 'Workshop',
    'summary': {
      'total_lines': 4,
      'ready_lines': 3,
      'missing_lines': 1,
      'readiness_percent': 75,
    },
  });

  @override
  Future<List<ProjectKitSummary>> getProjectKits({
    required String location,
    String? shareId,
  }) async => [kit];

  @override
  Future<List<Map<String, dynamic>>> listSpaces() async => [
    {'id': 'qa-saved-space', 'name': 'Workshop', 'item_count': 0},
  ];

  @override
  Future<SearchItemsResult> searchItems({required String query}) async =>
      SearchItemsResult(items: [], parsed: const {});

  @override
  Future<List<DocumentEntry>> getDocuments({String? itemId}) async => [
    DocumentEntry(
      documentId: 'fixture/guide.pdf',
      filename: 'Assembly guide.pdf',
      displayName: null,
      url: null,
      mimeType: 'application/pdf',
      createdAt: DateTime(2026, 10, 1),
    ),
  ];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final fixture = HierarchyFixture();
  setUpAll(fixture.initialize);
  tearDownAll(() => Supabase.instance.dispose());
  for (final mode in Brightness.values) {
    testWidgets('Secondary pages in ${mode.name}', (tester) async {
      final api = _DesignApi()..fail = false;
      final pages = <String, Widget>{
        '05-new-password': const PasswordRecoveryPage(),
        '33-import': ImportSheetPage(api: api, location: 'Workshop'),
        '34-parts-review': ConnectorReviewPage(
          api: api,
          source: const {
            'kind': 'bom',
            'filename': 'Bench parts.csv',
            'location': 'Workshop',
            'sheets': [
              {
                'name': 'Parts',
                'headers': ['Item', 'Quantity'],
                'row_count': 4,
                'suggested_mapping': {'name': 0, 'quantity': 1},
              },
            ],
          },
        ),
        '35-inventory-spaces': InventorySpacesPage(api: api),
        '46-restock': ShoppingListPage(api: api),
        '43-review-invitation': ReviewInvitationPage(api: api),
        '47-checkout': CheckoutPage(api: api),
        '52-documents': DocumentsPage(api: api, ownerId: () => 'fixture'),
        '54-projects': ProjectKitsPage(api: api, location: 'Workshop'),
        '55-project': ProjectKitDetailPage(api: api, initial: api.kit),
      };
      for (final entry in pages.entries) {
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(entry.key),
            theme: AppTheme.create(mode),
            initialRoute: '/page',
            routes: {
              '/': (_) => const SizedBox.shrink(),
              '/page': (_) => RepaintBoundary(key: key, child: entry.value),
            },
          ),
        );
        // Animated inventory illustrations can keep scheduling frames.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: entry.key);
        expect(find.text('Retry'), findsNothing, reason: entry.key);
        expect(find.byType(BackButton), findsOneWidget, reason: entry.key);
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final frame = await boundary.toImage(pixelRatio: 2);
        try {
          final png = await frame.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
            '${Directory.systemTemp.path}/secondary-${entry.key}-${mode.name}.png',
          );
          await file.writeAsBytes(png!.buffer.asUint8List());
          debugPrint('REDESIGN_SCREEN ${file.path}');
        } finally {
          frame.dispose();
        }
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.byKey(key), findsNothing);
      }
    });
  }
}
