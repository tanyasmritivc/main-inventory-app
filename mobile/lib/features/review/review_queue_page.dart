import '../../core/ui/utility_page.dart';
import 'package:mobile/core/notification_visit.dart';
import '../../core/ui/content_loading.dart';
import '../chat/inventory_chat_button.dart';
import '../../core/account_refresh.dart';
import 'package:mobile/core/private_image.dart';
import '../../core/app_theme.dart';
import 'dart:async';
import '../profile/account_button.dart';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../scan/scan_evidence_panel.dart';
import '../notifications/notification_bell.dart';
import 'package:mobile/core/ui/app_text.dart';

/// Opens the existing review sheet for a freshly authorized notification target.
Future<void> showReviewDetail(
  BuildContext context, {
  required ApiClient api,
  required ReviewItem item,
  NotificationVisit? visit,
}) async {
  await showModalBottomSheet<_ReviewOutcome>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    builder: (_) => _ReviewDetailSheet(api: api, item: item, visit: visit),
  );
}

class ReviewQueuePage extends StatefulWidget {
  const ReviewQueuePage({
    super.key,
    required this.api,
    this.onInventoryMutated,
    this.location,
    this.embedded = false,
  });

  final ApiClient api;
  final String? location;
  final bool embedded;
  final VoidCallback? onInventoryMutated;

  @override
  State<ReviewQueuePage> createState() => _ReviewQueuePageState();
}

class _ReviewQueuePageState extends State<ReviewQueuePage> {
  late final AccountRefresh _accountRefresh;
  bool _loading = true;
  String? _error;
  List<ReviewItem> _items = const [];

  @override
  void dispose() {
    _accountRefresh.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _accountRefresh = AccountRefresh(
      refresh: () => _load(quiet: true),
      isActive: () =>
          mounted && (ModalRoute.of(context)?.isCurrent ?? true) && (!_loading),
    );
    unawaited(_load());
  }

