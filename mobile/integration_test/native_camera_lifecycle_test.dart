import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/scan/native_scan_camera.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final simulator =
      Platform.isIOS &&
      const bool.fromEnvironment('FINDEZ_SIMULATOR_CAMERA_TEST');

  Future<bool> pickerVisible() async =>
      await NativeScanCamera.channel.invokeMethod<bool>(
        'isSystemPickerVisible',
      ) ==
      true;

  testWidgets(
    'early camera cancellation leaves no system picker above FindEZ',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final camera = NativeScanCamera();
      final first = camera.pick(dark: false);
      camera.cancel();
      expect(await first.timeout(const Duration(seconds: 15)), isNull);
      // A cold Photos service can take time to appear after the native call.
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(await pickerVisible(), isFalse);

      final second = camera.capture(dark: true);
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (!await pickerVisible() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(await pickerVisible(), isTrue);
      camera.cancel();
      expect(await second.timeout(const Duration(seconds: 15)), isNull);
      expect(await pickerVisible(), isFalse);
    },
    skip: !simulator,
  );
}
