import 'package:mobile/core/ui/glass_control.dart';
import '../../core/app_theme.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api_client.dart';
import 'package:mobile/core/ui/app_text.dart';

/// Non-blocking bottom sheet shown after saving from the scan screen.
/// Offers to generate and show a QR code for the newly saved item.
class QrOfferSheet extends StatelessWidget {
  const QrOfferSheet({super.key, required this.item});

  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          AppText(
            'Item saved.',
            style: TextStyle(
              color: AppTheme.foreground(context, Colors.white),
              fontSize: 17,
              fontWeight: AppTypography.medium,
            ),
          ),
          const SizedBox(height: 6),
          AppText(
            'Want to print a QR code for it?',
            style: TextStyle(
              color: AppTheme.foreground(context, Color(0x73FFFFFF)),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(
                        context,
                        const Color(0xFF171717),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          const Color(0x14FFFFFF),
                        ),
                        width: 0.5,
                      ),
                    ),
                    child: Center(
                      child: AppText(
                        'Skip',
                        style: TextStyle(
                          color: AppTheme.foreground(
                            context,
                            Color(0x73FFFFFF),
                          ),
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => QrDisplaySheet(item: item),
                    );
                  },
                  child: GlassControl(
                    radius: 14,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: AppText(
                          'Generate QR',
                          style: TextStyle(
                            color: AppTheme.textPrimary(context),
                            fontSize: 15,
                            fontWeight: AppTypography.regular,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Displays the generated QR code for an item with an image share button.
class QrDisplaySheet extends StatefulWidget {
  const QrDisplaySheet({super.key, required this.item});

  final InventoryItem item;

  @override
  State<QrDisplaySheet> createState() => _QrDisplaySheetState();
}

class _QrDisplaySheetState extends State<QrDisplaySheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareAsImage() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/qr_${widget.item.itemId}.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: '${widget.item.displayName} — FindEZ',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Could not share QR. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          AppText(
            'Item QR Code',
            style: TextStyle(
              color: AppTheme.foreground(context, Colors.white),
              fontSize: 17,
              fontWeight: AppTypography.medium,
            ),
          ),
          const SizedBox(height: 20),
          RepaintBoundary(
            key: _cardKey,
            child: Container(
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
                        data: widget.item.itemId,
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
                        'Scan to find in FindEZ',
                        style: TextStyle(color: Color(0xFF999999), fontSize: 8),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          widget.item.displayName,
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                            fontWeight: AppTypography.regular,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (widget.item.location.isNotEmpty)
                          AppText(
                            widget.item.location,
                            style: TextStyle(
                              color: Color(0xFF666666),
                              fontSize: 12,
                            ),
                          ),
                        AppText(
                          'Qty: ${widget.item.quantity}',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 12,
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
                                fontWeight: AppTypography.regular,
                                letterSpacing: 0,
                              ),
                            ),
                            Spacer(),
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
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _sharing ? null : _shareAsImage,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(
                        context,
                        const Color(0xFF171717),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          const Color(0x14FFFFFF),
                        ),
                        width: 0.5,
                      ),
                    ),
                    child: Center(
                      child: _sharing
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: AppTheme.adaptive(
                                  context,
                                  Colors.white70,
                                ),
                                strokeWidth: 1.5,
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.share_outlined,
                                  color: AppTheme.foreground(
                                    context,
                                    Color(0x73FFFFFF),
                                  ),
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                AppText(
                                  'Share',
                                  style: TextStyle(
                                    color: AppTheme.foreground(
                                      context,
                                      Color(0x73FFFFFF),
                                    ),
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(
                        context,
                        const Color(0xFF171717),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          const Color(0x14FFFFFF),
                        ),
                        width: 0.5,
                      ),
                    ),
                    child: Center(
                      child: AppText(
                        'Done',
                        style: TextStyle(
                          color: AppTheme.foreground(
                            context,
                            Color(0x73FFFFFF),
                          ),
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet shown when multiple no-barcode items are saved.
/// Lets the user toggle which items to generate QR codes for.
class BulkQrOfferSheet extends StatefulWidget {
  const BulkQrOfferSheet({super.key, required this.items});

  final List<InventoryItem> items;

  @override
  State<BulkQrOfferSheet> createState() => _BulkQrOfferSheetState();
}

class _BulkQrOfferSheetState extends State<BulkQrOfferSheet> {
  late final List<bool> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.filled(widget.items.length, true);
  }

  @override
  Widget build(BuildContext context) {
    final selectedItems = [
      for (int i = 0; i < widget.items.length; i++)
        if (_selected[i]) widget.items[i],
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          AppText(
            'Generate QR Codes?',
            style: TextStyle(
              color: AppTheme.foreground(context, Colors.white),
              fontSize: 17,
              fontWeight: AppTypography.medium,
            ),
          ),
          const SizedBox(height: 6),
          AppText(
            'These items have no barcode.\nAdd a QR so you can scan them later.',
            style: TextStyle(
              color: AppTheme.foreground(context, Color(0x73FFFFFF)),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0xFF171717)),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.adaptiveBorder(
                    context,
                    const Color(0x14FFFFFF),
                  ),
                  width: 0.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.items.length,
                  separatorBuilder: (_, _) => Container(
                    height: 0.5,
                    color: AppTheme.adaptive(context, const Color(0x14FFFFFF)),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  itemBuilder: (_, i) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    title: AppText(
                      widget.items[i].name,
                      style: TextStyle(
                        color: AppTheme.foreground(context, Colors.white),
                        fontSize: 14,
                      ),
                    ),
                    trailing: Switch(
                      value: _selected[i],
                      onChanged: (v) => setState(() => _selected[i] = v),
                      activeThumbColor: AppTheme.adaptive(
                        context,
                        Colors.white,
                      ),
                      activeTrackColor: AppTheme.adaptive(
                        context,
                        const Color(0x4DFFFFFF),
                      ),
                      inactiveThumbColor: AppTheme.adaptive(
                        context,
                        const Color(0x33FFFFFF),
                      ),
                      inactiveTrackColor: AppTheme.adaptive(
                        context,
                        const Color(0x14FFFFFF),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: selectedItems.isEmpty
                ? null
                : () {
                    Navigator.of(context).pop();
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => BulkQrDisplaySheet(items: selectedItems),
                    );
                  },
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                color: selectedItems.isEmpty
                    ? AppTheme.adaptive(context, const Color(0x33FFFFFF))
                    : AppTheme.adaptive(context, Colors.white),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Center(
                child: AppText(
                  'Generate QR Codes',
                  style: TextStyle(
                    color: selectedItems.isEmpty
                        ? AppTheme.foreground(context, const Color(0x4DFFFFFF))
                        : AppTheme.foreground(context, Colors.black),
                    fontSize: 15,
                    fontWeight: AppTypography.regular,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0xFF171717)),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppTheme.adaptiveBorder(
                    context,
                    const Color(0x14FFFFFF),
                  ),
                  width: 0.5,
                ),
              ),
              child: Center(
                child: AppText(
                  'Skip',
                  style: TextStyle(
                    color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays generated QR codes for multiple items with individual share buttons.
class BulkQrDisplaySheet extends StatelessWidget {
  const BulkQrDisplaySheet({super.key, required this.items});

  final List<InventoryItem> items;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.adaptive(context, Color(0xFF0A0A0A)),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          border: Border(
            top: BorderSide(
              color: AppTheme.adaptiveBorder(context, Color(0x14FFFFFF)),
              width: 0.5,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppTheme.adaptive(context, const Color(0x33FFFFFF)),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            AppText(
              'Your QR Codes',
              style: TextStyle(
                color: AppTheme.foreground(context, Colors.white),
                fontSize: 17,
                fontWeight: AppTypography.medium,
              ),
            ),
            const SizedBox(height: 6),
            AppText(
              'Print or save these to identify your items.',
              style: TextStyle(
                color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      _ItemQrCard(item: items[i]),
                      if (i < items.length - 1)
                        Container(
                          height: 0.5,
                          color: AppTheme.adaptive(
                            context,
                            const Color(0x14FFFFFF),
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: GlassControl(
                radius: 99,
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Center(
                    child: AppText(
                      'Done',
                      style: TextStyle(
                        color: AppTheme.textPrimary(context),
                        fontSize: 15,
                        fontWeight: AppTypography.regular,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemQrCard extends StatefulWidget {
  const _ItemQrCard({required this.item});
  final InventoryItem item;

  @override
  State<_ItemQrCard> createState() => _ItemQrCardState();
}

class _ItemQrCardState extends State<_ItemQrCard> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareAsImage() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/qr_${widget.item.itemId}.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: '${widget.item.displayName} — FindEZ',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Could not share QR. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: Container(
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
                        data: widget.item.itemId,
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
                        'Scan to find in FindEZ',
                        style: TextStyle(color: Color(0xFF999999), fontSize: 8),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          widget.item.displayName,
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                            fontWeight: AppTypography.regular,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (widget.item.location.isNotEmpty)
                          AppText(
                            widget.item.location,
                            style: TextStyle(
                              color: Color(0xFF666666),
                              fontSize: 12,
                            ),
                          ),
                        AppText(
                          'Qty: ${widget.item.quantity}',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 12,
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
                                fontWeight: AppTypography.regular,
                                letterSpacing: 0,
                              ),
                            ),
                            Spacer(),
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
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _sharing ? null : _shareAsImage,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0xFF171717)),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppTheme.adaptiveBorder(
                    context,
                    const Color(0x14FFFFFF),
                  ),
                  width: 0.5,
                ),
              ),
              child: _sharing
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        color: AppTheme.adaptive(context, Colors.white70),
                        strokeWidth: 1.5,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.share_outlined,
                          color: AppTheme.foreground(
                            context,
                            Color(0x73FFFFFF),
                          ),
                          size: 14,
                        ),
                        SizedBox(width: 6),
                        AppText(
                          'Share QR',
                          style: TextStyle(
                            color: AppTheme.foreground(
                              context,
                              Color(0x73FFFFFF),
                            ),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
