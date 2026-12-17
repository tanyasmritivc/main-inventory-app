import 'dart:async';
import '../../core/ui/native_presentation.dart';
import '../../core/ui/glass_control.dart';
import 'open_scanned_item.dart';
import '../../core/label_link.dart';
import 'label_link_page.dart';
import '../../core/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/api_client.dart';
import '../../core/inventory_cache.dart';
import '../../core/api_error.dart';
import 'confirm_scan_sheet.dart';
import 'upload_photo_flow.dart';
import 'package:mobile/core/ui/app_text.dart';

Future<String?> scanBarcodeForDraft(BuildContext context) =>
    Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _SpaceBarcodeScannerPage()),
    );

Future<void> runSpaceBarcodeFlow({
  required BuildContext context,
  required ApiClient api,
  required String preselectedSpace,
  required Future<void> Function() onItemsSaved,
  String? detectedBarcode,
  String? shareId,
  String permission = 'edit',
}) async {
  final barcode =
      detectedBarcode ??
      await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const _SpaceBarcodeScannerPage()),
      );
  if (barcode == null || barcode.trim().isEmpty || !context.mounted) return;
  final scanCode = barcode.trim();

  BarcodeLookupResult lookup;
  try {
    final uri = Uri.tryParse(scanCode);
    if (shareId == null && uri != null) {
      final label = LabelLink.fromBarcode(uri);
      if (label != null) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => LabelLinkPage(
              link: label,
              api: api,
              permission: permission,
              onItemUpdated: () => unawaited(onItemsSaved()),
            ),
          ),
        );
        return;
      }
    }
    lookup = await api.barcodeLookup(barcode: scanCode);
    if (!context.mounted) return;
    if (lookup.foundInInventory) {
      await openScannedItem(
        context,
        api,
        lookup.existingItem?['item_id']?.toString() ?? '',
        shareId: shareId,
        permission: permission,
        onItemUpdated: () => unawaited(onItemsSaved()),
      );
      return;
    }
    if (lookup.name == 'Unknown QR Code') {
      throw const AskRequestException('This item is no longer available here.');
    }
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    return;
  }
  if (!context.mounted) return;

  final name = (lookup.name ?? '').trim();
  final isUnknown = name.isEmpty || name.toLowerCase().startsWith('unknown');
  if (isUnknown) {
    final action = await _chooseUnknownBarcodeAction(context);
    if (!context.mounted) return;
    if (action == 'label') {
      await runUploadPhotoFlow(
        context: context,
        api: api,
        preselectedSpace: preselectedSpace,
        barcodeToAssociate: scanCode,
        shareId: shareId,
        permission: permission,
        onItemsSaved: onItemsSaved,
      );
      return;
    }
    if (action != 'manual') return;
  }

  final items = [
    ExtractedInventoryItem(
      name: isUnknown ? '' : name,
      category: (lookup.category ?? '').trim().isEmpty
          ? 'Other'
          : lookup.category!.trim(),
      quantity: 1,
      brand: (lookup.brand ?? '').trim().isEmpty ? null : lookup.brand!.trim(),
      partNumber: (lookup.model ?? '').trim().isEmpty
          ? null
          : lookup.model!.trim(),
      barcode: scanCode,
      imageUrl: lookup.imageUrl,
      location: preselectedSpace,
    ),
  ];
  final confirmed = await showModalBottomSheet<List<ExtractedInventoryItem>>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ConfirmScanSheet(
      items: items,
      defaultLocation: preselectedSpace,
      existingItems: InventoryCache.forContext(api.cacheKey),
    ),
  );
  if (confirmed == null || confirmed.isEmpty || !context.mounted) return;

  final payload = confirmed
      .map(
        (item) => ExtractedInventoryItem(
          name: item.name.trim(),
          category: item.category.trim().isEmpty
              ? 'Other'
              : item.category.trim(),
          quantity: item.quantity,
          subcategory: item.subcategory,
          brand: item.brand,
          partNumber: item.partNumber,
          barcode: item.barcode,
          tags: item.tags,
          confidence: item.confidence,
          imageUrl: item.imageUrl,
          sourceFrameUrl: item.sourceFrameUrl,
          notes: item.notes,
          location: preselectedSpace,
          catalogMatch: item.catalogMatch,
        ),
      )
      .where((item) => item.name.isNotEmpty)
      .toList();
  if (payload.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: AppText('Name is required.')));
    return;
  }

  try {
    final result = await api.bulkCreateInventory(items: payload);
    if (!context.mounted) return;
    if (result.inserted.isEmpty) {
      final reason = result.failures.isNotEmpty
          ? (result.failures.first['reason'] ?? 'Could not save this item.')
                .toString()
          : 'Could not save this item.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(reason)));
      return;
    }
    await onItemsSaved();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: AppText(
          'Saved ${result.inserted.first.name} to $preselectedSpace',
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
  }
}

Future<String?> _chooseUnknownBarcodeAction(BuildContext context) async {
  if (usesNativePresentation) {
    final result = await NativePresentation.show(
      context,
      model: const {
        'kind': 'actionSheet',
        'title': 'Unknown barcode',
        'message':
            'Photograph the product label so FindEZ can read its manufacturer and part number.',
        'actions': [
          {'id': 'label', 'title': 'Scan Product Label'},
          {'id': 'manual', 'title': 'Enter details manually'},
        ],
      },
    );
    if (context.mounted && result?['error'] is String) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result!['error'] as String)));
    }
    return result?['action'] as String?;
  }
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppTheme.adaptive(context, const Color(0xFF1C1C1E)),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              'Unknown barcode',
              style: TextStyle(
                color: AppTheme.foreground(ctx, Colors.white),
                fontSize: 21,
                fontWeight: AppTypography.medium,
              ),
            ),
            const SizedBox(height: 8),
            AppText(
              'Photograph the product label so FindEZ can read its manufacturer and part number.',
              style: TextStyle(
                color: AppTheme.foreground(ctx, Color(0x99FFFFFF)),
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, 'label'),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const AppText('Scan Product Label'),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx, 'manual'),
                child: const AppText('Enter details manually'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SpaceBarcodeScannerPage extends StatefulWidget {
  const _SpaceBarcodeScannerPage();

  @override
  State<_SpaceBarcodeScannerPage> createState() =>
      _SpaceBarcodeScannerPageState();
}

class _SpaceBarcodeScannerPageState extends State<_SpaceBarcodeScannerPage> {
  late final MobileScannerController _controller;
  bool _returned = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(formats: const [BarcodeFormat.all]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            label: 'Scan barcode. Center the barcode inside the frame.',
            child: MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                if (_returned || capture.barcodes.isEmpty) return;
                final value = capture.barcodes.first.rawValue?.trim();
                if (value == null || value.isEmpty) return;
                _returned = true;
                Navigator.of(context).pop(value);
              },
            ),
          ),
          const IgnorePointer(
            child: Center(
              child: FractionallySizedBox(
                widthFactor: .72,
                child: AspectRatio(
                  aspectRatio: 1.65,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.fromBorderSide(
                        BorderSide(color: Colors.white, width: 2),
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(18)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: GlassControl(radius: 30, child: BackButton()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
