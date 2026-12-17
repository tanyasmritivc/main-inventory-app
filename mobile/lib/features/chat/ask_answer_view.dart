import '../../core/ui/app_colors.dart';
import 'chat_table_list.dart';
import 'chat_table_items.dart';
import 'chat_design.dart';
import 'voice_composer_session.dart' show voiceTime;
import 'chat_progress.dart';
import 'package:mobile/core/private_image.dart';
import '../../core/app_theme.dart';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'streaming_text_fade.dart';
import 'chat_item_action_card.dart';
import '../../core/api_client.dart';
import '../../core/inventory_cache.dart';
import '../../core/chat_item_action.dart';

import '../../core/ask_answer.dart';
import 'package:mobile/core/ui/app_text.dart';

// flutter_markdown horizontally scrolls intrinsic-width tables. Cap prose
// columns so a single long description still wraps within a readable measure.
class _ChatColumnWidth extends IntrinsicColumnWidth {
  const _ChatColumnWidth(this.limit);
  final double limit;

  @override
  double minIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      math.min(limit, super.minIntrinsicWidth(cells, containerWidth));

  @override
  double maxIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      math.min(limit, super.maxIntrinsicWidth(cells, containerWidth));
}

class AskQuestionCard extends StatelessWidget {
  const AskQuestionCard({
    super.key,
    required this.question,
    this.photoBytes,
    this.voiceDuration,
    this.photoUrl,
    this.compact = false,
    this.inbox = false,
    this.answered = false,
  });
  final String question;
  final Duration? voiceDuration;
  final bool compact, inbox, answered;
  final Uint8List? photoBytes;
  // Only a validated app-owned URL may be passed here by the chat controller.
  final String? photoUrl;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: constraints.maxWidth * .80),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: ChatPalette.of(context).ink,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
              bottomLeft: Radius.circular(22),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: voiceDuration == null
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            children: [
              if (photoBytes != null || photoUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: photoBytes != null
                        ? Image.memory(
                            photoBytes!,
                            cacheHeight: 540,
                            fit: BoxFit.contain,
                            semanticLabel: 'Attached photo',
                            errorBuilder: (_, _, _) =>
                                const AppText('Photo unavailable'),
                          )
                        : PrivateImage(
                            photoUrl!,
                            fit: BoxFit.contain,
                            semanticLabel: 'Attached photo',
                            errorBuilder: (_, _, _) =>
                                const AppText('Photo unavailable'),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SelectionArea(
                child: Text(
                  question,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: ChatPalette.of(context).inverse,
                  ),
                ),
              ),
              if (inbox && answered)
                Icon(
                  Icons.done_all,
                  size: 14,
                  color: ChatPalette.of(context).inverse,
                  semanticLabel: 'Answered',
                ),
              if (voiceDuration != null) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.mic_none,
                      size: 12,
                      color: Color(0xFF8E8E93),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Voice · ${voiceTime(voiceDuration!)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF8E8E93),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class AskAnswerView extends StatefulWidget {
  const AskAnswerView({
    super.key,
    required this.answer,
    this.contextData,
    this.isLoading = false,
    this.animateChunks = false,
    this.pendingMessage = 'Checking your things...',
    this.onOpenSource,
    this.onOpenResource,
    this.onChooseDestination,
    this.api,
    this.onActionResult,
    this.refined = false,
    this.chatBubble = false,
  });
  final String answer;
  final bool refined, chatBubble;
  final AskAnswerContext? contextData;
  final bool isLoading;
  final bool animateChunks;
  final String pendingMessage;
  final VoidCallback? onOpenSource;
  final ValueChanged<AskResourceLink>? onOpenResource;
  final ValueChanged<AskResourceLink>? onChooseDestination;
  final ApiClient? api;
  final ValueChanged<ChatItemActionResult>? onActionResult;

  @override
  State<AskAnswerView> createState() => _AskAnswerViewState();
}

class _AskAnswerViewState extends State<AskAnswerView> {
  bool _expanded = false;
  late bool _worked = widget.isLoading;
  @override
  void didUpdateWidget(AskAnswerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading) _worked = true;
  }

  Future<void> _openTableItems(ChatItemLookup lookup) async {
    final api = widget.api!;
    final link = await chooseChatItem(context, api, lookup);
    if (link == null || !mounted || !identical(widget.api, api)) return;
    try {
      api.assertCurrentContext();
    } on AskRequestException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    widget.onOpenResource?.call(link);
  }

  bool _allRows = false;

  @override
  Widget build(BuildContext context) {
    final palette = ChatPalette.of(context);
    final primary = palette.ink, secondary = palette.secondary;
    final data = widget.contextData;
    final markdownTheme = MarkdownStyleSheet.fromTheme(Theme.of(context));
    final resultItems =
        widget.chatBubble && data?.rows.isNotEmpty == true && widget.api != null
        ? {
            for (final item in InventoryCache.forContext(widget.api!.cacheKey))
              item.itemId: item,
          }
        : const <String, InventoryItem>{};
    final reply = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_worked)
          ChatProgress(
            message: widget.isLoading
                ? widget.pendingMessage
                : widget.answer.trim().endsWith('Response stopped.')
                ? 'Stopped'
                : 'Done',
            complete: !widget.isLoading,
          ),
        if (widget.answer.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: SelectionArea(
              child: StreamingTextFade(
                enabled:
                    widget.animateChunks &&
                    !MediaQuery.disableAnimationsOf(context),
                child: ChatTableList(
                  text: widget.answer,
                  enabled: widget.chatBubble,
                  verifiedLinks: {
                    if (widget.onOpenResource != null)
                      for (final link
                          in data?.resourceLinks ?? const <AskResourceLink>[])
                        link.href: () => widget.onOpenResource!(link),
                  },
                  openLookup:
                      widget.api?.worldKey == null ||
                          widget.onOpenResource == null ||
                          widget.isLoading
                      ? null
                      : _openTableItems,
                  markdown: (fragment) => MarkdownBody(
                    data: fragment,
                    onTapLink: (text, href, title) {
                      for (final link
                          in data?.resourceLinks ?? <AskResourceLink>[]) {
                        if (href == link.href) {
                          widget.onOpenResource?.call(link);
                          return;
                        }
                      }
                    },
                    softLineBreak: true,
                    // Generated images must not trigger arbitrary third-party requests.
                    sizedImageBuilder: (_) => const SizedBox.shrink(),
                    styleSheet: MarkdownStyleSheet(
                      a: TextStyle(
                        color: widget.chatBubble
                            ? palette.link
                            : AppColors.link(Theme.of(context).brightness),
                      ),
                      h1: markdownTheme.h1?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      h2: markdownTheme.h2?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      h3: markdownTheme.h3?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      h4: markdownTheme.h4?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      h5: markdownTheme.h5?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      h6: markdownTheme.h6?.copyWith(
                        fontWeight: AppTypography.medium,
                      ),
                      code: const TextStyle(fontFamily: 'CupertinoSystemText'),
                      p: AppTypography.styleOf(
                        context,
                        TextStyle(
                          color: primary,
                          fontSize: widget.refined ? 16 : 17,
                          height: 1.5,
                          letterSpacing: 0,
                          fontWeight: AppTypography.regular,
                        ),
                      ),
                      strong: AppTypography.styleOf(
                        context,
                        TextStyle(
                          fontWeight: AppTypography.medium,
                          color: primary,
                          fontSize: widget.refined ? 16 : 17,
                        ),
                      ),
                      listBullet: AppTypography.styleOf(
                        context,
                        TextStyle(
                          color: primary,
                          fontSize: widget.refined ? 16 : 17,
                          height: 1.5,
                          letterSpacing: 0,
                        ),
                      ),
                      blockSpacing: widget.chatBubble
                          ? 8
                          : widget.refined
                          ? 14
                          : 10,
                      listIndent: 20,
                      tableHead: AppTypography.styleOf(
                        context,
                        markdownTheme.tableHead,
                      ),
                      tableBorder: TableBorder(
                        horizontalInside: BorderSide(color: palette.divider),
                      ),
                      tableColumnWidth: _ChatColumnWidth(
                        MediaQuery.textScalerOf(context).scale(240),
                      ),
                      tableCellsPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      tableVerticalAlignment: TableCellVerticalAlignment.top,
                      tablePadding: const EdgeInsets.only(bottom: 4),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (data != null && data.sources.isNotEmpty) ...[
          Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _expanded ? Icons.arrow_drop_down : Icons.arrow_right,
                      size: 16,
                      color: secondary,
                    ),
                    Flexible(
                      child: AppText(
                        'What it read',
                        style: TextStyle(color: secondary, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded)
            ChatCard(
              key: const Key('ask-sources'),
              child: Column(
                children: [
                  for (final (i, source) in data.sources.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ChatTile(
                        source.kind == 'project'
                            ? Icons.work_outline
                            : Icons.description_outlined,
                      ),
                      title: Text(source.label),
                      subtitle: source.detail.isEmpty
                          ? null
                          : Text(source.detail),
                      onTap: source.kind == 'project'
                          ? widget.onOpenSource
                          : null,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          key: const Key('findez-reply-bubble'),
          child: reply,
        ),
        if (!widget.isLoading &&
            data != null &&
            widget.onOpenResource != null &&
            data.resourceLinks.isNotEmpty &&
            !(data.chatCapture != null &&
                data.chatCapture!['status'] != 'saved'))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final link in data.resourceLinks)
                  ActionChip(
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF434343).withValues(alpha: .8)
                        : const Color(0xFFEAEAEA).withValues(alpha: .9),
                    side: BorderSide(
                      color: AppTheme.isDark(context)
                          ? const Color(0xFFCFCFCF).withValues(alpha: .6)
                          : AppTheme.border(context),
                    ),
                    shape: const StadiumBorder(),
                    labelStyle: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFFEDEDED)
                          : const Color(0xFF383838),
                    ),
                    avatar: Icon(
                      link.kind == 'space'
                          ? Icons.grid_view_rounded
                          : Icons.inventory_2_outlined,
                      size: 16,
                    ),
                    label: Text(link.label, overflow: TextOverflow.ellipsis),
                    tooltip:
                        link.kind == 'space' &&
                            widget.onChooseDestination != null
                        ? 'Save selected items to ${link.label}'
                        : 'Open ${link.kind}: ${link.label}',
                    onPressed: () =>
                        link.kind == 'space' &&
                            widget.onChooseDestination != null
                        ? widget.onChooseDestination!(link)
                        : widget.onOpenResource!(link),
                  ),
              ],
            ),
          ),
        if (!widget.isLoading && data != null && widget.api != null)
          for (final action in data.pendingActions)
            ChatItemActionCard(
              key: ValueKey(action.id),
              api: widget.api!,
              action: action,
              onResult: widget.onActionResult,
              onOpenResource: widget.onOpenResource,
            ),
        if (!widget.isLoading && data != null && data.rows.isNotEmpty) ...[
          const SizedBox(height: 22),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: ColoredBox(
              color: palette.card,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Matching items',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Text(
                          '${data.rows.length} found',
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: secondary),
                        ),
                      ],
                    ),
                  ),
                  for (
                    var index = 0;
                    index <
                        (!widget.chatBubble || _allRows
                            ? data.rows.length
                            : math.min(3, data.rows.length));
                    index++
                  ) ...[
                    if (index > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: AppTheme.adaptive(context, Color(0xFF29292E)),
                      ),
                    if (widget.chatBubble)
                      _ChatStockRow(
                        row: data.rows[index],
                        item: resultItems[data.rows[index].id],
                        link: data.resourceLinks
                            .where(
                              (link) =>
                                  link.kind == 'item' &&
                                  link.id == data.rows[index].id,
                            )
                            .firstOrNull,
                        onOpen: widget.onOpenResource,
                      )
                    else
                      _ResultRow(row: data.rows[index]),
                  ],
                  if (widget.chatBubble && data.rows.length > 3)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => setState(() => _allRows = !_allRows),
                        child: Text(
                          _allRows
                              ? 'Show fewer'
                              : 'Show all ${data.rows.length}',
                          style: TextStyle(color: palette.link),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (data.rowsTruncated)
            Padding(
              padding: EdgeInsets.only(top: 10, left: 4),
              child: AppText(
                'Additional results are not shown here.',
                style: TextStyle(color: secondary, fontSize: 13),
              ),
            ),
        ],
      ],
    );
  }
}

