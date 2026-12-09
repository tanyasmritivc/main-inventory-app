import 'dart:async';

import 'package:flutter/material.dart';

import 'first_space.dart' show FirstSpaceAction;

Color inventoryBlue(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xff8c9cf0)
    : const Color(0xff4257c9);

class InventoryObject extends StatelessWidget {
  const InventoryObject(this.name, this.size, {super.key});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mode = Theme.of(context).brightness.name;
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    final suffix = still ? '_still.png' : '.webp';
    return ExcludeSemantics(
      child: Image.asset(
        'assets/inventory/${name}_$mode$suffix',
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}

class InventoryTitle extends StatelessWidget {
  const InventoryTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      children: [
        TextSpan(
          text: '.',
          style: TextStyle(color: inventoryBlue(context)),
        ),
      ],
    ),
    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -1,
      height: 1.05,
    ),
  );
}

class InventoryOptions extends StatelessWidget {
  const InventoryOptions({
    super.key,
    required this.onAction,
    this.done = const {},
    this.welcome = false,
  });
  final ValueChanged<FirstSpaceAction> onAction;
  final Set<String> done;
  final bool welcome;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (action, asset, title, subtitle) in [
          (
            FirstSpaceAction.extract,
            'camera',
            'Snap a shelf',
            "One photo, I'll list everything",
          ),
          (
            FirstSpaceAction.spreadsheet,
            'sheets',
            'Import a sheet',
            'Excel, Google Sheets or CSV',
          ),
          (
            FirstSpaceAction.chat,
            'bubble',
            welcome ? 'Just tell me' : 'Tell FindEZ what you have',
            'We got 200 M3 screws',
          ),
        ])
          ListTile(
            leading: InventoryObject(asset, 44),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: welcome
                ? const Icon(Icons.chevron_right)
                : Text(
                    done.contains(action.name) ? 'Done' : '•',
                    style: TextStyle(
                      color: inventoryBlue(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
            onTap: () => onAction(action),
          ),
      ],
    ),
  );
}

class InventoryInbox extends StatelessWidget {
  const InventoryInbox({
    super.key,
    required this.organization,
    required this.items,
    required this.spaces,
    required this.done,
    required this.onAction,
    required this.onChat,
    required this.onHistory,
    required this.onOverview,
    required this.onRefresh,
    this.lastMessage,
    this.lastTime,
    this.error,
    this.low,
  });
  final String organization;
  final int? items, spaces, low;
  final Set<String> done;
  final ValueChanged<FirstSpaceAction> onAction;
  final VoidCallback onChat, onHistory, onOverview;
  final Future<void> Function() onRefresh;
  final String? lastMessage, error;
  final DateTime? lastTime;
  @override
  Widget build(BuildContext context) {
    final time = lastTime;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (error != null)
            ListTile(
              title: Text(error!),
              trailing: TextButton(
                onPressed: onRefresh,
                child: const Text('Retry'),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(organization),
                        const SizedBox(height: 10),
                        InventoryTitle(
                          items == 0
                              ? "Let's fill your inventory"
                              : items == null
                              ? 'Your inventory'
                              : '$items ${items == 1 ? "item" : "items"}',
                        ),
                        if (spaces != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              '$spaces ${spaces == 1 ? "space" : "spaces"} so far',
                            ),
                          ),
                        if (done.length < 3) ...[
                          LinearProgressIndicator(
                            value: done.length / 3,
                            color: inventoryBlue(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: 6),
                          Text('${done.length} of 3 done'),
                        ] else if (low != null)
                          Text('$low running low'),
                      ],
                    ),
                  ),
                  const InventoryObject('bin', 92),
                ],
              ),
            ),
          ),
          const _Heading('Suggested by FindEZ'),
          InventoryOptions(onAction: onAction, done: done),
          const _Heading('Chats'),
          Card(
            child: Column(
              children: [
                ListTile(
                  key: const ValueKey('open-inbox-chat'),
                  leading: const InventoryObject('avatar', 48),
                  title: const Text('FindEZ'),
                  subtitle: Text(
                    lastMessage ?? 'Talk to your inventory',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: time == null
                      ? const Icon(Icons.chevron_right)
                      : Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatShortDate(time.toLocal()),
                        ),
                  onTap: onChat,
                ),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Chat history'),
                  onTap: onHistory,
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: const Text('Inventory overview'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOverview,
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class InventoryWelcome extends StatefulWidget {
  const InventoryWelcome({
    super.key,
    required this.name,
    required this.organization,
    required this.onAction,
  });
  final String name, organization;
  final ValueChanged<FirstSpaceAction> onAction;
  @override
  State<InventoryWelcome> createState() => _InventoryWelcomeState();
}

class _InventoryWelcomeState extends State<InventoryWelcome> {
  int visible = 1;
  Timer? timer;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      timer?.cancel();
      visible = 5;
    } else if (timer == null && visible < 5) {
      timer = Timer.periodic(const Duration(milliseconds: 620), (t) {
        setState(() => visible++);
        if (visible >= 5) t.cancel();
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.name.trim().split(RegExp(r'\s+')).first;
    final lines = [
      "${first.isEmpty ? 'Hey' : 'Hey $first'}, I'm FindEZ.",
      "I'll keep track of everything in ${widget.organization}, so you can just ask.",
      "Your inventory is empty right now. Let's fix that. Pick whatever's easiest:",
      '',
      "Or just tell me what's on your shelves. I'll sort it out.",
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visible; i++)
          if (i == 3)
            InventoryOptions(onAction: widget.onAction, welcome: true)
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  lines[i],
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        if (visible < 5)
          Semantics(
            label: 'FindEZ is typing',
            child: Text('•••', style: TextStyle(color: inventoryBlue(context))),
          ),
      ],
    );
  }
}
