import 'package:mobile/core/ui/app_colors.dart';
export 'inventory_object.dart';
import 'inventory_object.dart';
import 'inbox_chat_row.dart';
import '../chat/chat_history_sheet.dart' show historyTime;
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
    this.activity = const [],
    this.canAdd = true,
    this.allowSetup = true,
    this.limit = 2,
  });
  final ValueChanged<FirstSpaceAction> onAction;
  final Set<String> done;
  final bool welcome;
  final int limit;
  final List<Widget> activity;
  final bool allowSetup;
  final bool canAdd;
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
    if (!user.importFirst && user.answers['main_need'] == 'shared') {
      order.remove(FirstSpaceAction.chat);
      order.insert(0, FirstSpaceAction.chat);
    }
    final tiles = <Widget>[
      ...activity,
      if (welcome || (activity.isEmpty && allowSetup))
        for (final action in order) ...[
          if ((canAdd || action == FirstSpaceAction.chat) &&
              (welcome || !done.contains(action.name)))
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
                    user.hasStock || !canAdd
                        ? 'Ask FindEZ'
                        : welcome
                        ? 'Just tell me'
                        : 'Tell FindEZ what you have',
                    user.example,
                  ),
                };
                if (!welcome) {
                  return _SuggestionRow(
                    asset: asset,
                    title: title,
                    detail: subtitle,
                    onTap: () => onAction(action),
                  );
                }
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  horizontalTitleGap: 16,
                  leading: InventoryObject(asset, 44),
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onAction(action),
                );
              },
            ),
        ],
    ];
    if (!welcome) {
      if (tiles.isEmpty) return const SizedBox.shrink();
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 3),
            child: Semantics(
              header: true,
              child: Text(
                'Suggested',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          ...tiles.take(limit),
        ],
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(children: tiles.take(2).toList()),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.asset,
    required this.title,
    required this.detail,
    required this.onTap,
    this.onHide,
  });
  final String asset, title, detail;
  final VoidCallback onTap;
  final VoidCallback? onHide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              switch (asset) {
                'camera' => Icons.camera_alt_outlined,
                'sheets' => Icons.table_chart_outlined,
                'bin' => Icons.inventory_2_outlined,
                'search' => Icons.search,
                _ => Icons.chat_bubble_outline,
              },
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onHide != null)
              PopupMenuButton<String>(
                tooltip: 'Suggestion options',
                onSelected: (_) => onHide!(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'hide',
                    child: Text('Show less like this'),
                  ),
                ],
              )
            else
              Icon(
                Icons.chevron_right,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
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
    this.controller,
    this.primaryChat,
    this.onDeleteChat,
    this.lastMessage,
    this.lastTime,
    this.error,
    required this.hasStock,
    required this.otherChats,
    required this.onOpenThread,
    required this.onStockAction,
    this.recentSpace,
    this.onRecentSpace,
    this.onReviewDraft,
    this.stockAttention,
    this.hiddenGoal,
    this.nextTitle,
    this.nextPrompt,
    this.onAskNext,
    this.onHideGoal,
    required this.canEditStock,
  });
  final ({String space, VoidCallback open})? stockAttention;
  final ScrollController? controller;
  final ConversationSummary? primaryChat;
  final Future<void> Function(ConversationSummary)? onDeleteChat;
  final ValueChanged<StockSuggestion> onStockAction;
  final bool canEditStock;
  final String? recentSpace, hiddenGoal, nextTitle, nextPrompt;
  final ValueChanged<String>? onAskNext;
  final VoidCallback? onHideGoal;
  final VoidCallback? onRecentSpace, onReviewDraft;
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
    final theme = Theme.of(context);
    final secondaryStyle = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final linkStyle = TextButton.styleFrom(
      foregroundColor: secondaryStyle.color,
      textStyle: secondaryStyle,
      minimumSize: const Size(44, 44),
    );
    final suggestion = UserContext.of(
      context,
    ).stockSuggestion(canEdit: canEditStock);
    final goal = UserContext.of(context).answers['main_need'] ?? 'setup';
    final hasSuggestion = hiddenGoal != goal && suggestion != null;
    final hasNext =
        hiddenGoal != goal &&
        nextTitle != null &&
        nextPrompt != null &&
        onAskNext != null;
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
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 78,
            bottom: MediaQuery.paddingOf(context).bottom + 112,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    onTap: onOverview,
                  ),
                  InventoryOptions(
                    limit: hasStock == true ? 2 : 1,
                    allowSetup: hasStock == false,
                    onAction: onAction,
                    done: done,
                    canAdd: canEditStock,
                    activity: [
                      if (onReviewDraft != null)
                        _SuggestionRow(
                          asset: 'camera',
                          title: 'Review your draft',
                          detail: 'Choose which items to save',
                          onTap: onReviewDraft!,
                        ),
                      if (recentSpace != null && onRecentSpace != null)
                        _SuggestionRow(
                          asset: 'sheets',
                          title: 'View imported items',
                          detail: recentSpace!,
                          onTap: onRecentSpace!,
                        ),
                      if (stockAttention != null)
                        _SuggestionRow(
                          asset: 'bin',
                          title: 'Review low stock',
                          detail: stockAttention!.space,
                          onTap: stockAttention!.open,
                        )
                      else if (hasNext)
                        _SuggestionRow(
                          asset: 'bubble',
                          title: nextTitle!,
                          detail: nextPrompt!,
                          onHide: onHideGoal,
                          onTap: () => onAskNext!(nextPrompt!),
                        )
                      else if (hasSuggestion)
                        _SuggestionRow(
                          asset: suggestion.artwork,
                          title: suggestion.title,
                          detail: suggestion.detail,
                          onHide: onHideGoal,
                          onTap: () => onStockAction(suggestion),
                        )
                      else if (hasStock == true)
                        _SuggestionRow(
                          asset: 'search',
                          title: 'Find an item',
                          detail: UserContext.of(context).example,
                          onTap: () => onAction(FirstSpaceAction.chat),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Recent conversations',
                            style: secondaryStyle,
                          ),
                        ),
                      ),
                      TextButton(
                        style: linkStyle,
                        onPressed: onHistory,
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  InboxChatRow(
                    primary: true,
                    id: primaryChat?.id,
                    title: 'FindEZ',
                    preview:
                        lastMessage?.replaceAll('**', '').trim() ??
                        'Talk to your inventory',
                    time: lastTime == null ? '' : historyTime(lastTime!),
                    onTap: onChat,
                    onDelete: primaryChat == null || onDeleteChat == null
                        ? null
                        : () => onDeleteChat!(primaryChat!),
                  ),
                  for (final chat in otherChats)
                    InboxChatRow(
                      key: ValueKey(chat.id),
                      id: chat.id,
                      title: chat.title.isEmpty ? 'Conversation' : chat.title,
                      time: historyTime(chat.updatedAt),
                      onTap: () => onOpenThread(chat.id),
                      onDelete: onDeleteChat == null
                          ? null
                          : () => onDeleteChat!(chat),
                    ),
                ],
              ),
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
    required this.onTap,
  });
  final String organization;
  final int? items, spaces;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final numbers = MaterialLocalizations.of(context);
    final count = items;
    final locations = spaces;
    final counts = [
      if (count != null)
        '${numbers.formatDecimal(count)} ${count == 1 ? "item" : "items"}',
      if (locations != null)
        '${numbers.formatDecimal(locations)} ${locations == 1 ? "space" : "spaces"}',
    ];
    return Semantics(
      button: true,
      hint: 'Open inventory overview',
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(organization, style: text.titleLarge),
                  ),
                  if (counts.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        counts.join(' · '),
                        style: text.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }
}

