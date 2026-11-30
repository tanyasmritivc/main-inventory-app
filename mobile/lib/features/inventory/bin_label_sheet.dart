import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'label_paper.dart';
import 'label_templates.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import 'package:mobile/core/ui/app_text.dart';

class BinLabelSheet extends StatefulWidget {
  final String spaceName;
  final String? spaceId;
  final List<InventoryItem> items;
  const BinLabelSheet({
    required this.spaceName,
    this.spaceId,
    required this.items,
    super.key,
  });
  @override
  State<BinLabelSheet> createState() => _BinLabelSheetState();
}

class _BinLabelSheetState extends State<BinLabelSheet> {
  final GlobalKey _labelKey = GlobalKey();
  bool _sharing = false;

  String get _qrData =>
      'findez://space/${Uri.encodeComponent(widget.spaceName)}';

  Map<String, List<InventoryItem>> get _byCategory {
    final map = <String, List<InventoryItem>>{};
    for (final item in widget.items) {
      (map[item.category] ??= []).add(item);
    }
    return map;
  }

  Future<Uint8List?> _labelImage() async {
    final boundary =
        _labelKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _printLabel() async {
    Map<String, Object>? format = LabelPaperSettings.initial;
    final selected = await showModalBottomSheet<Map<String, Object>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 +
                MediaQuery.viewInsetsOf(context).bottom +
                MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabelPaperSettings(
                enabled: true,
                onChanged: (value) => refresh(() => format = value),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: format == null
                    ? null
                    : () => Navigator.pop(context, format),
                child: const Text('Print'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _sharing = true);
    try {
      final bytes = await _labelImage();
      if (bytes == null || !mounted) return;
      await const MethodChannel('com.findez.app/item-labels').invokeMethod(
        'print',
        {...selected, 'space': widget.spaceName, 'bin_image': bytes},
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not print the bin label.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _shareLabel() async {
    setState(() => _sharing = true);
    try {
      final bytes = await _labelImage();
      if (bytes == null) return;
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/bin_label_${widget.spaceName}.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'FindEZ Bin Label — ${widget.spaceName}',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Could not share label. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _byCategory;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.adaptive(
              context,
              Colors.white.withValues(alpha: 0.08),
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: AppTheme.adaptiveBorder(
                  context,
                  Colors.white.withValues(alpha: 0.20),
                ),
                width: 1,
              ),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(context, Colors.white24),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    AppText(
                      'Bin Label',
                      style: TextStyle(
                        color: AppTheme.foreground(context, Colors.white),
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg(context),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppTheme.cardBorder(context)),
                      ),
                      child: AppText(
                        '${widget.items.length} items',
                        style: TextStyle(
                          color: AppTheme.textSecondary(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppText(
                    'Print or share this label to put on your bin',
                    style: TextStyle(
                      color: AppTheme.textMuted(context),
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                EditableLabelCard(
                  captureKey: _labelKey,
                  space:
                      widget.spaceId ??
                      (widget.items.isEmpty
                          ? null
                          : widget.items.first.spaceId),
                  content: LabelContent(_qrData, {
                    'name': widget.spaceName,
                    'space': widget.spaceName,
                    'quantity': widget.items.length.toString(),
                  }),
                  original: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            QrImageView(
                              data: _qrData,
                              size: 110,
                              backgroundColor: Colors.white,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: Colors.black,
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AppText(
                              'Scan to open in FindEZ',
                              style: TextStyle(
                                color: Color(0xFF999999),
                                fontSize: 8,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                widget.spaceName,
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AppText(
                                '${widget.items.length} ${widget.items.length == 1 ? 'item' : 'items'}',
                                style: TextStyle(
                                  color: Color(0xFF666666),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Divider(color: Color(0xFFEEEEEE), height: 1),
                              const SizedBox(height: 10),
                              ...categories.entries
                                  .take(6)
                                  .map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: Colors.black,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: AppText(
                                              e.key,
                                              style: TextStyle(
                                                color: Colors.black,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ),
                                          AppText(
                                            '${e.value.length}',
                                            style: TextStyle(
                                              color: Color(0xFF666666),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              if (categories.length > 6)
                                AppText(
                                  '+${categories.length - 6} more categories',
                                  style: TextStyle(
                                    color: Color(0xFF999999),
                                    fontSize: 10,
                                  ),
                                ),
                              const SizedBox(height: 10),
                              Divider(color: Color(0xFFEEEEEE), height: 1),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  AppText(
                                    'FindEZ AI',
                                    style: TextStyle(
                                      color: Color(0xFF999999),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                  const Spacer(),
                                  AppText(
                                    'findez.ai',
                                    style: TextStyle(
                                      color: Color(0xFF999999),
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                if (Platform.isIOS)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _sharing ? null : _printLabel,
                      icon: const Icon(Icons.print),
                      label: const Text('Print bin label'),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF6997DD,
                              ).withValues(alpha: 0.25),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: _sharing ? null : _shareLabel,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.adaptive(
                                context,
                                Colors.white.withValues(alpha: 0.12),
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.adaptive(
                                  context,
                                  const Color(
                                    0xFF6997DD,
                                  ).withValues(alpha: 0.60),
                                ),
                                width: 1,
                              ),
                            ),
                            child: _sharing
                                ? Center(
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: AppTheme.adaptive(
                                          context,
                                          Colors.white.withValues(alpha: 0.70),
                                        ),
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.share_outlined,
                                        color: AppTheme.foreground(
                                          context,
                                          Colors.white,
                                        ),
                                        size: 16,
                                      ),
                                      SizedBox(width: 8),
                                      AppText(
                                        Platform.isIOS
                                            ? 'Share label'
                                            : 'Share / Print Label',
                                        style: TextStyle(
                                          color: AppTheme.foreground(
                                            context,
                                            Colors.white,
                                          ),
                                          fontWeight: FontWeight.w400,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.adaptive(
                            context,
                            Colors.white.withValues(alpha: 0.10),
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.adaptiveBorder(
                              context,
                              Colors.white.withValues(alpha: 0.20),
                            ),
                            width: 1,
                          ),
                        ),
                        child: AppText(
                          'Done',
                          style: TextStyle(
                            color: AppTheme.foreground(context, Colors.white),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