class _ChatStockRow extends StatelessWidget {
  const _ChatStockRow({
    required this.row,
    required this.item,
    required this.link,
    required this.onOpen,
  });
  final AskResultRow row;
  final InventoryItem? item;
  final AskResourceLink? link;
  final ValueChanged<AskResourceLink>? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = ChatPalette.of(context);
    final qty = row.availableQuantity;
    final threshold = item?.reorderThreshold;
    final low =
        row.status == 'low' ||
        row.status == 'missing' ||
        (item?.reorderEnabled == true &&
            threshold != null &&
            qty != null &&
            qty <= threshold);
    final detail = [
      if (row.location.isNotEmpty && row.location.toLowerCase() != 'unsorted')
        row.location
      else
        'Recorded location not set',
      if (row.requiredQuantity != null) 'Required: ${row.requiredQuantity}',
      if (row.matchBasis != null) row.matchBasis!,
    ].join(' · ');
    const fallback = Icon(Icons.inventory_2_outlined, size: 20);
    final image = item?.imageUrl;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: palette.inner,
      ),
      child: Text(
        qty == null ? 'Quantity unknown' : '$qty left',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: qty == 0 || row.status == 'missing'
              ? colors.error
              : low
              ? palette.ink
              : palette.secondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    final largeType = MediaQuery.textScalerOf(context).scale(15) > 20;
    return InkWell(
      onTap: link != null && onOpen != null ? () => onOpen!(link!) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Container(
                width: 34,
                height: 34,
                color: colors.surfaceContainerHighest,
                child: image == null || image.isEmpty
                    ? fallback
                    : PrivateImage(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    detail,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (largeType) chip,
                ],
              ),
            ),
            if (!largeType) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: chip,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.row});
  final AskResultRow row;

  @override
  Widget build(BuildContext context) {
    final subtitle = row.requiredQuantity != null
        ? '${row.availableQuantity ?? 'Unknown'} of ${row.requiredQuantity}'
        : '${row.availableQuantity == null ? 'Quantity unknown' : '${row.availableQuantity} recorded'}\n'
              '${row.location.isEmpty || row.location.toLowerCase() == 'unsorted' ? 'Recorded location not set' : 'Recorded location: ${row.location}'}'
              '${row.matchBasis == null ? '' : '\n${row.matchBasis}'}';
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          row.name,
          style: TextStyle(
            color: AppTheme.foreground(context, Color(0xFFF2F2F2)),
            fontSize: 17,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        AppText(
          subtitle,
          style: TextStyle(
            color: AppTheme.foreground(context, Color(0xFF85858E)),
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
    final colors = switch (row.status) {
      'missing' => (
        AppTheme.adaptive(context, const Color(0xFFF16B74)),
        AppTheme.adaptive(context, const Color(0xFF281316)),
      ),
      'low' => (
        AppTheme.adaptive(context, const Color(0xFFE2AE43)),
        AppTheme.adaptive(context, const Color(0xFF282110)),
      ),
      _ => (
        AppTheme.adaptive(context, const Color(0xFF59BE96)),
        AppTheme.adaptive(context, const Color(0xFF13241E)),
      ),
    };
    final badge = row.status == null
        ? null
        : Semantics(
            label: '${row.name}: ${row.status}',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: colors.$2,
                borderRadius: BorderRadius.circular(6),
              ),
              child: AppText(
                row.status!,
                style: TextStyle(
                  color: colors.$1,
                  fontFamily: 'CupertinoSystemText',
                  fontSize: 12,
                  letterSpacing: 0,
                ),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (badge == null) return details;
          if (MediaQuery.textScalerOf(context).scale(17) > 25 ||
              constraints.maxWidth < 260) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, const SizedBox(height: 10), badge],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 12),
              badge,
            ],
          );
        },
      ),
    );
  }
}