class InventoryWelcome extends StatefulWidget {
  const InventoryWelcome({
    super.key,
    this.gettingStarted = true,
    this.canAdd = true,
    this.onBrowse,
    this.onAsk,
    this.count,
    this.animate = true,
    required this.name,
    required this.onSamples,
    required this.organization,
    required this.onAction,
  });
  final bool gettingStarted, animate, canAdd;
  final int? count;
  final VoidCallback? onBrowse;
  final ValueChanged<String>? onAsk;
  final String name, organization;
  final VoidCallback? onSamples;
  final ValueChanged<FirstSpaceAction> onAction;
  @override
  State<InventoryWelcome> createState() => _InventoryWelcomeState();
}

class _InventoryWelcomeState extends State<InventoryWelcome> {
  int visible = 0;
  Timer? timer;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      timer?.cancel();
      visible = 3;
    } else if (!TickerMode.valuesOf(context).enabled) {
      timer?.cancel();
      timer = null;
    } else if (timer == null && visible < 3) {
      timer = Timer.periodic(const Duration(milliseconds: 750), (t) {
        setState(() => visible++);
        if (visible >= 3) t.cancel();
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
    final user = UserContext.of(context);
    final count = widget.count;
    final lines = [
      "${first.isEmpty ? 'Hey' : 'Hey $first'}, I'm FindEZ.",
      user.hasStock && count != null
          ? '${widget.organization} has $count ${count == 1 ? "item" : "items"}. ${user.example}'
          : !widget.canAdd && !user.hasStock
          ? 'You can ask about items shared with you in ${widget.organization}.'
          : user.welcomeDetail,
    ];
    final limit = widget.gettingStarted ? 3 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visible && i < limit; i++)
          TweenAnimationBuilder<double>(
            key: ValueKey(i),
            duration: !widget.animate || MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            tween: Tween(begin: 0, end: 1),
            curve: Curves.easeOutCubic,
            builder: (_, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - value)),
                child: child,
              ),
            ),
            child: i == 2
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (user.hasStock && widget.onAsk != null)
                        TextButton(
                          onPressed: () => widget.onAsk!(user.example),
                          child: const Text('Ask FindEZ'),
                        ),
                      if (user.hasStock || !widget.canAdd)
                        OutlinedButton.icon(
                          onPressed: widget.onBrowse,
                          icon: const Icon(Icons.grid_view),
                          label: const Text('Browse Spaces'),
                        )
                      else
                        InventoryOptions(
                          onAction: widget.onAction,
                          welcome: true,
                        ),
                      if (!user.hasStock &&
                          widget.onSamples != null &&
                          const {
                            null,
                            'setup',
                          }.contains(user.answers['main_need']))
                        TextButton(
                          onPressed: widget.onSamples,
                          child: const Text('Just looking? Try sample stuff'),
                        ),
                    ],
                  )
                : Card(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.assistantBubble
                        : null,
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
          ),
        if (visible < limit)
          Semantics(
            label: 'FindEZ is typing',
            child: Text('•••', style: TextStyle(color: inventoryBlue(context))),
          ),
      ],
    );
  }
}
