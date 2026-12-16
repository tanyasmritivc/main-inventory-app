import 'package:flutter/material.dart';
import 'chat_design.dart';
import 'chat_table_items.dart';

/// Render simple inventory tables as rows. Pass complex Markdown through to
/// the original renderer so escaped pipes, code and links keep their meaning.
class ChatTableList extends StatefulWidget {
  const ChatTableList({
    super.key,
    required this.text,
    this.enabled = true,
    required this.markdown,
    this.openLookup,
    this.verifiedLinks = const {},
  });
  final ValueChanged<ChatItemLookup>? openLookup;
  final Map<String, VoidCallback> verifiedLinks;
  final String text;
  final bool enabled;
  final Widget Function(String) markdown;

  @override
  State<ChatTableList> createState() => _ChatTableListState();
}

class _ChatTableListState extends State<ChatTableList> {
  final _expanded = <int>{};

  List<String>? _cells(String line) {
    final trimmed = line.trim();
    if (trimmed.length < 2 ||
        !trimmed.startsWith('|') ||
        !trimmed.endsWith('|') ||
        trimmed.contains(r'\|') ||
        trimmed.contains('`')) {
      return null;
    }
    return trimmed
        .substring(1, trimmed.length - 1)
        .split('|')
        .map((s) => s.trim())
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    if (!widget.enabled ||
        !text.contains('|') ||
        text.contains('```') ||
        text.contains('~~~') ||
        text.contains(RegExp(r'^ {4}\S', multiLine: true))) {
      return widget.markdown(text);
    }
    final lines = text.split('\n'), blocks = <Widget>[];
    var start = 0;
    for (var i = 0; i + 2 < lines.length; i++) {
      final header = _cells(lines[i]), rule = _cells(lines[i + 1]);
      if (header == null ||
          rule == null ||
          header.length < 2 ||
          header.length != rule.length ||
          !rule.every((s) => RegExp(r'^:?-{3,}:?$').hasMatch(s))) {
        continue;
      }
      final rows = <List<String>>[];
      var end = i + 2;
      while (end < lines.length && lines[end].trim().startsWith('|')) {
        final cells = _cells(lines[end]);
        if (cells == null || cells.length != header.length) break;
        rows.add(cells);
        end++;
      }
      if (rows.isEmpty ||
          (end < lines.length && lines[end].trim().startsWith('|'))) {
        continue;
      }
      if (i > start) {
        blocks.add(widget.markdown(lines.sublist(start, i).join('\n')));
      }
      final index = i;
      final qty = header.indexWhere(
        (s) => const {'quantity', 'qty', 'units'}.contains(s.toLowerCase()),
      );
      final name = header.indexWhere(
        (s) => const {
          'name',
          'item name',
          'part name',
          'part',
          'item',
          'product',
          'space',
          'project',
        }.contains(s.toLowerCase()),
      );
      final leading = name < 0 ? 0 : name;
      final preceding = lines.sublist(start, i).join('\n').trimRight();
      final introduction = preceding.split(RegExp(r'\n\s*\n')).last;
      blocks.add(
        ChatCard(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    header[leading],
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${rows.length} found',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              for (final row in rows.take(
                _expanded.contains(index) ? rows.length : 3,
              )) ...[
                const Divider(),
                _row(header, row, leading, qty, introduction),
              ],
              if (rows.length > 3 && !_expanded.contains(index))
                TextButton(
                  onPressed: () => setState(() => _expanded.add(index)),
                  child: Text('Show all ${rows.length}'),
                ),
            ],
          ),
        ),
      );
      start = end;
      i = end - 1;
    }
    if (blocks.isEmpty) return widget.markdown(text);
    if (start < lines.length) {
      blocks.add(widget.markdown(lines.sublist(start).join('\n')));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks,
    );
  }

  Widget _row(
    List<String> header,
    List<String> row,
    int leading,
    int qty,
    String introduction,
  ) {
    final lookup = ChatItemLookup.fromRow(header, row, leading, introduction);
    final href = RegExp(
      r'^\[[^\]]+\]\(([^)]+)\)',
    ).firstMatch(row[leading])?.group(1);
    final onTap = href != null
        ? widget.verifiedLinks[href]
        : lookup != null && widget.openLookup != null
        ? () => widget.openLookup!(lookup)
        : null;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const ChatTile(Icons.inventory_2_outlined),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (lookup != null && onTap != null)
                  Text(
                    lookup.label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: ChatPalette.of(context).link,
                    ),
                  )
                else
                  widget.markdown(row[leading]),
                for (var j = 0; j < header.length; j++)
                  if (j != leading && j != qty)
                    widget.markdown('${header[j]}: ${row[j]}'),
              ],
            ),
          ),
          if (qty >= 0 && qty != leading) ...[
            const SizedBox(width: 8),
            Flexible(child: widget.markdown('${header[qty]}: ${row[qty]}')),
          ],
          if (onTap != null) const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
    return onTap == null
        ? content
        : Semantics(
            link: true,
            child: InkWell(onTap: onTap, child: content),
          );
  }
}
