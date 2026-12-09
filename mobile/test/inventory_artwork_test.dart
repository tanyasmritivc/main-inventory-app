import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/world/inventory_inbox.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'inventory artwork follows appearance and motion in $brightness',
      (tester) async {
        const names = ['avatar', 'bin', 'camera', 'sheets', 'bubble'];
        for (final reduced in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Row(
                  children: [
                    for (final name in names) InventoryObject(name, 40),
                  ],
                ),
              ),
            ),
          );
          final providers = tester.widgetList<Image>(find.byType(Image));
          final paths = providers.map(
            (image) => (image.image as AssetImage).assetName,
          );
          final suffix = reduced ? '_still.png' : '.webp';
          expect(paths, [
            for (final name in names)
              'assets/inventory/${name}_${brightness.name}$suffix',
          ]);
          for (final path in paths) {
            expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 7));
      },
    );
  }
}
