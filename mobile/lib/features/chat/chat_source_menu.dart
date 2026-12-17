import 'package:mobile/core/ui/app_typography.dart';
import '../../core/ui/photo_scan_hint.dart';
import '../../core/ui/native_presentation.dart';
import '../../core/appearance_controller.dart';
import 'native_chat_menu_button.dart';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

Future<String?> showChatSourceMenu(
  BuildContext context,
  GlobalKey anchorKey, {
  bool nativeAttach = false,
  String initialPage = 'root',
  bool questionsOnly = false,
  bool allowSpaceImport = false,
}) {
  if (usesNativePresentation) {
    return _showNativeSourceMenu(
      context,
      initialPage,
      questionsOnly,
      allowSpaceImport,
    );
  }
  final anchor = anchorKey.currentContext?.findRenderObject() as RenderBox?;
  if (anchor == null) return Future.value();
  final origin = anchor.localToGlobal(Offset.zero);
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close attachment menu',
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => _SourceMenu(
      anchor: origin,
      nativeAttach: nativeAttach,
      initialPage: initialPage,
      questionsOnly: questionsOnly,
      allowSpaceImport: allowSpaceImport,
    ),
  );
}

Future<String?> _showNativeSourceMenu(
  BuildContext context,
  String initialPage,
  bool questionsOnly,
  bool allowSpaceImport,
) async {
  final size =
      (AppearanceScope.maybeOf(context)?.textSize ?? AppTextSize.standard)
          .factor;
  const titles = {
    'root': 'Add to chat',
    'attach': 'Attach',
    'inventory': 'Inventory tools',
    'context': 'Add context',
  };
  const symbols = {
    'auto_extract': 'sparkles',
    'attach': 'paperclip',
    'inventory': 'shippingbox',
    'context': 'text.bubble',
    'spreadsheet': 'tablecells',
    'barcode': 'barcode.viewfinder',
    'library': 'photo.on.rectangle',
    'camera': 'camera',
    'file': 'folder',
    'space': 'square.grid.2x2',
    'item': 'shippingbox',
    'project': 'folder',
    'document': 'doc.text',
    'connections': 'link',
  };
  final page = questionsOnly ? 'attach' : initialPage;
  final allowed = <String>{};
  List<Map<String, dynamic>> rows(String group) {
    final result = <Map<String, dynamic>>[];
    for (final choice in _SourceMenuState.pageChoices(
      group,
      questionsOnly,
      allowSpaceImport,
    )) {
      if (choice.$4) continue;
      allowed.add(choice.$1);
      result.add({
        'id': choice.$1,
        'title': choice.$3,
        'symbol': symbols[choice.$1],
        if (choice.$1 == 'auto_extract')
          'subtitle': 'Turn a photo into inventory',
        if (choice.$1 == 'file') 'subtitle': 'PDFs and documents',
      });
    }
    return result;
  }

  final sections = [
    {
      'rows': rows(page),
      if (!questionsOnly && (page == 'root' || page == 'attach'))
        'footer': '$photoScanTiming $photoScanTip',
    },
    if (page == 'root')
      for (final group in ['attach', 'inventory', 'context'])
        {'title': titles[group], 'rows': rows(group)},
  ];
  final result = await NativePresentation.show(
    context,
    model: {
      'pageID': page,
      'title': titles[page],
      'search': false,
      'textSizeFactor': size,
      'sections': sections,
    },
  );
  if (!context.mounted) return null;
  if (result?['error'] is String) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result!['error'] as String)));
  }
  final action = result?['action'];
  return action is String && allowed.contains(action) ? action : null;
}

class _SourceMenu extends StatefulWidget {
  const _SourceMenu({
    required this.anchor,
    required this.nativeAttach,
    required this.initialPage,
    required this.questionsOnly,
    required this.allowSpaceImport,
  });
  final String initialPage;
  final bool questionsOnly, allowSpaceImport;
  final Offset anchor;
  final bool nativeAttach;
  @override
  State<_SourceMenu> createState() => _SourceMenuState();
}

