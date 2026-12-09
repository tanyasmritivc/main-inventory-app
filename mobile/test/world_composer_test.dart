import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/world/world_composer.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/world/smooth_typing_hint.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'composer actions and surface follow the selected palette $brightness',
      (tester) async {
        final controller = TextEditingController(text: 'Ready to send');
        final focus = FocusNode();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(brightness),
            home: Scaffold(
              body: WorldComposer(
                controller: controller,
                focusNode: focus,
                onChanged: (_) {},
                onAttach: () {},
                onVoice: () {},
                onSend: () {},
                onFirstCamera: () {},
                busy: false,
                listening: false,
                compact: false,
              ),
            ),
          ),
        );
        void neutral(Color c) {
          if (brightness == Brightness.light) {
            expect(
              c.toARGB32() & 0xFFFFFF,
              isIn([0x202226, 0xFFFFFF]),
              reason: 'Use the reference charcoal and white composer colors.',
            );
          } else {
            final channels = [c.r, c.g, c.b]..sort();
            expect(channels.last - channels.first, lessThan(.01));
          }
        }

        for (final tooltip in ['Send message', 'Snap a shelf']) {
          final button = tester.widget<IconButton>(
            find.byWidgetPredicate(
              (widget) => widget is IconButton && widget.tooltip == tooltip,
            ),
          );
          final background = button.style!.backgroundColor!.resolve({})!;
          final foreground = button.style!.foregroundColor!.resolve({})!;
          if (tooltip == 'Send message') {
            expect(
              background,
              brightness == Brightness.light
                  ? const Color(0xff4257c9)
                  : const Color(0xff8c9cf0),
            );
          } else {
            neutral(background);
          }
          neutral(foreground);
          final luminance = [
            background.computeLuminance(),
            foreground.computeLuminance(),
          ]..sort();
          expect(
            (luminance.last + .05) / (luminance.first + .05),
            greaterThan(4.5),
          );
        }
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(WorldComposer),
            matching: find.byType(DecoratedBox),
          ),
        )) {
          final decoration = box.decoration;
          if (decoration is BoxDecoration && decoration.color != null) {
            neutral(decoration.color!);
            if (brightness == Brightness.light && decoration.border is Border) {
              final edge = (decoration.border! as Border).top;
              expect(edge.color, const Color(0xFFE6E8EC));
              expect(edge.width, greaterThanOrEqualTo(1));
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        focus.dispose();
      },
    );
  }
  for (final reduced in [false, true]) {
    testWidgets(
      'placeholder respects draft, focus and reduced motion $reduced',
      (tester) async {
        final controller = TextEditingController();
        final focus = FocusNode();
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: WorldComposer(
                  controller: controller,
                  focusNode: focus,
                  onChanged: (_) {},
                  onAttach: () {},
                  onVoice: () {},
                  onSend: null,
                  busy: false,
                  listening: false,
                  compact: false,
                ),
              ),
            ),
          ),
        );
        expect(find.text('Describe your inventory…'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 65));
        expect(controller.text, isEmpty);
        expect(
          find.text(
            reduced ? 'Describe your inventory…' : 'Where did I put my drill?',
          ),
          findsOneWidget,
        );
        if (!reduced) {
          final textContext = tester.element(find.byType(SmoothTypingHint));
          final hintStyle = DefaultTextStyle.of(textContext).style;
          expect(hintStyle.fontSize, 14);
          expect(hintStyle.color, const Color(0xFF737780));
          expect(
            tester
                .widget<SmoothTypingHint>(find.byType(SmoothTypingHint))
                .visibleCharacters,
            greaterThan(0),
          );
          final before = tester
              .widget<SmoothTypingHint>(find.byType(SmoothTypingHint))
              .visibleCharacters;
          await tester.pump(const Duration(milliseconds: 16));
          final after = tester
              .widget<SmoothTypingHint>(find.byType(SmoothTypingHint))
              .visibleCharacters;
          expect(after, greaterThan(before));
          // A live device can render several frames during a 16ms pump.
          // The host clock deterministically checks sub-character increments.
          if (tester.binding is AutomatedTestWidgetsFlutterBinding) {
            expect(
              after - before,
              lessThan(1),
              reason:
                  'Reveal advances every frame, not in whole-character jumps',
            );
          }
          expect(find.byType(ShaderMask), findsOneWidget);
        }
        await tester.enterText(find.byType(TextField), 'Keep this draft');
        await tester.pump(const Duration(seconds: 5));
        expect(controller.text, 'Keep this draft');
        controller.clear();
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Describe your inventory…'), findsOneWidget);
        expect(focus.hasFocus, isTrue);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        focus.dispose();
        await tester.pump(const Duration(seconds: 5));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
