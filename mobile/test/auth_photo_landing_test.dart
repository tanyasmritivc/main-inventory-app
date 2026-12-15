import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/auth/auth_page.dart';
import 'package:mobile/features/auth/auth_photo_landing.dart';

const output = String.fromEnvironment('AUTH_PHOTO_SCREENSHOTS');
const boundary = Key('photo-screen-capture');

void main() {
  setUpAll(() async {
    if (output.isEmpty) return;
    for (final alias in [
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
      '.SF Pro Text',
      '.SF Pro Display',
      'Roboto',
    ]) {
      await (FontLoader(alias)..addFont(
            File(
              '/System/Library/Fonts/SFNS.ttf',
            ).readAsBytes().then(ByteData.sublistView),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final scenario in [
    'normal',
    'se',
    'apple-failed',
    'loading',
    'more-options',
    'smallest-text',
    'largest-text',
  ]) {
    testWidgets('returning sign-in $scenario', (tester) async {
      final se = scenario == 'se' || scenario == 'smallest-text';
      final size = se ? const Size(375, 667) : const Size(440, 956);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final scale = scenario == 'smallest-text'
          ? .82
          : scenario == 'largest-text'
          ? 3.1
          : 1.0;
      final error = scenario == 'apple-failed'
          ? 'Apple sign-in failed. Try again.'
          : null;
      rootBundle.evict('assets/auth_photos/labels.json');
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.create(Brightness.dark),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: EdgeInsets.only(
                  top: se ? 20 : 62,
                  bottom: se ? 0 : 34,
                ),
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: AuthPhotoLanding(
              googleIcon: const GoogleAuthLogo(),
              google: () {},
              apple: () {},
              email: (_) {},
              terms: () {},
              privacy: () {},
              error: error,
              busy: scenario == 'loading' ? 'apple' : null,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      if (output.isNotEmpty) {
        await tester.runAsync(() async {
          await precacheImage(
            const AssetImage('assets/auth_photos/auth_photo_1_bins.jpg'),
            tester.element(find.byType(AuthPhotoLanding)),
          );
        });
        for (int frame = 0; frame < 60; frame++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 16));
          if (find
                  .text('Extension springs × 14', findRichText: true)
                  .evaluate()
                  .isNotEmpty &&
              tester
                  .widgetList<RawImage>(find.byType(RawImage))
                  .any((image) => image.image != null)) {
            break;
          }
        }
        expect(
          find.text('Extension springs × 14', findRichText: true),
          findsOneWidget,
        );
        expect(
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .any((image) => image.image != null),
          isTrue,
        );
      }
      expect(find.text('Google'), findsOneWidget);
      expect(find.bySemanticsLabel('Extension springs'), findsNothing);
      if (scenario == 'loading') {
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Google'))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Apple'))
              .onPressed,
          isNull,
        );
      }
      if (error != null) expect(find.text(error), findsOneWidget);
      if (scenario == 'more-options') {
        await tester.tap(find.byKey(const Key('auth-more-options')));
        await tester.pumpAndSettle();
        expect(find.text('Continue with Email'), findsOneWidget);
        expect(find.text('Create account with Email'), findsOneWidget);
        expect(find.text('Forgot password?'), findsOneWidget);
      }
      if (output.isNotEmpty) {
        await tester.runAsync(() async {
          final image = await tester
              .renderObject<RenderRepaintBoundary>(find.byKey(boundary))
              .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$output/$scenario.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      if (scenario == 'largest-text') {
        await tester.ensureVisible(find.byKey(const Key('auth-more-options')));
        expect(
          find.byKey(const Key('auth-more-options')).hitTestable(),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
