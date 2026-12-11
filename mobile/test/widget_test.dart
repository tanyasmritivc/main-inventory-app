import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mobile/main.dart';
import 'package:mobile/features/splash/splash_page.dart';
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
    testWidgets('animated launch stays black in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ready = Completer<void>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SplashPage(
            ready: ready.future,
            child: const SizedBox.expand(),
          ),
        ),
      );
      final backdrop = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == Colors.black,
      );
      expect(backdrop, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1450));
      final wordmark = tester.widget<Text>(find.text('FindEZ'));
      expect(wordmark.style?.fontWeight, FontWeight.normal);
      expect(backdrop, findsOneWidget);
      ready.complete();
      await tester.pumpAndSettle();
      expect(find.text('FindEZ'), findsNothing);
    });
  }
}
