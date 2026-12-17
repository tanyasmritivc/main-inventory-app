import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/app_theme.dart';
import 'package:mobile/features/chat/ask_answer_view.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.6]) {
      testWidgets(
        '${brightness.name} inventory table and light Markdown headings at $scale',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.create(brightness),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: AskAnswerView(
                    refined: true,
                    answer:
                        '# Heading one\n\n## Heading two\n\n### Heading three\n\n#### Heading four\n\n##### Heading five\n\n###### Heading six\n\n**Your gears**\n\n| Part | Quantity | Space |\n|---|---:|---|\n| [30T M0.8 gear](findez://part/gear) (Gobilda) | 20 | Fastener DB |\n| 6mm D-bore pinion | 10 | Workshop |',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(Table), findsOneWidget);
          final horizontal = find.ancestor(
            of: find.byType(Table),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
            ),
          );
          expect(horizontal, findsOneWidget);
          final position = tester.state<ScrollableState>(horizontal).position;
          if (scale > 2) expect(position.maxScrollExtent, greaterThan(0));
          if (position.maxScrollExtent > 0) {
            await tester.ensureVisible(horizontal);
            await tester.drag(horizontal, const Offset(-160, 0));
            await tester.pumpAndSettle();
            expect(position.pixels, greaterThan(0));
          }
          final weights = <String, FontWeight?>{};
          final colors = <String, Color?>{};
          void inspect(
            InlineSpan span, [
            FontWeight? inherited,
            Color? inheritedColor,
          ]) {
            final color = span.style?.color ?? inheritedColor;
            final weight = span.style?.fontWeight ?? inherited;
            if (span is TextSpan) {
              if (span.text != null) {
                weights[span.text!.trim()] = weight;
                colors[span.text!.trim()] = color;
              }
              for (final child in span.children ?? <InlineSpan>[]) {
                inspect(child, weight, color);
              }
            }
          }

          for (final text in tester.widgetList<RichText>(
            find.byType(RichText),
          )) {
            inspect(text.text);
          }
          for (final text in tester.widgetList<SelectableText>(
            find.byType(SelectableText),
          )) {
            if (text.textSpan != null) {
              inspect(text.textSpan!, text.style?.fontWeight);
            }
          }
          final linkColor = brightness == Brightness.dark
              ? const Color(0xFFA5B4FC)
              : const Color(0xFF434FA8);
          expect(colors['30T M0.8 gear'], linkColor);
          expect(colors, contains('(Gobilda)'));
          expect(colors['(Gobilda)'], isNot(linkColor));
          for (final label in [
            'Your gears',
            'Heading one',
            'Heading two',
            'Heading three',
            'Heading four',
            'Heading five',
            'Heading six',
          ]) {
            expect(
              weights[label],
              FontWeight.w500,
              reason: '$label must use the app’s medium heading weight',
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
