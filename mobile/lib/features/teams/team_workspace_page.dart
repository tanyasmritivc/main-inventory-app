import '../../core/ui/content_loading.dart';
import 'package:mobile/core/private_image.dart';
import 'team_categories.dart';
import '../../core/app_theme.dart';
import '../inventory/space_icon_picker.dart';
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api_client.dart';
import '../../core/api_error.dart';
import '../../core/low_stock_prefs.dart';
import '../../core/ui/app_colors.dart';
import '../../core/ui/member_avatar.dart';
import '../../core/ui/glass_fab.dart';
import '../inventory/inventory_page.dart';
import 'team_board_page.dart';
import 'team_documents_page.dart';
import 'package:mobile/core/ui/app_text.dart';

class TeamWorkspacePage extends StatefulWidget {
  const TeamWorkspacePage({
    super.key,
    required this.api,
    required this.initialTeamId,
  });

  final ApiClient api;
  final String? initialTeamId;

  @override
  State<TeamWorkspacePage> createState() => _TeamWorkspacePageState();
}

class _TeamWorkspacePageState extends State<TeamWorkspacePage>
    with WidgetsBindingObserver {
  static const _refreshInterval = Duration(seconds: 15);

  Map<String, dynamic>? _team;
  List<Map<String, dynamic>> _spaces = const [];
  String _role = 'viewer';
  bool _loading = true;
  bool _loadInProgress = false;
  String? _error;
  Timer? _refreshTimer;

  bool get _canEdit => _role != 'viewer';
  bool get _canManage => _role == 'owner' || _role == 'mentor';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        unawaited(_load(showLoading: false));
      }
    });
  }

  Future<void> _load({bool showLoading = true}) async {
    if (_loadInProgress) return;
    final teamId = widget.initialTeamId;
    if (teamId == null || teamId.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'This team is unavailable.';
      });
      return;
    }
    _loadInProgress = true;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        widget.api.getTeamWorkspace(teamId),
        widget.api.getTeamSpaces(teamId),
      ]);
      if (!mounted) return;
      setState(() {
        _team = Map<String, dynamic>.from(results[0]['team'] ?? const {});
        _role = results[0]['role']?.toString() ?? 'viewer';
        _spaces = List<Map<String, dynamic>>.from(
          results[1]['spaces'] ?? const [],
        );
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      if (showLoading) {
        setState(() {
          _error = describeError(error).$1;
          _loading = false;
        });
      }
    } finally {
      _loadInProgress = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_load(showLoading: false));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _addSpace() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canManage)
              ListTile(
                leading: const Icon(CupertinoIcons.add_circled),
                title: const AppText('Create Team Space'),
                subtitle: const AppText(
                  'Create a new Space owned by the team owner',
                ),
                onTap: () => Navigator.pop(context, 'create'),
              ),
            if (_canEdit)
              ListTile(
                leading: const Icon(CupertinoIcons.link),
                title: const AppText('Add Existing Space'),
                subtitle: const AppText(
                  'Link a Space you own without moving or deleting it',
                ),
                onTap: () => Navigator.pop(context, 'attach'),
              ),
          ],
        ),
      ),
    );
    if (choice == 'create') await _createSpace();
    if (choice == 'attach') await _attachSpace();
  }

  Future<void> _createSpace() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Create Team Space'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Workshop'),
          style: AppTypography.bodyStyleOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const AppText('Create'),
          ),
        ],
      ),
    );
    if (name == null) return;
    await _runWrite(
      () => widget.api.createTeamSpace(widget.initialTeamId!, name),
    );
  }

  Future<void> _attachSpace() async {
    try {
      final owned = await widget.api.listSpaces();
      final linked = _spaces.map((space) => space['id']?.toString()).toSet();
      final available = owned
          .where((space) => !linked.contains(space['id']?.toString()))
          .toList();
      if (!mounted) return;
      if (available.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('You have no unlinked Spaces to add.'),
          ),
        );
        return;
      }
      final spaceId = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(title: AppText('Add Existing Space')),
              for (final space in available)
                ListTile(
                  title: AppText(space['name']?.toString() ?? 'Space'),
                  subtitle: AppText('${space['item_count'] ?? 0} items'),
                  onTap: () => Navigator.pop(context, space['id']?.toString()),
                ),
            ],
          ),
        ),
      );
      if (spaceId == null) return;
      await _runWrite(
        () => widget.api.attachTeamSpace(widget.initialTeamId!, spaceId),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _runWrite(Future<dynamic> Function() action) async {
    try {
      await action();
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _copyJoinCode() async {
    final code = _team?['join_code']?.toString().trim() ?? '';
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: AppText('Team join code copied')));
  }

  Future<void> _shareInvite() async {
    try {
      final invite = await widget.api.getTeamInvite(widget.initialTeamId!);
      final teamName = invite['team_name']?.toString() ?? 'my team';
      final inviteUrl = invite['invite_url']?.toString() ?? '';
      final code = invite['join_code']?.toString() ?? '';
      if (inviteUrl.isEmpty) throw StateError('Invitation link unavailable');
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          subject: 'Join $teamName on FindEZ',
          text: 'Join $teamName on FindEZ.\n$inviteUrl\n\nJoin code: $code',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _emailInvite() async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Invite by email'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          decoration: const InputDecoration(hintText: 'name@example.com'),
          onSubmitted: (value) {
            if (value.trim().contains('@')) Navigator.pop(context, value);
          },
          style: AppTypography.bodyStyleOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.contains('@')) Navigator.pop(context, value);
            },
            child: const AppText('Send'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null) return;
    try {
      await widget.api.emailTeamInvite(widget.initialTeamId!, email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: AppText('Invitation sent to ${email.trim()}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _resetInviteCode() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Reset invite code?'),
        content: const AppText(
          'The current code will stop working immediately. Existing members keep their access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Reset Code'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final code = await widget.api.rotateTeamJoinCode(widget.initialTeamId!);
      if (!mounted) return;
      setState(() => _team = {...?_team, 'join_code': code});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: AppText('Old invite code revoked')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _deleteTeam() async {
    final name = _team?['name']?.toString() ?? 'this team';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Delete Team?'),
        content: AppText(
          '“$name” and its Board, People, and Activity will be permanently deleted. Linked Spaces and their items will remain in their owners’ accounts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: AppText(
              'Delete Team',
              style: TextStyle(
                color: AppTheme.foreground(context, AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteTeam(widget.initialTeamId!);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _leaveTeam() async {
    final name = _team?['name']?.toString() ?? 'this team';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Leave Team?'),
        content: AppText(
          'You will lose access to “$name”, its Team Board, and its linked Spaces. Your own Spaces and items will remain yours.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: AppText(
              'Leave Team',
              style: TextStyle(
                color: AppTheme.foreground(context, AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.leaveTeam(widget.initialTeamId!);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _team?['name']?.toString() ?? 'Team';
    return Scaffold(
      appBar: AppBar(
        title: AppText(name),
        actions: [
          if (!_loading && _error == null)
            PopupMenuButton<String>(
              tooltip: 'Team settings',
              onSelected: (value) {
                if (value == 'reset_code') unawaited(_resetInviteCode());
                if (value == 'delete') unawaited(_deleteTeam());
                if (value == 'leave') unawaited(_leaveTeam());
              },
              itemBuilder: (context) => [
                if (_canManage)
                  const PopupMenuItem(
                    value: 'reset_code',
                    child: AppText('Reset Invite Code'),
                  ),
                if (_role == 'owner')
                  PopupMenuItem(
                    value: 'delete',
                    child: AppText(
                      'Delete Team',
                      style: TextStyle(
                        color: AppTheme.foreground(context, AppColors.danger),
                      ),
                    ),
                  ),
                if (_role != 'owner')
                  PopupMenuItem(
                    value: 'leave',
                    child: AppText(
                      'Leave Team',
                      style: TextStyle(
                        color: AppTheme.foreground(context, AppColors.danger),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: _loading
          ? const ContentLoading()
          : _error != null
          ? _WorkspaceMessage(
              title: 'Couldn’t load workspace',
              message: _error!,
              action: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
                children: [
                  AppText(
                    '${teamCategoryLabel(_team?['program']?.toString(), _team?['custom_category']?.toString())} · ${_roleLabel(_role)}',
                    style: TextStyle(
                      color: AppTheme.foreground(context, AppColors.muted),
                    ),
                  ),
                  if (_canManage &&
                      (_team?['join_code']?.toString().isNotEmpty ??
                          false)) ...[
                    const SizedBox(height: 16),
                    _InviteCodeCard(
                      code: _team!['join_code'].toString(),
                      onCopy: _copyJoinCode,
                      onShare: _shareInvite,
                      onEmail: _emailInvite,
                    ),
                  ],
                  const SizedBox(height: 20),
                  _WorkspaceRow(
                    icon: CupertinoIcons.archivebox,
                    title: 'Spaces',
                    subtitle: _spaces.isEmpty
                        ? 'No Team Spaces yet'
                        : '${_spaces.length} Team ${_spaces.length == 1 ? 'Space' : 'Spaces'}',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _TeamSpacesPage(
                          api: widget.api,
                          teamId: widget.initialTeamId!,
                          teamName: name,
                          initialSpaces: _spaces,
                          role: _role,
                          onAdd: _addSpace,
                        ),
                      ),
                    ).then((_) => _load()),
                  ),
                  _WorkspaceRow(
                    icon: CupertinoIcons.check_mark_circled,
                    title: 'Board',
                    subtitle: 'Tasks, part requests, and readiness',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TeamBoardPage(
                          api: widget.api,
                          initialTeamId: widget.initialTeamId,
                        ),
                      ),
                    ),
                  ),
                  _WorkspaceRow(
                    icon: CupertinoIcons.person_2,
                    title: 'People',
                    subtitle: 'Members, roles, and team code',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _TeamPeoplePage(
                          api: widget.api,
                          teamId: widget.initialTeamId!,
                          joinCode: _team?['join_code']?.toString() ?? '',
                          currentRole: _role,
                          onCopyCode: _copyJoinCode,
                          onShareInvite: _shareInvite,
                          onEmailInvite: _emailInvite,
                        ),
                      ),
                    ),
                  ),
                  _WorkspaceRow(
                    icon: CupertinoIcons.doc_on_doc,
                    title: 'Documents',
                    subtitle: 'Shared files and references',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TeamDocumentsPage(
                          api: widget.api,
                          teamId: widget.initialTeamId!,
                        ),
                      ),
                    ),
                  ),
                  _WorkspaceRow(
                    icon: CupertinoIcons.clock,
                    title: 'Activity',
                    subtitle: 'Recent Space and inventory changes',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _TeamActivityPage(
                          api: widget.api,
                          teamId: widget.initialTeamId!,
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

class _WorkspaceRow extends StatelessWidget {
  const _WorkspaceRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: AppTheme.adaptive(context, const Color(0xFF19191B)),
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        leading: Icon(
          icon,
          color: AppTheme.accentForeground(context),
          size: 23,
        ),
        title: AppText(
          title,
          style: const TextStyle(fontWeight: AppTypography.medium),
        ),
        subtitle: AppText(subtitle),
        trailing: Icon(
          CupertinoIcons.chevron_forward,
          color: AppTheme.foreground(context, AppColors.muted),
          size: 16,
        ),
        onTap: onTap,
      ),
    ),
  );
}

class _InviteCodeCard extends StatelessWidget {
  const _InviteCodeCard({
    required this.code,
    required this.onCopy,
    required this.onShare,
    required this.onEmail,
  });

  final String code;
  final Future<void> Function() onCopy;
  final Future<void> Function() onShare;
  final Future<void> Function() onEmail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        color: AppTheme.accentTint(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.adaptive(
            context,
            AppColors.accent.withValues(alpha: .30),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.person_badge_plus,
            color: AppTheme.accentForeground(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'TEAM INVITE CODE',
                  style: TextStyle(
                    color: AppTheme.foreground(context, AppColors.muted),
                    fontSize: 11,
                    fontWeight: AppTypography.regular,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                AppText(
                  code,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: AppTypography.regular,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Invite members',
            icon: const Icon(CupertinoIcons.person_add),
            onSelected: (value) {
              if (value == 'share') unawaited(onShare());
              if (value == 'email') unawaited(onEmail());
              if (value == 'copy') unawaited(onCopy());
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'share',
                child: AppText('Share Invite Link'),
              ),
              PopupMenuItem(value: 'email', child: AppText('Invite by Email')),
              PopupMenuItem(value: 'copy', child: AppText('Copy Join Code')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamSpacesPage extends StatefulWidget {
  const _TeamSpacesPage({
    required this.api,
    required this.teamId,
    required this.teamName,
    required this.initialSpaces,
    required this.role,
    required this.onAdd,
  });
  final ApiClient api;
  final String teamId;
  final String teamName;
  final List<Map<String, dynamic>> initialSpaces;
  final String role;
  final Future<void> Function() onAdd;

  @override
  State<_TeamSpacesPage> createState() => _TeamSpacesPageState();
}

class _TeamSpacesPageState extends State<_TeamSpacesPage>
    with WidgetsBindingObserver {
  static const _refreshInterval = Duration(seconds: 15);

  late List<Map<String, dynamic>> _spaces = widget.initialSpaces;
  bool _refreshInProgress = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshSilently());
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        unawaited(_refreshSilently());
      }
    });
  }

  Future<void> _refresh() async {
    if (_refreshInProgress) return;
    _refreshInProgress = true;
    try {
      final result = await widget.api.getTeamSpaces(widget.teamId);
      if (mounted) {
        setState(
          () => _spaces = List<Map<String, dynamic>>.from(
            result['spaces'] ?? const [],
          ),
        );
      }
    } finally {
      _refreshInProgress = false;
    }
  }

  Future<void> _refreshSilently() async {
    try {
      await _refresh();
    } catch (error) {
      debugPrint('Team Spaces background refresh failed: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshSilently());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _remove(Map<String, dynamic> space) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Remove from Team?'),
        content: const AppText('The Space and its items will not be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.detachTeamSpace(widget.teamId, space['id'].toString());
      await _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const AppText('Team Spaces'),
      actions: [
        if (widget.role != 'viewer')
          IconButton(
            onPressed: () async {
              await widget.onAdd();
              await _refresh();
            },
            icon: const Icon(CupertinoIcons.add),
            tooltip: 'Add Space',
          ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: _spaces.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 180),
                _WorkspaceMessage(
                  title: 'No Team Spaces',
                  message:
                      'Create a new Team Space or add one you already own.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: _spaces.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 54),
              itemBuilder: (context, index) {
                final space = _spaces[index];
                return ListTile(
                  leading: SpaceIconButton(
                    key: ValueKey('space-icon-button-${space['id']}'),
                    spaceId: space['id']?.toString() ?? '',
                    spaceName: space['name']?.toString() ?? 'Space',
                    fallbackIcon: CupertinoIcons.archivebox,
                  ),
                  title: AppText(space['name']?.toString() ?? 'Space'),
                  subtitle: AppText(
                    '${space['item_count'] ?? 0} items${space['owned_by_me'] == true ? ' · You own this Space' : ''}',
                  ),
                  trailing: const Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeamSpaceInventoryPage(
                        api: widget.api,
                        teamId: widget.teamId,
                        space: space,
                        role: widget.role,
                      ),
                    ),
                  ).then((_) => _refresh()),
                  onLongPress:
                      widget.role == 'owner' ||
                          widget.role == 'mentor' ||
                          space['owned_by_me'] == true
                      ? () => _remove(space)
                      : null,
                );
              },
            ),
    ),
  );
}

class TeamSpaceInventoryPage extends StatefulWidget {
  const TeamSpaceInventoryPage({
    super.key,
    required this.api,
    required this.teamId,
    required this.space,
    required this.role,
  });
  final ApiClient api;
  final String teamId;
  final Map<String, dynamic> space;
  final String role;

  @override
  State<TeamSpaceInventoryPage> createState() =>
      _TeamSpaceInventoryShellState();
}

class _TeamSpaceInventoryShellState extends State<TeamSpaceInventoryPage> {
  List<InventoryItem>? _items;
  Map<String, int> _thresholds = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final inventory = await widget.api.getTeamSpaceItems(
        widget.teamId,
        widget.space['id'].toString(),
      );
      final thresholds = await LowStockPrefs.loadAll();
      if (!mounted) return;
      setState(() {
        _items = List<Map<String, dynamic>>.from(
          inventory['items'] ?? const [],
        ).map(InventoryItem.fromJson).toList();
        _thresholds = thresholds;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = describeError(error).$1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.space['name']?.toString() ?? 'Team Space';
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: AppText(name)),
        body: _WorkspaceMessage(
          title: 'Couldn’t load Space',
          message: _error!,
          action: _load,
        ),
      );
    }
    if (_items == null) {
      return Scaffold(
        appBar: AppBar(title: AppText(name)),
        body: const ContentLoading(),
      );
    }
    return LocationItemsPage(
      api: ApiClient.forTeamSpace(
        widget.api,
        teamId: widget.teamId,
        spaceId: widget.space['id'].toString(),
      ),
      location: name,
      items: _items!,
      thresholds: _thresholds,
      allItems: _items!,
      spaceId: widget.space['id']?.toString(),
      readOnly: widget.role == 'viewer',
    );
  }
}

class _LegacyTeamSpaceInventoryPage extends StatefulWidget {
  const _LegacyTeamSpaceInventoryPage({
    required this.api,
    required this.teamId,
    required this.space,
    required this.role,
  });
  final ApiClient api;
  final String teamId;
  final Map<String, dynamic> space;
  final String role;

  @override
  State<_LegacyTeamSpaceInventoryPage> createState() =>
      _TeamSpaceInventoryPageState();
}

class _TeamSpaceInventoryPageState
    extends State<_LegacyTeamSpaceInventoryPage> {
  List<InventoryItem> _items = const [];
  bool _loading = true;
  String? _error;
  bool get _canEdit => widget.role != 'viewer';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final result = await widget.api.getTeamSpaceItems(
        widget.teamId,
        widget.space['id'].toString(),
      );
      if (!mounted) return;
      setState(() {
        _items = List<Map<String, dynamic>>.from(
          result['items'] ?? const [],
        ).map(InventoryItem.fromJson).toList();
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = describeError(error).$1;
        });
      }
    }
  }

  Future<void> _add() async {
    final name = TextEditingController();
    final category = TextEditingController(text: 'Other');
    final quantity = TextEditingController(text: '1');
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppText(
                'Add Item',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: AppTypography.medium,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Name'),
                style: AppTypography.bodyStyleOf(context),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: category,
                decoration: const InputDecoration(labelText: 'Category'),
                style: AppTypography.bodyStyleOf(context),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
                style: AppTypography.bodyStyleOf(context),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () {
                  if (name.text.trim().isNotEmpty) Navigator.pop(context, true);
                },
                child: const AppText('Add Item'),
              ),
            ],
          ),
        ),
      ),
    );
    if (submitted != true) return;
    try {
      await widget.api.addTeamSpaceItem(
        widget.teamId,
        widget.space['id'].toString(),
        AddItemRequest(
          name: name.text.trim(),
          category: category.text.trim().isEmpty
              ? 'Other'
              : category.text.trim(),
          quantity: int.tryParse(quantity.text) ?? 1,
          location: widget.space['name'].toString(),
        ),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
      }
    }
  }

  Future<void> _open(InventoryItem item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: AppText(item.displayName),
              subtitle: AppText(
                [
                  if (item.displayDescription != null) item.displayDescription!,
                  '${item.quantity}',
                  item.category,
                ].join(' · '),
              ),
            ),
            if (_canEdit)
              ListTile(
                leading: const Icon(CupertinoIcons.minus_circle),
                title: const AppText('Decrease quantity'),
                onTap: () => Navigator.pop(context, 'decrease'),
              ),
            if (_canEdit)
              ListTile(
                leading: const Icon(CupertinoIcons.plus_circle),
                title: const AppText('Increase quantity'),
                onTap: () => Navigator.pop(context, 'increase'),
              ),
            if (_canEdit)
              ListTile(
                leading: const Icon(CupertinoIcons.delete, color: Colors.grey),
                title: const AppText(
                  'Delete',
                  style: TextStyle(color: Colors.grey),
                ),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (action == null) return;
    try {
      if (action == 'delete') {
        await widget.api.deleteTeamSpaceItem(
          widget.teamId,
          widget.space['id'].toString(),
          item.itemId,
        );
      } else {
        final delta = action == 'increase' ? 1 : -1;
        await widget.api.updateTeamSpaceItem(
          widget.teamId,
          widget.space['id'].toString(),
          UpdateItemRequest(
            itemId: item.itemId,
            quantity: (item.quantity + delta).clamp(0, 100000),
          ),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: AppText(widget.space['name']?.toString() ?? 'Team Space'),
    ),
    floatingActionButton: _canEdit
        ? GlassFab(onPressed: _add, icon: CupertinoIcons.add)
        : null,
    body: _loading
        ? const ContentLoading()
        : _error != null
        ? _WorkspaceMessage(
            title: 'Couldn’t load Space',
            message: _error!,
            action: _load,
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _items.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 180),
                      _WorkspaceMessage(
                        title: 'This Space is empty',
                        message: 'Add the first item when you are ready.',
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 54),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final imageUrl = (item.imageUrl ?? '').trim();
                      return ListTile(
                        leading: imageUrl.isEmpty
                            ? null
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: PrivateImage(
                                  imageUrl,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                        title: AppText(item.displayName),
                        subtitle: AppText(
                          [
                            if (item.displayDescription != null)
                              item.displayDescription!,
                            item.category,
                          ].join(' · '),
                        ),
                        trailing: AppText(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontWeight: AppTypography.regular,
                          ),
                        ),
                        onTap: () => _open(item),
                      );
                    },
                  ),
          ),
  );
}

class _TeamPeoplePage extends StatefulWidget {
  const _TeamPeoplePage({
    required this.api,
    required this.teamId,
    required this.joinCode,
    required this.currentRole,
    required this.onCopyCode,
    required this.onShareInvite,
    required this.onEmailInvite,
  });
  final ApiClient api;
  final String teamId;
  final String joinCode;
  final String currentRole;
  final Future<void> Function() onCopyCode;
  final Future<void> Function() onShareInvite;
  final Future<void> Function() onEmailInvite;

  @override
  State<_TeamPeoplePage> createState() => _TeamPeoplePageState();
}

class _TeamPeoplePageState extends State<_TeamPeoplePage> {
  List<Map<String, dynamic>>? _members;
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final rows = await widget.api.getTeamMembers(widget.teamId);
      if (mounted) setState(() => _members = rows);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e).$1);
    }
  }

  Future<void> _manage(Map<String, dynamic> member) async {
    final canManage =
        widget.currentRole == 'owner' || widget.currentRole == 'mentor';
    if (member['role'] == 'owner' || !canManage) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: AppText(
                member['display_name']?.toString() ?? 'Team member',
              ),
              subtitle: AppText(
                _roleLabel(member['role']?.toString() ?? 'member'),
              ),
            ),
            if (widget.currentRole == 'owner')
              ListTile(
                title: const AppText('Manager'),
                onTap: () => Navigator.pop(context, 'mentor'),
              ),
            ListTile(
              title: const AppText('Member'),
              onTap: () => Navigator.pop(context, 'member'),
            ),
            ListTile(
              title: const AppText('Viewer'),
              onTap: () => Navigator.pop(context, 'viewer'),
            ),
            ListTile(
              title: const AppText(
                'Remove from Team',
                style: TextStyle(color: Colors.grey),
              ),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null) return;
    try {
      if (action == 'remove') {
        await widget.api.removeTeamMember(
          widget.teamId,
          member['user_id'].toString(),
        );
      } else {
        await widget.api.updateTeamMemberRole(
          widget.teamId,
          member['user_id'].toString(),
          action,
        );
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: AppText(describeError(error).$1)));
    }
  }

  Future<void> _viewProfile(Map<String, dynamic> member) async {
    HapticFeedback.selectionClick();
    final name = member['display_name']?.toString().trim();
    final displayName = name == null || name.isEmpty ? 'Team member' : name;
    final role = _roleLabel(member['role']?.toString() ?? 'member');
    final profileRole = member['profile_role']?.toString().trim() ?? '';
    final organization = member['organization']?.toString().trim() ?? '';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppTheme.adaptive(context, const Color(0xFF1C1C1E)),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  MemberAvatar(
                    name: displayName,
                    photoUrl: member['avatar_url']?.toString(),
                    colorHex: member['avatar_color']?.toString(),
                    size: 64,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          displayName,
                          style: TextStyle(
                            color: AppTheme.foreground(context, Colors.white),
                            fontSize: 22,
                            fontWeight: AppTypography.medium,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          role,
                          style: TextStyle(
                            color: AppTheme.foreground(
                              context,
                              Color(0xB3FFFFFF),
                            ),
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (profileRole.isNotEmpty || organization.isNotEmpty) ...[
                const SizedBox(height: 22),
                if (profileRole.isNotEmpty)
                  _MemberProfileDetail(label: 'Role', value: profileRole),
                if (organization.isNotEmpty) ...[
                  if (profileRole.isNotEmpty) const SizedBox(height: 14),
                  _MemberProfileDetail(
                    label: 'Organization',
                    value: organization,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppText('People')),
    body: _error != null
        ? _WorkspaceMessage(
            title: 'Couldn’t load people',
            message: _error!,
            action: _load,
          )
        : _members == null
        ? const ContentLoading()
        : Column(
            children: [
              if ((widget.currentRole == 'owner' ||
                      widget.currentRole == 'mentor') &&
                  widget.joinCode.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _InviteCodeCard(
                    code: widget.joinCode,
                    onCopy: widget.onCopyCode,
                    onShare: widget.onShareInvite,
                    onEmail: widget.onEmailInvite,
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _members!.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 58),
                  itemBuilder: (context, index) {
                    final member = _members![index];
                    final manageable =
                        member['role'] != 'owner' &&
                        (widget.currentRole == 'owner' ||
                            widget.currentRole == 'mentor');
                    return ListTile(
                      leading: MemberAvatar(
                        name:
                            member['display_name']?.toString() ?? 'Team member',
                        photoUrl: member['avatar_url']?.toString(),
                        colorHex: member['avatar_color']?.toString(),
                      ),
                      title: AppText(
                        member['display_name']?.toString() ?? 'Team member',
                      ),
                      subtitle: AppText(
                        [
                          _roleLabel(member['role']?.toString() ?? 'member'),
                          member['profile_role']?.toString() ?? '',
                          member['organization']?.toString() ?? '',
                        ].where((value) => value.isNotEmpty).join(' · '),
                      ),
                      trailing: manageable
                          ? IconButton(
                              icon: const Icon(CupertinoIcons.ellipsis),
                              onPressed: () => _manage(member),
                            )
                          : null,
                      onTap: () => _viewProfile(member),
                    );
                  },
                ),
              ),
            ],
          ),
  );
}

class _MemberProfileDetail extends StatelessWidget {
  const _MemberProfileDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(
        label,
        style: TextStyle(
          color: AppTheme.foreground(context, Color(0x80FFFFFF)),
          fontSize: 13,
          fontWeight: AppTypography.regular,
        ),
      ),
      const SizedBox(height: 3),
      AppText(
        value,
        style: TextStyle(
          color: AppTheme.foreground(context, Colors.white),
          fontSize: 16,
        ),
      ),
    ],
  );
}

class _TeamActivityPage extends StatefulWidget {
  const _TeamActivityPage({required this.api, required this.teamId});
  final ApiClient api;
  final String teamId;
  @override
  State<_TeamActivityPage> createState() => _TeamActivityPageState();
}

class _TeamActivityPageState extends State<_TeamActivityPage> {
  List<Map<String, dynamic>>? _activity;
  List<Map<String, dynamic>> _members = const [];
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final rows = await widget.api.getTeamActivity(widget.teamId);
      List<Map<String, dynamic>> members = const [];
      try {
        members = await widget.api.getTeamMembers(widget.teamId);
      } catch (_) {
        /* Keep authorized activity available if photos cannot load. */
      }
      if (mounted) {
        setState(() {
          _activity = rows;
          _members = members;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e).$1);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppText('Activity')),
    body: _error != null
        ? _WorkspaceMessage(
            title: 'Couldn’t load activity',
            message: _error!,
            action: _load,
          )
        : _activity == null
        ? const ContentLoading()
        : RefreshIndicator(
            onRefresh: _load,
            child: _activity!.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 180),
                      _WorkspaceMessage(
                        title: 'No activity yet',
                        message:
                            'Team Space and inventory changes will appear here.',
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: _activity!.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 54),
                    itemBuilder: (context, index) {
                      final row = _activity![index];
                      final member = _members
                          .where(
                            (member) => member['user_id'] == row['actor_id'],
                          )
                          .firstOrNull;
                      return ListTile(
                        leading: member != null
                            ? MemberAvatar(
                                name:
                                    member['display_name']?.toString() ??
                                    'Member',
                                photoUrl: member['avatar_url']?.toString(),
                                colorHex: member['avatar_color']?.toString(),
                                size: 30,
                              )
                            : Icon(
                                CupertinoIcons.clock,
                                color: AppTheme.foreground(
                                  context,
                                  AppColors.accent,
                                ),
                              ),
                        title: AppText(
                          row['summary']?.toString() ?? 'Team activity',
                        ),
                        subtitle: AppText(
                          _dateLabel(row['created_at']?.toString()),
                        ),
                      );
                    },
                  ),
          ),
  );
}

class _WorkspaceMessage extends StatelessWidget {
  const _WorkspaceMessage({
    required this.title,
    required this.message,
    this.action,
  });
  final String title;
  final String message;
  final FutureOr<void> Function()? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: AppTypography.medium,
          ),
        ),
        const SizedBox(height: 8),
        AppText(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.foreground(context, AppColors.muted),
            height: 1.4,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => action!(),
            child: const AppText('Try Again'),
          ),
        ],
      ],
    ),
  );
}

String _roleLabel(String role) => switch (role) {
  'owner' => 'Owner',
  'mentor' => 'Manager',
  'viewer' => 'Viewer',
  _ => 'Member',
};

String _dateLabel(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return '';
  final now = DateTime.now();
  if (now.difference(date).inDays == 0) {
    final hour = date.hour == 0
        ? 12
        : date.hour > 12
        ? date.hour - 12
        : date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    return 'Today at $hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
  }
  return '${date.month}/${date.day}/${date.year}';
}
