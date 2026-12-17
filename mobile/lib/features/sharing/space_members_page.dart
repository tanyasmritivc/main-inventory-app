import '../../core/ui/utility_page.dart';
import '../../core/api_error.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/ui/member_avatar.dart';
import 'package:mobile/core/ui/app_text.dart';

class SpaceMembersPage extends StatefulWidget {
  final String shareId;
  final String spaceName;
  final ApiClient api;
  const SpaceMembersPage({
    required this.shareId,
    required this.spaceName,
    required this.api,
    super.key,
  });
  @override
  State<SpaceMembersPage> createState() => _SpaceMembersPageState();
}

class _SpaceMembersPageState extends State<SpaceMembersPage> {
  List<Map<String, dynamic>> _members = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final members = await widget.api.getShareMembers(shareId: widget.shareId);
      if (mounted) {
        setState(() {
          _members = members;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = describeError(error).$1;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return UtilityPage(
      title: widget.spaceName,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          UtilityHeading(widget.spaceName),
          const UtilitySection('Team members'),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) ...[
            Text(_error!),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
          if (!_loading && _error == null)
            AppText(
              '${_members.length} ${_members.length == 1 ? 'member' : 'members'}',
              style: TextStyle(
                color: AppTheme.foreground(context, Color(0x4DFFFFFF)),
                fontSize: 10,
                fontWeight: AppTypography.regular,
                letterSpacing: 0,
              ),
            ),
          const SizedBox(height: 12),
          ..._members.map((member) {
            final name = member['display_name'] as String? ?? 'Unknown';
            final email = member['email'] as String? ?? '';
            final role = member['role'] as String? ?? 'member';
            final isOwner = role == 'owner';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.adaptive(context, const Color(0xFF171717)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.adaptiveBorder(
                    context,
                    const Color(0x14FFFFFF),
                  ),
                ),
              ),
              child: Row(
                children: [
                  MemberAvatar(
                    name: name,
                    photoUrl: member['avatar_url']?.toString(),
                    colorHex: member['avatar_color']?.toString(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppText(
                              name,
                              style: TextStyle(
                                color: AppTheme.foreground(
                                  context,
                                  Colors.white,
                                ),
                                fontSize: 14,
                                fontWeight: AppTypography.medium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isOwner)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.neutralSelectionTint(context),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  'Owner',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary(context),
                                    fontSize: 9,
                                    fontWeight: AppTypography.regular,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (email.isNotEmpty)
                          GestureDetector(
                            onTap: () async {
                              final uri = Uri.parse('mailto:$email');
                              if (await canLaunchUrl(uri)) launchUrl(uri);
                            },
                            child: Row(
                              children: [
                                AppText(
                                  email,
                                  style: TextStyle(
                                    color: AppTheme.foreground(
                                      context,
                                      Color(0x73FFFFFF),
                                    ),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.open_in_new,
                                  color: AppTheme.foreground(
                                    context,
                                    Color(0x4DFFFFFF),
                                  ),
                                  size: 10,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
