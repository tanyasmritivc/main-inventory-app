import 'package:flutter/material.dart';
import '../../core/chat_question.dart';

/// A reply chooser, never a save/creation confirmation.
Future<String?> showChatQuestion(BuildContext context, ChatQuestion question) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
  });
  final ChatQuestion question;
  final ValueChanged<String> onReply;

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
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.question.prompt,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w400,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 16),
        for (final choice in widget.question.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => widget.onReply(choice.reply),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      if (choice.kind == 'new_space') ...[
                        Icon(
                          Icons.add,
                          size: 18,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              choice.label,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (choice.detail.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                choice.detail,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
          )
        else
          TextButton(
            onPressed: () => setState(() => _writing = true),
            child: const Text(
              'Write my own answer',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400),
            ),
          ),
      ],
    );
  }
}
