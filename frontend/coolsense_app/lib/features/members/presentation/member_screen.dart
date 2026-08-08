import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_provider.dart';
import '../../../shared/ui/primitives.dart';
import '../data/member_api.dart';
import '../domain/member.dart';
import 'skeleton_member_screen.dart';

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatDate(DateTime d) =>
    '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  late final MemberApi _memberApi;
  final TextEditingController _searchController = TextEditingController();

  MembersResponse? _data;
  ActiveInvite? _activeInvite;
  bool _loading = true;
  String? _error;

  // Controls visibility of the invite FORM. When there's no active
  // invite this drives the collapsible "Invite Member" panel; when
  // there IS one, it drives the form revealed by "Generate New Invite
  // Code" below the active-invite card.
  bool _inviteOpen = false;
  InviteType _inviteType = InviteType.singleUse;
  final TextEditingController _emailController = TextEditingController();
  int _maxUses = 10;
  DateTime? _expiresAt;
  bool _creatingInvite = false;

  static const _minUses = 1;
  static const _maxUsesLimit = 100;

  int get _buildingId => context.read<AuthProvider>().activeBuildingId!;

  @override
  void initState() {
    super.initState();
    _memberApi = MemberApi(context.read<ApiClient>());
    _searchController.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final isManager = context.read<AuthProvider>().isManager;
    try {
      final membersFuture = _memberApi.listMembers(_buildingId);
      final inviteFuture = isManager
          ? _memberApi.getActiveInvite(_buildingId)
          : Future.value(null);
      final results = await Future.wait([membersFuture, inviteFuture]);
      if (!mounted) return;
      setState(() {
        _data = results[0] as MembersResponse;
        _activeInvite = results[1] as ActiveInvite?;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _refreshActiveInvite() async {
    try {
      final invite = await _memberApi.getActiveInvite(_buildingId);
      if (!mounted) return;
      setState(() => _activeInvite = invite);
    } on ApiException catch (_) {
      // Keep prior state; the generate action already reported success.
    }
  }

  List<Member> get _filteredMembers {
    final data = _data;
    if (data == null) return const [];
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return data.members;
    return data.members
        .where((m) => m.username.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _confirmRemoveMember(Member member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
          'Are you sure you want to remove "${member.username}" from this building?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _memberApi.removeMember(_buildingId, member.id);
      if (!mounted) return;
      setState(() {
        _data = MembersResponse(
          manager: _data!.manager,
          members: _data!.members.where((m) => m.id != member.id).toList(),
        );
      });
      _showSnack('${member.username} removed.');
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      setState(() => _expiresAt = picked);
    }
  }

  Future<void> _generateInvite() async {
    if (_inviteType == InviteType.singleUse &&
        _emailController.text.trim().isEmpty) {
      _showSnack(
        'Enter an email address for a single-use invite.',
        isError: true,
      );
      return;
    }

    setState(() => _creatingInvite = true);
    try {
      await _memberApi.createInvite(
        buildingId: _buildingId,
        inviteType: _inviteType,
        email: _inviteType == InviteType.singleUse
            ? _emailController.text.trim()
            : null,
        maxUses: _inviteType == InviteType.reusable ? _maxUses : null,
        expiresAt: _inviteType == InviteType.reusable ? _expiresAt : null,
      );
      if (!mounted) return;
      setState(() {
        _inviteOpen = false;
        _emailController.clear();
        _expiresAt = null;
        _maxUses = 10;
      });
      await _refreshActiveInvite();
      _showSnack('Invite code generated.');
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _creatingInvite = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    if (_loading) {
      return const SkeletonMembersScreen();
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }

    final data = _data!;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _SearchField(controller: _searchController),
          const SizedBox(height: 16),
          if (isManager) ...[
            if (_activeInvite != null) ...[
              _ActiveInviteCard(invite: _activeInvite!),
              const SizedBox(height: 12),
              if (!_inviteOpen)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _inviteOpen = true),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Generate New Invite Code'),
                  ),
                )
              else
                _InviteFormCard(
                  inviteType: _inviteType,
                  onInviteTypeChanged: (t) => setState(() => _inviteType = t),
                  emailController: _emailController,
                  maxUses: _maxUses,
                  onMaxUsesChanged: (v) => setState(
                    () => _maxUses = v.clamp(_minUses, _maxUsesLimit),
                  ),
                  expiresAt: _expiresAt,
                  onPickExpiry: _pickExpiryDate,
                  onGenerate: _generateInvite,
                  onCancel: () => setState(() => _inviteOpen = false),
                  generating: _creatingInvite,
                ),
            ] else
              _InvitePanel(
                open: _inviteOpen,
                onToggle: () => setState(() => _inviteOpen = !_inviteOpen),
                inviteType: _inviteType,
                onInviteTypeChanged: (t) => setState(() => _inviteType = t),
                emailController: _emailController,
                maxUses: _maxUses,
                onMaxUsesChanged: (v) =>
                    setState(() => _maxUses = v.clamp(_minUses, _maxUsesLimit)),
                expiresAt: _expiresAt,
                onPickExpiry: _pickExpiryDate,
                onGenerate: _generateInvite,
                generating: _creatingInvite,
              ),
            const SizedBox(height: 16),
          ],
          _SectionLabel('Manager'),
          const SizedBox(height: 8),
          _MemberListCard(
            members: [data.manager],
            isManager: isManager,
            removable: false,
            onRemove: null,
          ),
          const SizedBox(height: 20),
          _SectionLabel('Members'),
          const SizedBox(height: 8),
          _MemberListCard(
            members: _filteredMembers,
            isManager: isManager,
            removable: isManager,
            onRemove: isManager ? _confirmRemoveMember : null,
            emptyLabel: 'No results',
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: theme.colorScheme.outline),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Search Members...',
                hintStyle: TextStyle(color: theme.colorScheme.outline),
                isCollapsed: true,
              ),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberListCard extends StatelessWidget {
  const _MemberListCard({
    required this.members,
    required this.isManager,
    required this.removable,
    required this.onRemove,
    this.emptyLabel = 'No members',
  });

  final List<Member> members;
  final bool isManager;
  final bool removable;
  final ValueChanged<Member>? onRemove;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: members.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                emptyLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.outline,
                ),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < members.length; i++)
                  Column(
                    children: [
                      _MemberRow(
                        member: members[i],
                        removable: removable,
                        onRemove: onRemove,
                      ),
                      if (i != members.length - 1)
                        Divider(height: 1, color: theme.dividerColor),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.removable,
    required this.onRemove,
  });

  final Member member;
  final bool removable;
  final ValueChanged<Member>? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              member.username,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          if (removable)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              color: theme.colorScheme.outline,
              onPressed: () => onRemove?.call(member),
              style: IconButton.styleFrom(
                side: BorderSide(color: theme.dividerColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                minimumSize: const Size(32, 32),
                tapTargetSize: MaterialTapTargetSize
                    .shrinkWrap, // <-- removes the invisible 48x48 hit-area padding that was inflating row height
                padding: EdgeInsets
                    .zero, // <-- also removes IconButton's default internal padding, so the button hugs the 32x32 box tightly
              ),
            ),
        ],
      ),
    );
  }
}

