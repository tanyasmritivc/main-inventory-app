import 'dart:async';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mobile/main.dart';
import 'package:mobile/features/splash/splash_page.dart';
import 'package:mobile/features/splash/glass_reveal.dart';
import 'package:mobile/core/ui/findez_wordmark.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-anon-key',
    );
  });

  testWidgets('renders the FindEZ splash screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(FindEZWordmark), findsOneWidget);
    expect(find.text('FindEZ AI'), findsNothing);
  });
  for (final brightness in Brightness.values) {
    testWidgets(
      'launch holds its animated mark on charcoal in ${brightness.name} mode',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final ready = Completer<void>();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SplashPage(
              ready: ready.future,
              resources: Future.value(null),
              child: const SizedBox.expand(),
            ),
          ),
        );
        final backdrop = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is GlassPainter,
        );
        expect(backdrop, findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        final held =
            tester.widget<CustomPaint>(backdrop).painter! as GlassPainter;
        expect(held.frame.t, holdTime);
        await tester.pump(const Duration(seconds: 1));
        final later =
            tester.widget<CustomPaint>(backdrop).painter! as GlassPainter;
        expect(later.frame.t, holdTime);
        expect(later.lightTime, greaterThan(held.lightTime));
        expect(find.text('FindEZ AI'), findsNothing);
        expect(backdrop, findsOneWidget);
        ready.complete();
        await tester.pumpAndSettle();
        expect(find.text('FindEZ AI'), findsNothing);
      },
    );
  }
  testWidgets(
    'Reduce Motion holds a static mark and fades into the mounted destination',
    (tester) async {
      final ready = Completer<void>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(375, 667),
              disableAnimations: true,
            ),
            child: SplashPage(
              ready: ready.future,
              resources: Future.value(null),
              child: Semantics(
                label: 'First screen',
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.text('FindEZ AI'), findsNothing);
      expect(find.bySemanticsLabel('FindEZ AI'), findsNothing);
      expect(find.bySemanticsLabel('First screen'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.text('FindEZ AI'), findsNothing);
      ready.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.text('FindEZ AI'), findsNothing);
      expect(
        tester.widgetList<Opacity>(find.byType(Opacity)).first.opacity,
        closeTo(.5, .01),
      );
      await tester.pump(const Duration(milliseconds: 151));
      expect(find.bySemanticsLabel('First screen'), findsOneWidget);
      expect(find.text('FindEZ AI'), findsNothing);
    },
  );
}
