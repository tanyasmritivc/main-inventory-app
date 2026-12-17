import 'package:mobile/core/ui/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/api_error.dart';
import '../../core/place_session.dart';
import '../../core/ui/native_menu_button.dart';
import '../../core/ui/native_presentation.dart';
import '../sharing/review_invitation_page.dart';
import '../sharing/invitation_navigation.dart';

/// The only cross-organization navigation control. Children never populate it.
class OrganizationPill extends StatefulWidget {
  const OrganizationPill({
    super.key,
    required this.api,
    required this.id,
    required this.name,
    required this.onSelected,
    this.labelStyle,
    this.accountName,
    this.onAccount,
    this.glass = false,
  });
  final TextStyle? labelStyle;
  final String? accountName;
  final VoidCallback? onAccount;
  final bool glass;
  final ApiClient api;
  final String? id;
  final String name;
  final Future<void> Function(String?) onSelected;
  @override
  State<OrganizationPill> createState() => _OrganizationPillState();
}

class _OrganizationPillState extends State<OrganizationPill> {
  bool _busy = false, _loading = false;
  Future<void> _open() async {
    if (_busy) return;
    final account = widget.api.accountId;
    setState(() {
      _busy = true;
      _loading = true;
    });
    try {
      final result = await widget.api.collaboration('/organizations');
      if (!mounted || widget.api.accountId != account) return;
      final organizations =
          placeRows(
            result['organizations'],
          ).where((org) => org['is_personal'] != true).toList()..sort(
            (a, b) => a['name'].toString().toLowerCase().compareTo(
              b['name'].toString().toLowerCase(),
            ),
          );
      setState(() => _loading = false);
      final box = context.findRenderObject()! as RenderBox;
      final overlay =
          Navigator.of(context).overlay!.context.findRenderObject()!
              as RenderBox;
      final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
      String? value;
      value = await showMenu<String>(
        context: context,
        position: RelativeRect.fromRect(
          Rect.fromLTWH(
            origin.dx,
            origin.dy + box.size.height + 6,
            box.size.width,
            0,
          ),
          Offset.zero & overlay.size,
        ),
        constraints: BoxConstraints(
          minWidth: (overlay.size.width - 48).clamp(0, 300),
          maxWidth: (overlay.size.width - 48).clamp(0, 300),
          maxHeight: overlay.size.height * .55,
        ),
        menuPadding: const EdgeInsets.symmetric(vertical: 8),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.glass ? 24 : 16),
        ),
        items: [
          for (final org in organizations)
            PopupMenuItem(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              value: 'org:${org['organization_id']}',
              child: _row(
                org['name'].toString(),
                org['organization_id'] == widget.id,
              ),
            ),
          if (organizations.isNotEmpty) const PopupMenuDivider(height: 8),
          PopupMenuItem(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            value: 'personal',
            child: _row('Personal', widget.id == null),
          ),
          const PopupMenuDivider(height: 8),
          PopupMenuItem(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            value: 'new',
            child: _menuLabel('New organization', CupertinoIcons.plus),
          ),
          PopupMenuItem(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            value: 'invite',
            child: _menuLabel('Review invitation', CupertinoIcons.envelope),
          ),
          if (widget.onAccount != null)
            PopupMenuItem(
              value: 'settings',
              child: _menuLabel(
                '${widget.accountName?.trim().isNotEmpty == true ? widget.accountName : 'Profile'} · Settings',
                CupertinoIcons.person_circle,
              ),
            ),
        ],
      );
      if (!mounted || value == null || widget.api.accountId != account) return;
      if (value == 'settings') {
        widget.onAccount?.call();
        return;
      }
      if (value == 'invite') {
        final result = await Navigator.of(context).push<Map<String, dynamic>>(
          MaterialPageRoute(
            builder: (_) => ReviewInvitationPage(api: widget.api),
          ),
        );
        if (mounted && widget.api.accountId == account) {
          openInvitationResult(context, widget.api, result);
        }
      } else if (value == 'new') {
        final id = await _create();
        if (mounted && id != null && widget.api.accountId == account) {
          await widget.onSelected(id);
        }
      } else {
        await widget.onSelected(
          value == 'personal' ? null : value.substring(4),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeError(e).$1)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  Widget _menuLabel(String name, IconData icon) => widget.glass
      ? Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 14),
            Expanded(child: Text(name, style: const TextStyle(fontSize: 15))),
          ],
        )
      : Text(name);

  Widget _row(String name, bool selected) => Row(
    children: [
      if (widget.glass) ...[
        CircleAvatar(
          radius: 14,
          backgroundColor: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: .14),
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: AppTypography.regular,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
      Expanded(
        child: Text(
          name,
          style: TextStyle(fontSize: 15, fontWeight: AppTypography.medium),
        ),
      ),
      if (selected)
        const Padding(
          padding: EdgeInsets.only(left: 12),
          child: Icon(Icons.check, size: 18),
        ),
    ],
  );

  Future<String?> _create() async {
    final text = TextEditingController();
    bool saving = false;
    Object? error;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Future<void> save() async {
            if (saving || text.text.trim().isEmpty) return;
            update(() {
              saving = true;
              error = null;
            });
            try {
              final response = await widget.api.collaboration(
                '/organizations',
                method: 'POST',
                data: {'name': text.text.trim()},
              );
              final id = response['organization']?['organization_id'];
              if (id is! String || id.isEmpty) {
                throw const FormatException(
                  'Organization creation could not be confirmed.',
                );
              }
              if (context.mounted) Navigator.pop(context, id);
            } catch (e) {
              if (context.mounted) {
                update(() {
                  error = e;
                  saving = false;
                });
              }
            }
          }

          return PopScope(
            canPop: !saving,
            child: AlertDialog(
              title: const Text('New organization'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: text,
                      enabled: !saving,
                      autofocus: true,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Organization name',
                        hintText: 'e.g. FindEZ AI',
                      ),
                      onChanged: (_) => update(() {}),
                      onSubmitted: (_) => save(),
                    ),
                    if (error != null) Text(describeError(error!).$1),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: saving || text.text.trim().isEmpty ? null : save,
                  child: Text(saving ? 'Creating...' : 'Create'),
                ),
              ],
            ),
          );
        },
      ),
    );
    // Controllers outlive the dialog's closing animation.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    text.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.glass && widget.onAccount != null) {
      final initial = widget.name.isEmpty
          ? '?'
          : widget.name.characters.first.toUpperCase();
      final label = 'Switch organization. Current: ${widget.name}';
      if (usesNativePresentation) {
        return NativeToolbarButton(
          monogram: initial,
          label: label,
          onPressed: _busy ? null : _open,
          loading: _loading,
        );
      }
      final colors = Theme.of(context).colorScheme;
      return Semantics(
        button: true,
        enabled: !_busy,
        onTap: _busy ? null : _open,
        label: label,
        child: ExcludeSemantics(
          child: IconButton(
            tooltip: 'Switch organization',
            onPressed: _busy ? null : _open,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(44),
              backgroundColor: colors.onSurface.withValues(alpha: .10),
              side: BorderSide(color: colors.onSurface.withValues(alpha: .16)),
            ),
            icon: _loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  )
                : Text(initial, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      );
    }
    final button = _button(context);
    if (!widget.glass) return button;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: dark ? const Color(0xFF202020) : AppTheme.lightSurface,
        border: Border.all(
          color: highContrast
              ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .5)
              : dark
              ? const Color(0xFF383838)
              : AppTheme.lightBorder,
          width: 1,
        ),
        boxShadow: highContrast
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? .2 : .06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: highContrast
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, .18, 1],
                  colors: [
                    Colors.white.withValues(alpha: dark ? .035 : .5),
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
        ),
        child: button,
      ),
    );
  }

  Widget _button(BuildContext context) => Semantics(
    container: true,
    label: 'Switch organization. Current: ${widget.name}',
    button: true,
    enabled: !_loading,
    onTap: _loading ? null : _open,
    child: ExcludeSemantics(
      child: OutlinedButton(
        onPressed: _loading ? null : _open,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: Size(0, widget.glass ? 44 : 40),
          side: widget.glass ? BorderSide.none : null,
          backgroundColor: widget.glass ? Colors.transparent : null,
          shape: const StadiumBorder(),
          foregroundColor: Theme.of(context).colorScheme.onSurface,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.glass) ...[
              CircleAvatar(
                radius: 13,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .18),
                child: Text(
                  widget.name.isEmpty
                      ? '?'
                      : widget.name.characters.first.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: AppTypography.regular,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (widget.onAccount == null)
              Flexible(
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      widget.labelStyle ??
                      const TextStyle(
                        fontSize: 13,
                        fontWeight: AppTypography.regular,
                      ),
                ),
              ),
            const SizedBox(width: 6),
            if (_loading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              )
            else
              const Icon(Icons.expand_more, size: 18),
          ],
        ),
      ),
    ),
  );
}