class _SourceMenuState extends State<_SourceMenu> {
  late String page = widget.initialPage;
  final search = TextEditingController();
  String query = '';
  void navigate(String next) {
    search.clear();
    setState(() {
      page = next;
      query = '';
    });
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  static const choices = {
    'root': [
      ('auto_extract', CupertinoIcons.sparkles, 'Auto Extract', false),
      ('attach', CupertinoIcons.paperclip, 'Attach', true),
      ('inventory', CupertinoIcons.cube_box, 'Inventory tools', true),
      ('context', CupertinoIcons.text_bubble, 'Add context', true),
    ],
    'inventory': [
      ('spreadsheet', CupertinoIcons.table, 'Import inventory', false),
      ('barcode', CupertinoIcons.barcode_viewfinder, 'Scan barcode', false),
    ],
    'attach': [
      ('library', CupertinoIcons.photo_on_rectangle, 'Photo library', false),
      ('camera', CupertinoIcons.camera, 'Take photo', false),
      ('file', CupertinoIcons.folder, 'Choose files', false),
    ],
    'context': [
      ('space', CupertinoIcons.square_grid_2x2, 'Spaces', false),
      ('item', CupertinoIcons.cube_box, 'Items', false),
      ('project', CupertinoIcons.folder, 'Projects', false),
      ('document', CupertinoIcons.doc_text, 'Documents and notes', false),
      ('connections', CupertinoIcons.link, 'Connections', false),
    ],
  };
  static Iterable<(String, IconData, String, bool)> pageChoices(
    String page,
    bool questionsOnly,
    bool allowSpaceImport,
  ) sync* {
    for (final entry in choices[page]!) {
      if (!questionsOnly ||
          ['attach', 'camera', 'library', 'file'].contains(entry.$1)) {
        yield entry;
      }
    }
    if (questionsOnly && allowSpaceImport && page == 'attach') {
      yield ('spreadsheet', CupertinoIcons.table, 'Import spreadsheet', false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final media = MediaQuery.of(context);
      final width = math.min(248.0, constraints.maxWidth - 24);
      final bottom = math.min(
        widget.anchor.dy - 8,
        constraints.maxHeight -
            media.viewInsets.bottom -
            media.padding.bottom -
            12,
      );
      final filtered =
          pageChoices(page, widget.questionsOnly, widget.allowSpaceImport)
              .where(
                (choice) => choice.$3.toLowerCase().contains(
                  query.trim().toLowerCase(),
                ),
              )
              .toList();
      final rowHeight = 48.0 * media.textScaler.scale(1).clamp(1.0, 2.0);
      final showScanHint =
          !widget.questionsOnly &&
          (page == 'root' || page == 'attach') &&
          query.trim().isEmpty;
      final desiredHeight =
          48 +
          math.max(1, filtered.length) * rowHeight +
          9 +
          (showScanHint ? 120 * media.textScaler.scale(1) : 0);
      final top = math.max(media.padding.top + 12, bottom - desiredHeight);
      final height = math.max(48.0, bottom - top);
      final left = widget.anchor.dx.clamp(
        12.0,
        math.max(12.0, constraints.maxWidth - width - 12),
      );
      return Stack(
        children: [
          Positioned(
            left: left.toDouble(),
            top: top,
            width: width,
            height: height,
            child: Material(
              elevation: 12,
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        if (page != 'root')
                          IconButton(
                            tooltip: 'Back to attachment options',
                            icon: const Icon(
                              CupertinoIcons.chevron_left,
                              size: 16,
                            ),
                            onPressed: () => navigate('root'),
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: Icon(CupertinoIcons.search, size: 18),
                          ),
                        Expanded(
                          child: TextField(
                            controller: search,
                            style: const TextStyle(fontSize: 15),
                            onChanged: (value) => setState(() => query = value),
                            decoration: InputDecoration(
                              hintText: page == 'context'
                                  ? 'Search context…'
                                  : 'Search options…',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: const EdgeInsets.only(right: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(4),
                      children: [
                        if (filtered.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'No matching options',
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                        for (final choice in filtered)
                          SizedBox(
                            height: rowHeight,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ExcludeSemantics(
                                  excluding:
                                      choice.$1 == 'attach' &&
                                      widget.nativeAttach,
                                  child: ListTile(
                                    dense: true,
                                    minVerticalPadding: 0,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    horizontalTitleGap: 12,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    leading: Icon(choice.$2, size: 18),
                                    title: Text(
                                      choice.$3,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: AppTypography.medium,
                                      ),
                                    ),
                                    trailing: choice.$4
                                        ? const Icon(
                                            CupertinoIcons.chevron_right,
                                            size: 14,
                                          )
                                        : null,
                                    onTap:
                                        choice.$1 == 'attach' &&
                                            widget.nativeAttach
                                        ? null
                                        : () {
                                            if (choice.$4) {
                                              navigate(choice.$1);
                                            } else {
                                              Navigator.pop(context, choice.$1);
                                            }
                                          },
                                  ),
                                ),
                                if (choice.$1 == 'attach' &&
                                    widget.nativeAttach)
                                  NativeChatMenuButton(
                                    enabled: true,
                                    onSelected: (value) =>
                                        Navigator.pop(context, value),
                                  ),
                              ],
                            ),
                          ),
                        if (showScanHint)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: PhotoScanHint(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
