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
    this.stockAction,
    this.canAdd = true,
    this.recentAction,
  });
  final ValueChanged<FirstSpaceAction> onAction;
  final Set<String> done;
  final bool welcome;
  final Widget? stockAction, recentAction;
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
      if (recentAction != null) recentAction!,
      if (stockAction != null) stockAction!,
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
    this.directional = false,
    this.onHide,
  });
  final String asset, title, detail;
  final VoidCallback onTap;
  final bool directional;
  final VoidCallback? onHide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            InventoryObject(asset, 40),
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
            else if (directional)
              const Icon(Icons.chevron_right, size: 16)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: inventoryBlue(context),
                ),
                child: const SizedBox.square(dimension: 3),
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
    this.hiddenGoal,
    this.nextTitle,
    this.nextPrompt,
    this.onAskNext,
    this.onHideGoal,
    required this.canEditStock,
  });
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
    final setupCount = FirstSpaceAction.values
        .where((a) => done.contains(a.name))
        .length;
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
              padding: const EdgeInsets.symmetric(horizontal: 10),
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
                    empty: hasStock == false,
                    setupCount: setupCount,
                    onTap: hasStock == false ? onChat : onOverview,
                  ),
                  if (onReviewDraft != null ||
                      recentSpace != null ||
                      hasNext ||
                      hasSuggestion ||
                      (canEditStock
                          ? setupCount < 3
                          : !done.contains("chat"))) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
                      child: Semantics(
                        header: true,
                        child: Text('Suggested', style: secondaryStyle),
                      ),
                    ),
                    InventoryOptions(
                      onAction: onAction,
                      done: done,
                      canAdd: canEditStock,
                      recentAction: onReviewDraft != null
                          ? _SuggestionRow(
                              asset: 'camera',
                              title: 'Review your draft',
                              detail: 'Choose which items to save',
                              onTap: onReviewDraft!,
                              directional: true,
                            )
                          : recentSpace == null
                          ? null
                          : _SuggestionRow(
                              asset: 'sheets',
                              title: 'View imported items',
                              detail: recentSpace!,
                              directional: true,
                              onTap: onRecentSpace!,
                            ),
                      stockAction: hasNext
                          ? _SuggestionRow(
                              asset: 'bubble',
                              title: nextTitle!,
                              detail: nextPrompt!,
                              directional: true,
                              onHide: onHideGoal,
                              onTap: () => onAskNext!(nextPrompt!),
                            )
                          : hasSuggestion
                          ? _SuggestionRow(
                              onHide: onHideGoal,
                              asset: suggestion.artwork,
                              title: suggestion.title,
                              detail: suggestion.detail,
                              directional: true,
                              onTap: () => onStockAction(suggestion),
                            )
                          : null,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 16, 4),
              child: Column(
                children: [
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  if (hasStock == true)
                    TextButton(
                      style: linkStyle,
                      onPressed: onOverview,
                      child: const Text('My inventory'),
                    ),
                  TextButton(
                    style: linkStyle,
                    onPressed: onHistory,
                    child: const Text('Chat history'),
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
      margin: EdgeInsets.zero,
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
                    Text(
                      organization,
                      style: text.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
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
                        '$setupCount of ${FirstSpaceAction.values.length} ways tried · Photo, sheet, chat',
                        style: text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InventoryObject(
                'bin',
                MediaQuery.textScalerOf(context).scale(16) > 24 ? 68 : 100,
              ),
            ],
          ),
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
