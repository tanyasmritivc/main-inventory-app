import '../../core/ui/utility_page.dart';
import '../../core/ui/native_presentation.dart';
import '../chat/inventory_chat_button.dart';
import '../../core/account_refresh.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/app_theme.dart';
import 'package:mobile/core/ui/app_text.dart';

class CheckoutPage extends StatefulWidget {
  final ApiClient api;
  final VoidCallback? onLoaded;
  const CheckoutPage({required this.api, this.onLoaded, super.key});
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final AccountRefresh _accountRefresh;
  List<Map<String, dynamic>> _checkouts = [];
  bool _loading = true;
  String? _error;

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
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!mounted) return;
    setState(() {
      if (!quiet) _loading = true;
      _error = null;
    });
    try {
      final checkouts = await widget.api.getActiveCheckouts();
      if (!mounted) return;
      setState(() {
        _checkouts = checkouts;
        _loading = false;
      });
      widget.onLoaded?.call();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = friendlyApiError(e, fallback: 'Could not load loans.');
        });
      }
    }
  }

  Future<void> _returnItem(String checkoutId, String itemName) async {
    final confirmed = await showAppConfirmation(
      context,
      title: 'Return Item',
      message: 'Mark "$itemName" as returned?',
      confirmLabel: 'Return',
      destructive: false,
    );
    if (!mounted || !confirmed) return;
    try {
      await widget.api.returnItem(checkoutId: checkoutId);
      unawaited(_load());
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText('$itemName returned')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Failed to return item. Try again.')),
        );
      }
    }
  }

  String _timeAgo(String? dateStr) {
    if (dateStr == null) return '';
    final dt = DateTime.tryParse(dateStr);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Color _avatarColor(String name) {
    final colors = [
      AppTheme.adaptive(context, const Color(0xFF6997DD)),
      AppTheme.adaptive(context, const Color(0xFF30D158)),
      AppTheme.adaptive(context, const Color(0xFFFF9F0A)),
      AppTheme.adaptive(context, const Color(0xFFFF375F)),
      AppTheme.adaptive(context, const Color(0xFF6997DD)),
      AppTheme.adaptive(context, const Color(0xFF6997DD)),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return UtilityPage(
      title: 'Check-Out Tracker',
      floatingActionButton: InventoryChatButton(api: widget.api),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_outlined),
          onPressed: _loading ? null : _load,
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            const UtilityHeading('Check-Out Tracker'),
            if (_error != null) ...[
              Text(_error!),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ] else if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_checkouts.isEmpty)
              const UtilityEmpty(
                icon: Icons.check_circle_outline,
                title: 'Nothing checked out',
                message:
                    "Check out items from an item's detail view. Your team can see loans from shared Spaces here.",
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder(context)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_horiz,
                      color: AppTheme.textSecondary(context),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppText(
                        '${_checkouts.length} item${_checkouts.length != 1 ? 's' : ''} checked out',
                        style: TextStyle(
                          color: AppTheme.textPrimary(context),
                          fontSize: 14,
                          fontWeight: AppTypography.regular,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...() {
                final myCheckouts = _checkouts
                    .where((c) => c['from_teammate'] != true)
                    .toList();
                final teamCheckouts = _checkouts
                    .where((c) => c['from_teammate'] == true)
                    .toList();
                return [
                  if (myCheckouts.isNotEmpty) ...[
                    _buildSectionHeader('MY CHECKOUTS'),
                    ...myCheckouts.map(_buildCheckoutCard),
                  ],
                  if (teamCheckouts.isNotEmpty) ...[
                    _buildSectionHeader('TEAM CHECKOUTS'),
                    ...teamCheckouts.map(_buildCheckoutCard),
                  ],
                ];
              }(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: AppText(
      title,
      style: TextStyle(
        color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
        fontSize: 10,
        fontWeight: AppTypography.regular,
        letterSpacing: 0,
      ),
    ),
  );

  Widget _buildCheckoutCard(Map<String, dynamic> checkout) {
    final itemData = checkout['items'] as Map<String, dynamic>? ?? {};
    final itemName = itemData['name'] as String? ?? 'Unknown item';
    final location = (checkout['space_name'] as String?)?.isNotEmpty == true
        ? checkout['space_name'] as String
        : (itemData['location'] as String? ?? '');
    final checkedOutBy = checkout['checked_out_by'] as String? ?? '';
    final checkedOutAt = checkout['checked_out_at'] as String?;
    final due = DateTime.tryParse(
      checkout['due_back_at'] as String? ?? '',
    )?.toLocal();
    final checkoutId = checkout['checkout_id'] as String? ?? '';
    final now = DateTime.now();
    final overdue = due != null && due.isBefore(now);
    final dueSoon =
        due != null &&
        !overdue &&
        due.difference(now) <= const Duration(days: 1);
    final isTeammate = checkout['from_teammate'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: overdue
            ? AppTheme.adaptive(context, const Color(0x0AEF4444))
            : AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: overdue
              ? AppTheme.adaptive(context, const Color(0x33EF4444))
              : AppTheme.cardBorder(context),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _avatarColor(checkedOutBy),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: AppText(
                checkedOutBy.isNotEmpty ? checkedOutBy[0].toUpperCase() : '?',
                style: TextStyle(
                  color: AppTheme.foreground(context, Colors.white),
                  fontWeight: AppTypography.regular,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  itemName,
                  style: TextStyle(
                    color: AppTheme.textPrimary(context),
                    fontSize: 14,
                    fontWeight: AppTypography.medium,
                  ),
                ),
                const SizedBox(height: 2),
                AppText(
                  'Checked out by $checkedOutBy · ${_timeAgo(checkedOutAt)}',
                  style: TextStyle(
                    color: AppTheme.textSecondary(context),
                    fontSize: 12,
                  ),
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.adaptive(
                        context,
                        const Color(0xFF171717),
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppTheme.adaptiveBorder(
                          context,
                          const Color(0x14FFFFFF),
                        ),
                      ),
                    ),
                    child: AppText(
                      location,
                      style: TextStyle(
                        color: AppTheme.foreground(context, Color(0x73FFFFFF)),
                        fontSize: 10,
                        fontWeight: AppTypography.regular,
                      ),
                    ),
                  ),
                ],
                if (isTeammate)
                  Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: AppText(
                      '👥 From shared space',
                      style: TextStyle(
                        color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (due != null)
                  AppText(
                    '${overdue ? "Overdue" : "Due back"} · ${MaterialLocalizations.of(context).formatShortDate(due)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(due), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}',
                    style: TextStyle(
                      color: overdue
                          ? Theme.of(context).colorScheme.error
                          : dueSoon
                          ? (AppTheme.isDark(context)
                                ? const Color(0xFFF0B45C)
                                : const Color(0xFF9A5B10))
                          : AppTheme.textSecondary(context),
                      fontSize: 11,
                      fontWeight: AppTypography.regular,
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _returnItem(checkoutId, itemName),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.cardBorder(context)),
              ),
              child: AppText(
                'Return',
                style: TextStyle(
                  color: AppTheme.textPrimary(context),
                  fontSize: 12,
                  fontWeight: AppTypography.regular,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