/// Persistent card shown when a building already has an active invite.
class _ActiveInviteCard extends StatelessWidget {
  const _ActiveInviteCard({required this.invite});
  final ActiveInvite invite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usesLabel = invite.inviteType == InviteType.singleUse
        ? (invite.usedCount > 0 ? 'Used' : (invite.email ?? 'Not yet used'))
        : invite.maxUses != null
        ? '${invite.usedCount} / ${invite.maxUses} used'
        : '${invite.usedCount} used';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTIVE INVITE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.5,
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  invite.inviteCode,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, size: 18),
                color: theme.colorScheme.outline,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: invite.inviteCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invite code copied.')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                invite.inviteType.label,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.outline,
                ),
              ),
              Text(
                usesLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.outline,
                ),
              ),
              Text(
                invite.expiresAt != null
                    ? 'Expires ${_formatDate(invite.expiresAt!)}'
                    : 'No expiry',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Collapsible panel shown when there's no active invite yet — unchanged
/// from before, just delegates its inner fields to `_InviteFormFields`.
class _InvitePanel extends StatelessWidget {
  const _InvitePanel({
    required this.open,
    required this.onToggle,
    required this.inviteType,
    required this.onInviteTypeChanged,
    required this.emailController,
    required this.maxUses,
    required this.onMaxUsesChanged,
    required this.expiresAt,
    required this.onPickExpiry,
    required this.onGenerate,
    required this.generating,
  });

  final bool open;
  final VoidCallback onToggle;
  final InviteType inviteType;
  final ValueChanged<InviteType> onInviteTypeChanged;
  final TextEditingController emailController;
  final int maxUses;
  final ValueChanged<int> onMaxUsesChanged;
  final DateTime? expiresAt;
  final VoidCallback onPickExpiry;
  final VoidCallback onGenerate;
  final bool generating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Invite Member',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: _InviteFormFields(
                inviteType: inviteType,
                onInviteTypeChanged: onInviteTypeChanged,
                emailController: emailController,
                maxUses: maxUses,
                onMaxUsesChanged: onMaxUsesChanged,
                expiresAt: expiresAt,
                onPickExpiry: onPickExpiry,
                onGenerate: onGenerate,
                generating: generating,
              ),
            ),
        ],
      ),
    );
  }
}