  Future<void> _load({bool quiet = false}) async {
    if (!mounted) return;
    setState(() {
      if (!quiet) _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.getReviewItems();
      if (!mounted) return;
      setState(
        () => _items = result.items
            .where(
              (item) =>
                  widget.location == null || item.location == widget.location,
            )
            .toList(),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = describeError(error).$1);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(ReviewItem item) async {
    final outcome = await showModalBottomSheet<_ReviewOutcome>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      // Route drag dismissal bypasses PopScope. The handle below requests a
      // guarded close so pending saves and unsaved edits cannot be abandoned.
      enableDrag: false,
      builder: (_) => _ReviewDetailSheet(api: widget.api, item: item),
    );
    if (!mounted || outcome == null) return;
    setState(
      () => _items = _items.where((entry) => entry.id != item.id).toList(),
    );
    if (outcome == _ReviewOutcome.resolved) {
      widget.onInventoryMutated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('Item confirmed and added to Find.')),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: AppText('Capture dismissed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final queue = RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        key: widget.embedded ? const PageStorageKey('space-review') : null,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (!widget.embedded)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: UtilityHeading('Review'),
              ),
            ),
          _buildBody(),
        ],
      ),
    );
    if (widget.embedded) return queue;
    return UtilityPage(
      title: 'Review',
      floatingActionButton: InventoryChatButton(api: widget.api),
      actions: [
        NotificationBell(api: widget.api),
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
        AccountButton(api: widget.api),
      ],
      body: queue,
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: ContentLoading(),
      );
    }
    if (_error != null && _items.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.all(24),
        sliver: SliverList.list(
          children: [
            const SizedBox(height: 130),
            Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: AppTheme.foreground(context, Colors.white54),
            ),
            const SizedBox(height: 14),
            AppText(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: const AppText('Try again')),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.all(24),
        sliver: SliverList.list(
          children: [
            SizedBox(height: 130),
            Icon(
              Icons.check_circle_outline_rounded,
              size: 46,
              color: AppTheme.foreground(context, Color(0xFF30D158)),
            ),
            SizedBox(height: 16),
            AppText(
              'Nothing needs review',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: AppTypography.medium),
            ),
            SizedBox(height: 8),
            AppText(
              'Unknown items saved to this Space will appear here. Tap an item to edit its details.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.foreground(context, Colors.white60),
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
      sliver: SliverList.separated(
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '${_items.length} ${_items.length == 1 ? 'item saved' : 'items saved'}${widget.location == null ? '' : ' in ${widget.location}'} for review. Tap an item to edit.',
                    style: TextStyle(
                      color: AppTheme.foreground(context, Colors.white60),
                      height: 1.4,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Semantics(liveRegion: true, child: AppText(_error!)),
                    TextButton(
                      onPressed: _loading ? null : _load,
                      child: const AppText('Try again'),
                    ),
                  ],
                ],
              ),
            );
          }
          final item = _items[index - 1];
          final image = (item.imageUrl ?? '').trim();
          return Material(
            color: AppTheme.adaptive(context, const Color(0xFF171717)),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _open(item),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (image.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: PrivateImage(
                          image,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: AppTypography.medium,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          AppText(
                            item.scanEvidence?.reviewReasons.firstOrNull ??
                                'Confirm this item before saving.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.foreground(
                                context,
                                Colors.white60,
                              ),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.foreground(context, Colors.white38),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _ReviewOutcome { resolved, dismissed }

class _ReviewDetailSheet extends StatefulWidget {
  const _ReviewDetailSheet({required this.api, required this.item, this.visit});
  final NotificationVisit? visit;

  final ApiClient api;
  final ReviewItem item;

  @override
  State<_ReviewDetailSheet> createState() => _ReviewDetailSheetState();
}

class _ReviewDetailSheetState extends State<_ReviewDetailSheet> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _location;
  late final TextEditingController _brand;
  late final TextEditingController _partNumber;
  late int _quantity;
  late bool _quantityConfirmed;
  String _quantityInput = '';
  bool _saving = false;
  bool _confirmingClose = false;

  bool get _dirty =>
      _name.text != widget.item.name ||
      _category.text != widget.item.category ||
      _location.text != (widget.item.location ?? '') ||
      _brand.text != (widget.item.brand ?? '') ||
      _partNumber.text != (widget.item.partNumber ?? '') ||
      _quantityInput.isNotEmpty ||
      _quantity != widget.item.quantity.clamp(0, 100000) ||
      _quantityConfirmed != (widget.item.scanEvidence?.quantityMissing != true);

  Future<void> _requestClose() async {
    if (_saving || _confirmingClose) return;
    if (_dirty) {
      _confirmingClose = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const AppText('Discard changes?'),
          content: const AppText(
            'Your changes have not been saved. The original capture will stay in Review.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const AppText('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const AppText('Discard changes'),
            ),
          ],
        ),
      );
      _confirmingClose = false;
      if (!mounted || discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    widget.visit?.shown(context);
    _name = TextEditingController(text: widget.item.name);
    _category = TextEditingController(text: widget.item.category);
    _location = TextEditingController(text: widget.item.location ?? '');
    _brand = TextEditingController(text: widget.item.brand ?? '');
    _partNumber = TextEditingController(text: widget.item.partNumber ?? '');
    _quantity = widget.item.quantity.clamp(0, 100000);
    _quantityConfirmed = widget.item.scanEvidence?.quantityMissing != true;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _category,
      _location,
      _brand,
      _partNumber,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  ExtractedInventoryItem _draft() => ExtractedInventoryItem(
    name: _name.text.trim(),
    category: _category.text.trim(),
    quantity: _quantity,
    subcategory: widget.item.subcategory,
    brand: _brand.text.trim().isEmpty ? null : _brand.text.trim(),
    partNumber: _partNumber.text.trim().isEmpty
        ? null
        : _partNumber.text.trim(),
    barcode: widget.item.barcode,
    tags: widget.item.tags,
    confidence: widget.item.confidence,
    imageUrl: widget.item.imageUrl,
    sourceFrameUrl: widget.item.sourceFrameUrl,
    notes: widget.item.notes,
    location: _location.text.trim(),
    catalogMatch: widget.item.catalogMatch,
    scanEvidence: _quantityConfirmed
        ? widget.item.scanEvidence?.confirmedQuantity()
        : widget.item.scanEvidence,
    reviewId: widget.item.id,
    reviewStatus: widget.item.status,
  );

  Future<void> _resolve() async {
    widget.visit?.record('action_started');
    if (_saving || !widget.api.canEdit || !_quantityConfirmed) return;
    if (_name.text.trim().isEmpty ||
        _category.text.trim().isEmpty ||
        _location.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Name, category, and location are required.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.api.resolveReviewItem(
        reviewId: widget.item.id,
        item: _draft(),
      );
      if (!mounted) return;
      unawaited(HapticFeedback.successNotification());
      Navigator.of(context).pop(_ReviewOutcome.resolved);
    } on dio.DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _dismiss() async {
    if (_saving || !widget.api.canEdit) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Dismiss this capture?'),
        content: const AppText(
          'It will be removed from Review and will not be added to inventory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Dismiss'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.api.dismissReviewItem(reviewId: widget.item.id);
      if (mounted) Navigator.of(context).pop(_ReviewOutcome.dismissed);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = (widget.item.imageUrl ?? '').trim();
    final scrollHeading =
        MediaQuery.sizeOf(context).height < 500 ||
        MediaQuery.textScalerOf(context).scale(19) > 38;
    return PopScope(
      // Check current field values at the time of dismissal, even when an edit
      // and Back arrive before the next frame rebuilds this widget.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestClose());
      },
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.94,
        ),
        decoration: BoxDecoration(
          color: AppTheme.adaptive(context, Color(0xFF090909)),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) > 200) {
                  unawaited(_requestClose());
                }
              },
              child: SizedBox(
                width: double.infinity,
                height: 24,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(context, Colors.white24),
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
              child: Row(
                children: [
                  if (scrollHeading)
                    const Spacer()
                  else
                    Expanded(
                      child: AppText(
                        'Review capture',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: AppTypography.medium,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Close review',
                    onPressed: _saving ? null : _requestClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.viewInsetsOf(context).bottom + 20,
                ),
                children: [
                  if (scrollHeading) ...[
                    const AppText(
                      'Review capture',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: AppTypography.medium,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  AppText(
                    widget.api.canEdit
                        ? 'Correct anything uncertain, then add it to Find.'
                        : 'View-only access. Confirming or dismissing requires Editor access.',
                    style: TextStyle(
                      color: AppTheme.foreground(context, Colors.white60),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (image.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: PrivateImage(
                        image,
                        height: 210,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.item.scanEvidence != null) ...[
                    ScanEvidencePanel(
                      evidence: widget.item.scanEvidence!,
                      barcode: widget.item.barcode,
                      initiallyExpanded: true,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _field('Item name', _name),
                  _field('Category', _category),
                  Row(
                    children: [
                      Expanded(child: _field('Brand', _brand)),
                      const SizedBox(width: 10),
                      Expanded(child: _field('Part / model #', _partNumber)),
                    ],
                  ),
                  _field('Location', _location),
                  AppText(
                    'QUANTITY',
                    style: TextStyle(
                      color: AppTheme.foreground(context, Colors.white38),
                      fontSize: 11,
                      fontWeight: AppTypography.regular,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (widget.item.scanEvidence?.quantityMissing == true)
                    TextFormField(
                      enabled: !_saving && widget.api.canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Quantity needed',
                        hintText: 'Enter the number of individual items',
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) => setState(() {
                        _quantityInput = value;
                        final n = int.tryParse(value);
                        _quantityConfirmed = n != null && n >= 0 && n <= 100000;
                        if (_quantityConfirmed) _quantity = n!;
                      }),
                    )
                  else
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Decrease quantity',
                          onPressed:
                              _saving || !widget.api.canEdit || _quantity == 0
                              ? null
                              : () => setState(() => _quantity--),
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: AppText(
                            '$_quantity',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: AppTypography.regular,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Increase quantity',
                          onPressed:
                              _saving ||
                                  !widget.api.canEdit ||
                                  _quantity >= 100000
                              ? null
                              : () => setState(() => _quantity++),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed:
                        _saving || !widget.api.canEdit || !_quantityConfirmed
                        ? null
                        : _resolve,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: const AppText('Confirm and add to Find'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _saving || !widget.api.canEdit ? null : _dismiss,
                    child: const AppText('Dismiss capture'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        enabled: widget.api.canEdit && !_saving,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label),
        style: AppTypography.bodyStyleOf(context),
      ),
    );
  }
}
