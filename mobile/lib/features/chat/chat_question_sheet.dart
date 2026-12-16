import 'chat_design.dart';
import 'package:flutter/material.dart';
import '../../core/chat_question.dart';

/// A reply chooser, never a save/creation confirmation.
Future<String?> showChatQuestion(BuildContext context, ChatQuestion question) =>
    showChatSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ChatQuestionSheet(question: question),
    );

class ChatQuestionSheet extends StatelessWidget {
  const ChatQuestionSheet({super.key, required this.question});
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
    this.inline = false,
    this.showPrompt = false,
  });
  final ChatQuestion question;
  final ValueChanged<String> onReply;
  final bool inline, showPrompt;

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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in widget.question.choices)
              ChatReplyChip(
                choice.label,
                detail: choice.detail,
                onPressed: () => widget.onReply(choice.reply),
              ),
            if (!_writing)
              ChatReplyChip(
                'Write my own answer',
                onPressed: () {
                  if (widget.inline) {
                    widget.onReply('');
                  } else {
                    setState(() => _writing = true);
                  }
                },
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
