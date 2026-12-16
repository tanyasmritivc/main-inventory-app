import '../chat/chat_design.dart';
import '../chat/chat_progress.dart';
import 'package:mobile/core/ui/app_colors.dart';
export 'inventory_object.dart';
import 'inventory_object.dart';
import 'inbox_chat_row.dart';
import 'home_petal.dart';
import '../../core/api_client.dart' show ConversationSummary;
import 'user_context.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'first_space.dart' show FirstSpaceAction;

Color inventoryBlue(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xff8c9cf0)
    : const Color(0xff4257c9);

TextStyle? _inboxHeading(TextTheme text, {double? fontSize}) => text
    .headlineSmall
    ?.copyWith(fontWeight: FontWeight.w400, fontSize: fontSize);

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

String _inboxDate(BuildContext context, DateTime value) {
  final date = value.toLocal();
  final now = DateTime.now();
  if (DateUtils.isSameDay(now, date)) return 'Today';
  return MaterialLocalizations.of(context).formatShortMonthDay(date);
}

class InventoryOptions extends StatelessWidget {
  const InventoryOptions({
    super.key,
    required this.onAction,
    this.done = const {},
    this.welcome = false,
    this.sampleOffer,
    this.stockAction,
    this.showShelfShortcut = false,
    this.canAdd = true,
    this.recentAction,
  });
  final ValueChanged<FirstSpaceAction> onAction;
  final Set<String> done;
  final bool welcome;
  final Widget? sampleOffer;
  final Widget? stockAction, recentAction;
  final bool canAdd, showShelfShortcut;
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
      if (!showShelfShortcut && stockAction != null) stockAction!,
      for (final action
          in showShelfShortcut ? [FirstSpaceAction.extract] : order) ...[
        if ((canAdd || action == FirstSpaceAction.chat) &&
            (welcome || showShelfShortcut || !done.contains(action.name)))
          Builder(
            builder: (context) {
              final (icon, title, subtitle) = switch (action) {
                FirstSpaceAction.extract => (
                  Icons.photo_camera_outlined,
                  'Snap a shelf',
                  "One photo, I'll list everything",
                ),
                FirstSpaceAction.spreadsheet => (
                  Icons.table_chart_outlined,
                  user.importTitle,
                  user.importHint,
                ),
                FirstSpaceAction.chat => (
                  Icons.chat_bubble_outline,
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
                  art: switch (action) {
                    FirstSpaceAction.extract => HomePetalArt.camera,
                    FirstSpaceAction.spreadsheet => HomePetalArt.sheet,
                    FirstSpaceAction.chat => HomePetalArt.chat,
                  },
                  title: title,
                  detail: action == FirstSpaceAction.extract
                      ? 'Suggested by FindEZ'
                      : subtitle,
                  date: MaterialLocalizations.of(
                    context,
                  ).formatShortMonthDay(DateTime.now()),
                  onTap: () => onAction(action),
                );
              }
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                horizontalTitleGap: 16,
                leading: ChatTile(icon),
                title: Text(title),
                subtitle: Text(
                  action == FirstSpaceAction.chat ? '“$subtitle”' : subtitle,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onAction(action),
              );
            },
          ),
      ],
    ];
    if (welcome) {
      return ChatCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Get started', style: Theme.of(context).textTheme.titleMedium),
            for (final (i, tile) in tiles.indexed) ...[
              if (i > 0) const Divider(height: 1),
              tile,
            ],
            if (sampleOffer != null) ...[
              const Divider(height: 1),
              sampleOffer!,
            ],
          ],
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: welcome ? Clip.antiAlias : Clip.none,
      shape: welcome
          ? null
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(
        children: [
          for (final (i, tile) in tiles.take(2).indexed)
            if (welcome) tile else SuggestedPetalOrder(index: i, child: tile),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.art,
    required this.title,
    required this.detail,
    required this.onTap,
    this.highlight = false,
    this.date,
    this.onHide,
  });
  final HomePetalArt art;
  final String title, detail;
  final VoidCallback onTap;
  final bool highlight;
  final String? date;
  final VoidCallback? onHide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        child: Row(
          children: [
            HomePetal(art, slot: largeText ? 40 : 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: _inboxHeading(
                        theme.textTheme,
                        fontSize: theme.textTheme.titleMedium?.fontSize,
                      ),
                    ),
                  ),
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
            else if (!largeText && (date != null || highlight))
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (date != null)
                    Text(
                      date!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (highlight)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: inventoryBlue(context),
                        ),
                        child: const SizedBox.square(dimension: 7),
                      ),
                    ),
                ],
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
    required this.onOverview,
    required this.onRefresh,
    this.controller,
    this.primaryChat,
    this.onDeleteChat,
    this.error,
    required this.hasStock,
    required this.otherChats,
    required this.onOpenThread,
    required this.onStockAction,
    this.recentSpace,
    this.onRecentSpace,
    this.onReviewDraft,
    this.draftCount,
    this.draftTime,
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
  final int? draftCount;
  final DateTime? draftTime;
  final String organization;
  final int? items, spaces;
  final bool? hasStock;
  final List<ConversationSummary> otherChats;
  final ValueChanged<String> onOpenThread;
  final Set<String> done;
  final ValueChanged<FirstSpaceAction> onAction;
  final VoidCallback onChat, onOverview;
  final Future<void> Function() onRefresh;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryStyle = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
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
    final showSuggestions =
        onReviewDraft != null ||
        recentSpace != null ||
        hasNext ||
        hasSuggestion ||
        (canEditStock ? setupCount < 3 : !done.contains("chat"));
    final baseActions = FirstSpaceAction.values
        .where(
          (a) =>
              (canEditStock || a == FirstSpaceAction.chat) &&
              !done.contains(a.name),
        )
        .length;
    final suggestionCount = !showSuggestions
        ? 0
        : canEditStock && onReviewDraft != null
        ? 2
        : ((onReviewDraft != null || recentSpace != null ? 1 : 0) +
                  (hasNext || hasSuggestion ? 1 : 0) +
                  baseActions)
              .clamp(0, 2);
    return HomePetalIntro(
      child: ColoredBox(
        color: theme.brightness == Brightness.dark
            ? const Color(0xff0d0d10)
            : const Color(0xfff2f2f5),
        child: ListTileTheme.merge(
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
                top: MediaQuery.paddingOf(context).top + 70,
                bottom: MediaQuery.paddingOf(context).bottom + 112,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 4,
                          bottom: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: showSuggestions
                                  ? Semantics(
                                      header: true,
                                      child: Text(
                                        'Suggested',
                                        style: secondaryStyle,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            TextButton(
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                useSafeArea: true,
                                isScrollControlled: true,
                                showDragHandle: true,
                                builder: (sheet) => SingleChildScrollView(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    20,
                                  ),
                                  child: _InventorySummary(
                                    organization: organization,
                                    items: items,
                                    spaces: spaces,
                                    empty: hasStock == false,
                                    onTap: () {
                                      Navigator.pop(sheet);
                                      if (hasStock == false) {
                                        onChat();
                                      } else {
                                        onOverview();
                                      }
                                    },
                                  ),
                                ),
                              ),
                              child: Text(
                                'Overview',
                                style: secondaryStyle.copyWith(
                                  color: AppColors.link(theme.brightness),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showSuggestions) ...[
                        InventoryOptions(
                          onAction: onAction,
                          showShelfShortcut:
                              canEditStock && onReviewDraft != null,
                          done: done,
                          canAdd: canEditStock,
                          recentAction: onReviewDraft != null
                              ? _SuggestionRow(
                                  art: HomePetalArt.mark,
                                  title: 'Review your draft',
                                  detail: draftCount == null
                                      ? 'Choose which items to save'
                                      : '$draftCount ${draftCount == 1 ? "item" : "items"} to save',
                                  date: draftTime == null
                                      ? null
                                      : _inboxDate(context, draftTime!),
                                  highlight: true,
                                  onTap: onReviewDraft!,
                                )
                              : recentSpace == null
                              ? null
                              : _SuggestionRow(
                                  art: HomePetalArt.mark,
                                  title: 'View imported items',
                                  detail: recentSpace!,
                                  onTap: onRecentSpace!,
                                ),
                          stockAction: hasNext
                              ? _SuggestionRow(
                                  art: HomePetalArt.chat,
                                  title: nextTitle!,
                                  detail: nextPrompt!,
                                  onHide: onHideGoal,
                                  onTap: () => onAskNext!(nextPrompt!),
                                )
                              : hasSuggestion
                              ? _SuggestionRow(
                                  onHide: onHideGoal,
                                  art:
                                      suggestion == StockSuggestion.beforeBuying
                                      ? HomePetalArt.chat
                                      : HomePetalArt.mark,
                                  title: suggestion.title,
                                  detail: suggestion.detail,
                                  onTap: () => onStockAction(suggestion),
                                )
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 16, 4),
                  child: Column(
                    children: [
                      InboxChatRow(
                        primary: true,
                        petalDelay: const Duration(milliseconds: 700),
                        id: primaryChat?.id,
                        title: 'FindEZ',
                        preview: 'Talk to your inventory',
                        time: '',
                        onTap: onChat,
                        onDelete: primaryChat == null || onDeleteChat == null
                            ? null
                            : () => onDeleteChat!(primaryChat!),
                      ),
                      for (final (i, chat) in otherChats.indexed) ...[
                        Divider(
                          indent: 46,
                          height: 8,
                          thickness: 0.5,
                          color: theme.dividerColor,
                        ),
                        InboxChatRow(
                          key: ValueKey(chat.id),
                          petalDelay: Duration(
                            milliseconds:
                                700 +
                                150 * (i + 1).clamp(0, 5 - suggestionCount),
                          ),
                          id: chat.id,
                          title: chat.title.isEmpty
                              ? 'Conversation'
                              : chat.title,
                          time: MaterialLocalizations.of(
                            context,
                          ).formatCompactDate(chat.updatedAt.toLocal()),
                          onTap: () => onOpenThread(chat.id),
                          onDelete: onDeleteChat == null
                              ? null
                              : () => onDeleteChat!(chat),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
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
    required this.onTap,
  });
  final String organization;
  final int? items, spaces;
  final bool empty;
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
                flex: MediaQuery.textScalerOf(context).scale(16) > 24 ? 2 : 1,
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
                    Semantics(
                      header: true,
                      child: InventoryTitle(
                        title,
                        style: count == null || empty
                            ? text.titleLarge
                            : _inboxHeading(text),
                      ),
                    ),
                    if (locations != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${numbers.formatDecimal(locations)} ${locations == 1 ? "space" : "spaces"} so far',
                        style: text.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = constraints.maxWidth.clamp(0.0, 190.0);
                    // The animation has transparent margins around the moving bin.
                    return Align(
                      alignment: AlignmentDirectional.centerEnd,
                      heightFactor: 0.8,
                      child: Transform.scale(
                        scale: 1.2,
                        child: InventoryObject('bin', size),
                      ),
                    );
                  },
                ),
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
                      if (!user.hasStock && widget.canAdd) ...[
                        Text(
                          'Where should we start?',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                      ],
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
                          sampleOffer:
                              widget.onSamples != null &&
                                  const {
                                    null,
                                    'setup',
                                  }.contains(user.answers['main_need'])
                              ? TextButton(
                                  onPressed: widget.onSamples,
                                  child: const Text(
                                    'Just looking? Try sample stuff',
                                  ),
                                )
                              : null,
                        ),
                      if (widget.onAsk != null && !user.hasStock) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Or try saying',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        ChatReplyChip(
                          user.example,
                          onPressed: () => widget.onAsk!(user.example),
                        ),
                      ],
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      lines[i],
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
          ),
        if (visible < limit)
          Semantics(
            label: 'FindEZ is typing',
            child: const ChatProgress(message: 'Typing'),
          ),
      ],
    );
  }
}
