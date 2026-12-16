import 'chat_design.dart';
import 'package:flutter/material.dart';
import '../../core/chat_question.dart';

/// A reply chooser, never a save/creation confirmation.
Future<String?> showChatQuestion(
  BuildContext context,
  ChatQuestion question, {
  VoidCallback? onBrowseSpaces,
}) => showChatSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) =>
      ChatQuestionSheet(question: question, onBrowseSpaces: onBrowseSpaces),
);

class ChatQuestionSheet extends StatelessWidget {
  const ChatQuestionSheet({
    super.key,
    required this.question,
    this.onBrowseSpaces,
  });
  final VoidCallback? onBrowseSpaces;
  final ChatQuestion question;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: ChatQuestionOptions(
            question: question,
            onBrowseSpaces: onBrowseSpaces == null
                ? null
                : () {
                    onBrowseSpaces!();
                    Navigator.pop(context);
                  },
            onReply: (reply) {
              if (ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context, reply);
              }
            },
          ),
        ),
      ),
    );
  }
}

class ChatQuestionOptions extends StatefulWidget {
  const ChatQuestionOptions({
    super.key,
    required this.question,
    required this.onReply,
    this.onBrowseSpaces,
    this.inline = false,
    this.showPrompt = false,
  });
  final ChatQuestion question;
  final ValueChanged<String> onReply;
  final bool inline, showPrompt;
  final VoidCallback? onBrowseSpaces;

  @override
  State<ChatQuestionOptions> createState() => _ChatQuestionOptionsState();
}

class _ChatQuestionOptionsState extends State<ChatQuestionOptions> {
  final _answer = TextEditingController();
  bool _writing = false;
  void _send() {
    final text = _answer.text.trim();
    if (text.isNotEmpty) widget.onReply(text);
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.inline || widget.showPrompt) ...[
          Text(
            widget.question.prompt,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
        ],
        if (widget.question.offersSpaces)
          Material(
            color: ChatPalette.of(context).inner,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, choice)
                    in widget.question.choices.indexed) ...[
                  if (index > 0) const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: Icon(switch (choice.kind) {
                      'new_space' => Icons.create_new_folder_outlined,
                      'existing_space' => Icons.folder_outlined,
                      _ => Icons.chat_bubble_outline,
                    }),
                    title: Text(choice.label),
                    subtitle: switch (choice.kind == 'new_space'
                        ? 'New Space'
                        : spaceChoiceDetail(choice.detail, choice.label)) {
                      null => null,
                      final detail => Text(detail),
                    },
                    onTap: () => widget.onReply(choice.reply),
                  ),
                ],
              ],
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final choice in widget.question.choices)
                ChatReplyChip(
                  choice.label,
                  detail: spaceChoiceDetail(choice.detail, choice.label),
                  onPressed: () => widget.onReply(choice.reply),
                ),
            ],
          ),
        Wrap(
          spacing: 8,
          children: [
            if (widget.onBrowseSpaces != null)
              TextButton(
                onPressed: widget.onBrowseSpaces,
                child: const Text('Browse all Spaces'),
              ),
            if (!_writing)
              TextButton(
                onPressed: () {
                  if (widget.inline) {
                    widget.onReply('');
                  } else {
                    setState(() => _writing = true);
                  }
                },
                child: const Text('Write my own answer'),
              ),
          ],
        ),
        if (_writing)
          TextField(
            controller: _answer,
            autofocus: true,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              labelText: 'Your answer',
              suffixIcon: IconButton(
                tooltip: 'Send answer',
                icon: const Icon(Icons.arrow_upward),
                onPressed: _send,
              ),
            ),
          ),
      ],
    );
  }
}
