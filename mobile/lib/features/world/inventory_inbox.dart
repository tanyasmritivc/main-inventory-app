export 'inventory_object.dart';
import 'inventory_object.dart';
import '../../core/api_client.dart' show ConversationSummary;
import 'user_context.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'first_space.dart' show FirstSpaceAction;

Color inventoryBlue(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xff8c9cf0)
    : const Color(0xff4257c9);

class InventoryTitle extends StatelessWidget {
  const InventoryTitle(this.text, {super.key, this.style});
  final TextStyle? style;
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
    style: style ?? Theme.of(context).textTheme.headlineLarge,
  );
}

class InventoryOptions extends StatelessWidget {
  const InventoryOptions({
    super.key,
    required this.onAction,
    this.done = const {},
    this.welcome = false,
    this.stockAction,
  });
  final ValueChanged<FirstSpaceAction> onAction;
  final Set<String> done;
  final bool welcome;
  final Widget? stockAction;
  @override
  Widget build(BuildContext context) {
    final user = UserContext.of(context);
    final order = user.importFirst
        ? [
            FirstSpaceAction.spreadsheet,
            FirstSpaceAction.extract,
            FirstSpaceAction.chat,
          ]
        : [
            FirstSpaceAction.extract,
            FirstSpaceAction.chat,
            FirstSpaceAction.spreadsheet,
          ];
    final tiles = <Widget>[
      for (final (index, action) in order.indexed) ...[
        if (welcome || !done.contains(action.name))
          Builder(
            builder: (context) {
              final (asset, title, subtitle) = switch (action) {
                FirstSpaceAction.extract => (
                  'camera',
                  'Snap a shelf',
                  "One photo, I'll list everything",
                ),
                FirstSpaceAction.spreadsheet => (
                  'sheets',
                  user.importTitle,
                  user.importHint,
                ),
                FirstSpaceAction.chat => (
                  'bubble',
                  welcome ? 'Just tell me' : 'Tell FindEZ what you have',
                  user.example,
                ),
              };
              return ListTile(
                leading: InventoryObject(asset, 44),
                title: Text(title),
                subtitle: Text(subtitle),
                trailing: welcome
                    ? const Icon(Icons.chevron_right)
                    : Text(
                        done.contains(action.name) ? 'Done' : '•',
                        style: TextStyle(
                          color: inventoryBlue(context),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                onTap: () => onAction(action),
              );
            },
          ),
        if (index == 0 && stockAction != null) stockAction!,
      ],
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: welcome ? tiles : tiles.take(2).toList()),
    );
  }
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
    required this.hasStock,
    required this.otherChats,
    required this.onOpenThread,
    required this.onStockAction,
    required this.canEditStock,
  });
  final ValueChanged<StockSuggestion> onStockAction;
  final bool canEditStock;
  final String organization;
  final int? items, spaces;
  final bool? hasStock;
  final List<ConversationSummary> otherChats;
  final ValueChanged<String> onOpenThread;
  final Set<String> done;
  final ValueChanged<FirstSpaceAction> onAction;
  final VoidCallback onChat, onHistory, onOverview;
  final Future<void> Function() onRefresh;
  final String? lastMessage, error;
  final DateTime? lastTime;
  @override
  Widget build(BuildContext context) {
    final time = lastTime;
    final setupCount = FirstSpaceAction.values
        .where((a) => done.contains(a.name))
        .length;
    final suggestion = UserContext.of(
      context,
    ).stockSuggestion(canEdit: canEditStock);
    final hasSuggestion = suggestion != null && !done.contains(suggestion.name);
    final theme = Theme.of(context);
    return ListTileTheme.merge(
      titleTextStyle: theme.textTheme.bodyMedium,
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      leadingAndTrailingTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      horizontalTitleGap: 10,
      minVerticalPadding: 6,
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 76,
            16,
            MediaQuery.paddingOf(context).bottom + 112,
          ),
          children: [
            if (error != null)
              ListTile(
                title: Text(error!),
                trailing: TextButton(
                  onPressed: onRefresh,
                  child: const Text('Retry'),
                ),
              ),
            _InventorySummary(
              organization: organization,
              items: items,
              spaces: spaces,
              empty: hasStock == false,
              setupCount: setupCount,
              onTap: hasStock == false ? onChat : onOverview,
            ),
            if (setupCount < 3 || hasSuggestion) ...[
              const _Heading('Suggested by FindEZ'),
              InventoryOptions(
                onAction: onAction,
                done: done,
                stockAction: hasSuggestion
                    ? ListTile(
                        leading: InventoryObject(suggestion.artwork, 44),
                        title: Text(suggestion.title),
                        subtitle: Text(suggestion.detail),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => onStockAction(suggestion),
                      )
                    : null,
              ),
            ],
            const _Heading('Chats'),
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
                  ? null
                  : Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatShortDate(time.toLocal()),
                    ),
              onTap: onChat,
            ),
            for (final chat in otherChats)
              ListTile(
                key: ValueKey('inbox-thread-${chat.id}'),
                leading: const ColorFiltered(
                  colorFilter: ColorFilter.matrix(<double>[
                    .2126,
                    .7152,
                    .0722,
                    0,
                    0,
                    .2126,
                    .7152,
                    .0722,
                    0,
                    0,
                    .2126,
                    .7152,
                    .0722,
                    0,
                    0,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: InventoryObject('avatar', 48),
                ),
                title: Text(
                  chat.title.isEmpty ? 'Conversation' : chat.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatShortDate(chat.updatedAt.toLocal()),
                ),
                onTap: () => onOpenThread(chat.id),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (hasStock == true)
                  TextButton(
                    onPressed: onOverview,
                    child: const Text('My inventory'),
                  ),
                TextButton(
                  onPressed: onHistory,
                  child: const Text('Chat history'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InventorySummary extends StatelessWidget {
  const _InventorySummary({
    required this.organization,
    required this.items,
    required this.spaces,
    required this.empty,
    required this.setupCount,
    required this.onTap,
  });
  final String organization;
  final int? items, spaces;
  final bool empty;
  final int setupCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final numbers = MaterialLocalizations.of(context);
    final count = items;
    final locations = spaces;
    final title = empty
        ? "Let's fill your inventory"
        : count == null
        ? 'Your inventory'
        : '${numbers.formatDecimal(count)} ${count == 1 ? "item" : "items"}';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(organization, style: text.bodyMedium),
                    const SizedBox(height: 6),
                    InventoryTitle(title, style: text.titleLarge),
                    if (locations != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${numbers.formatDecimal(locations)} ${locations == 1 ? "space" : "spaces"} so far',
                        style: text.bodyMedium,
                      ),
                    ],
                    if (setupCount < FirstSpaceAction.values.length) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: setupCount / FirstSpaceAction.values.length,
                        color: inventoryBlue(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$setupCount of ${FirstSpaceAction.values.length} done',
                        style: text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InventoryObject(
                'bin',
                MediaQuery.textScalerOf(context).scale(16) > 24 ? 48 : 76,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class InventoryWelcome extends StatefulWidget {
  const InventoryWelcome({
    super.key,
    required this.name,
    required this.onSamples,
    required this.organization,
    required this.onAction,
  });
  final String name, organization;
  final VoidCallback? onSamples;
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
      "I'll keep track of your ${UserContext.of(context).noun} in ${widget.organization}, so you can just ask.",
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
          else if (i == 4 && widget.onSamples != null)
            TextButton(
              onPressed: widget.onSamples,
              child: const Text('Just looking? Try sample stuff'),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  lines[i],
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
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
