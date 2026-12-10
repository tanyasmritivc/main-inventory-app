import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/world/inbox_chat_row.dart';
import 'package:mobile/features/world/world_composer.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final mode in Brightness.values) {
    testWidgets('UIKit chat rows and inline composer in ${mode.name}', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      final row = InboxChatRow(
        id: 'fixture',
        title: 'Photo',
        time: 'Yesterday',
        onTap: () {},
        onDelete: () async {},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: mode),
          home: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  InboxChatRow(
                    primary: true,
                    id: 'fixture-primary',
                    title: 'FindEZ',
                    preview: 'Your first shelf',
                    time: 'Now',
                    onTap: () {},
                    onDelete: () async {},
                  ),
                  row,
                  const Spacer(),
                  WorldComposer(
                    hintOverride: 'Talk to your inventory',
                    controller: controller,
                    focusNode: focus,
                    onChanged: (_) {},
                    onAttach: () {},
                    onVoice: () {},
                    onSend: null,
                    busy: false,
                    listening: false,
                    compact: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UiKitView), findsNWidgets(3));
      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(tester.getSize(find.byType(WorldComposer)).height, lessThan(70));
      final screenshot = await binding.takeScreenshot(
        'home-chats-${mode.name}',
      );
      expect(screenshot, isNotEmpty);
      await tester.enterText(find.byType(CupertinoTextField), 'Find my drill');
      expect(controller.text, 'Find my drill');
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      focus.dispose();
    });
  }
}
