import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/ui/native_menu_button.dart';
import 'package:mobile/features/workspaces/organization_pill.dart';

import '../test/support/hierarchy_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'account circle renders a legible initial and opens its choices',
    (tester) async {
      final fixture = HierarchyFixture();
      await fixture.initialize();
      fixture.respond = (_) => {
        'organizations': [
          {'organization_id': 'warehouse', 'name': 'Warehouse'},
        ],
      };
      for (final brightness in Brightness.values) {
        var settingsOpened = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: OrganizationPill(
                    glass: true,
                    api: fixture.api,
                    name: 'Warehouse',
                    id: 'warehouse',
                    accountName: 'QA',
                    onSelected: (_) async {},
                    onAccount: () => settingsOpened = true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final control = find.byType(NativeToolbarButton);
        expect(tester.getSize(control), const Size.square(44));
        final button = tester.widget<NativeToolbarButton>(control);
        expect(button.monogram, 'W');
        expect(button.label, contains('Warehouse'));
        await Future<void>.delayed(const Duration(milliseconds: 400));
        final bytes = await binding.takeScreenshot(
          'account-circle-${brightness.name}',
        );
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
        final image = (await codec.getNextFrame()).image;
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final center = tester.getCenter(control);
        final scale =
            image.width *
            tester.view.devicePixelRatio /
            tester.view.physicalSize.width;
        var inkPixels = 0;
        for (var y = -9; y <= 9; y++) {
          for (var x = -9; x <= 9; x++) {
            final offset =
                (center.dy * scale + y * scale).round() * image.width +
                (center.dx * scale + x * scale).round();
            final red = pixels.getUint8(4 * offset);
            if (brightness == Brightness.dark ? red > 190 : red < 65) {
              inkPixels++;
            }
          }
        }
        expect(
          inkPixels,
          greaterThan(12),
          reason: 'Visible native monogram in ${brightness.name}',
        );
        image.dispose();
        codec.dispose();
        button.onPressed!();
        await tester.pumpAndSettle();
        expect(find.text('Personal'), findsOneWidget);
        await tester.tap(find.text('QA · Settings'));
        await tester.pumpAndSettle();
        expect(settingsOpened, isTrue);
      }
    },
  );
}