/// Standalone card version of the form, used when the manager taps
/// "Generate New Invite Code" while an active invite already exists.
/// Same fields as `_InvitePanel`'s body, plus a Cancel action.
class _InviteFormCard extends StatelessWidget {
  const _InviteFormCard({
    required this.inviteType,
    required this.onInviteTypeChanged,
    required this.emailController,
    required this.maxUses,
    required this.onMaxUsesChanged,
    required this.expiresAt,
    required this.onPickExpiry,
    required this.onGenerate,
    required this.onCancel,
    required this.generating,
  });

  final InviteType inviteType;
  final ValueChanged<InviteType> onInviteTypeChanged;
  final TextEditingController emailController;
  final int maxUses;
  final ValueChanged<int> onMaxUsesChanged;
  final DateTime? expiresAt;
  final VoidCallback onPickExpiry;
  final VoidCallback onGenerate;
  final VoidCallback onCancel;
  final bool generating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Generate New Invite Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                color: theme.colorScheme.outline,
                onPressed: generating ? null : onCancel,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InviteFormFields(
            inviteType: inviteType,
            onInviteTypeChanged: onInviteTypeChanged,
            emailController: emailController,
            maxUses: maxUses,
            onMaxUsesChanged: onMaxUsesChanged,
            expiresAt: expiresAt,
            onPickExpiry: onPickExpiry,
            onGenerate: onGenerate,
            generating: generating,
          ),
        ],
      ),
    );
  }
}

/// The actual input fields shared by both invite-entry contexts above.
class _InviteFormFields extends StatelessWidget {
  const _InviteFormFields({
    required this.inviteType,
    required this.onInviteTypeChanged,
    required this.emailController,
    required this.maxUses,
    required this.onMaxUsesChanged,
    required this.expiresAt,
    required this.onPickExpiry,
    required this.onGenerate,
    required this.generating,
  });

  final InviteType inviteType;
  final ValueChanged<InviteType> onInviteTypeChanged;
  final TextEditingController emailController;
  final int maxUses;
  final ValueChanged<int> onMaxUsesChanged;
  final DateTime? expiresAt;
  final VoidCallback onPickExpiry;
  final VoidCallback onGenerate;
  final bool generating;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownInput(
          label: 'Invite Type',
          value: inviteType.apiValue,
          items: const {'single_use': 'Single Use', 'reusable': 'Reusable'},
          onChanged: (v) => onInviteTypeChanged(
            v == 'single_use' ? InviteType.singleUse : InviteType.reusable,
          ),
        ),
        const SizedBox(height: 16),
        if (inviteType == InviteType.singleUse)
          WireInput(
            label: 'Email Address',
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
          )
        else ...[
          _MaxUsesStepper(value: maxUses, onChanged: onMaxUsesChanged),
          const SizedBox(height: 16),
          _ExpiryPicker(
            expiresAt: expiresAt,
            onTap: onPickExpiry,
            label: _formatDate,
          ),
        ],
        const SizedBox(height: 16),
        PrimaryBtn(
          label: 'Generate Invite Code',
          loading: generating,
          onPressed: onGenerate,
        ),
      ],
    );
  }
}

class _MaxUsesStepper extends StatelessWidget {
  const _MaxUsesStepper({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MAXIMUM USERS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _StepperButton(
                icon: Icons.remove,
                onTap: () => onChanged(value - 1),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              _StepperButton(
                icon: Icons.add,
                onTap: () => onChanged(value + 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Limit: 1 – 100 users',
          style: TextStyle(fontSize: 11, color: theme.colorScheme.outline),
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 18)),
    );
  }
}

class _ExpiryPicker extends StatelessWidget {
  const _ExpiryPicker({
    required this.expiresAt,
    required this.onTap,
    required this.label,
  });

  final DateTime? expiresAt;
  final VoidCallback onTap;
  final String Function(DateTime) label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EXPIRATION DATE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    expiresAt != null
                        ? label(expiresAt!)
                        : 'No expiry (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      color: expiresAt != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.outline,
                    ),
                  ),
                ),
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: theme.colorScheme.outline,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
