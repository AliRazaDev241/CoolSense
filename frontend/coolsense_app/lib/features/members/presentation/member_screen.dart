import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_provider.dart';
import '../../../shared/ui/primitives.dart';
import '../data/member_api.dart';
import '../domain/member.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  late final MemberApi _memberApi;
  final TextEditingController _searchController = TextEditingController();

  MembersResponse? _data;
  bool _loading = true;
  String? _error;

  bool _inviteOpen = false;
  InviteType _inviteType = InviteType.singleUse;
  final TextEditingController _emailController = TextEditingController();
  int _maxUses = 10;
  DateTime? _expiresAt;
  bool _creatingInvite = false;

  static const _minUses = 1;
  static const _maxUsesLimit = 100;

  int get _buildingId =>
      context.read<AuthProvider>().activeBuildingId!;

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
    try {
      final res = await _memberApi.listMembers(_buildingId);
      if (!mounted) return;
      setState(() {
        _data = res;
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
      _showSnack('Enter an email address for a single-use invite.',
          isError: true);
      return;
    }

    setState(() => _creatingInvite = true);
    try {
      final result = await _memberApi.createInvite(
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
      _showInviteCodeDialog(result);
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _creatingInvite = false);
    }
  }

  void _showInviteCodeDialog(InviteResult result) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Invite Created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Share this code with the person you\'re inviting:'),
            const SizedBox(height: 12),
            SelectableText(
              result.inviteCode,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            if (result.expiresAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Expires: ${_formatDate(result.expiresAt!)}',
                style: TextStyle(color: Theme.of(dialogContext).colorScheme.outline),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: result.inviteCode));
              _showSnack('Invite code copied.');
            },
            child: const Text('Copy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formatDate(DateTime d) => '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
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
            _InvitePanel(
              open: _inviteOpen,
              onToggle: () => setState(() => _inviteOpen = !_inviteOpen),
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
                style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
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
              ),
            ),
        ],
      ),
    );
  }
}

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

  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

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
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(Icons.keyboard_arrow_down,
                        size: 20, color: theme.colorScheme.outline),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownInput(
                    label: 'Invite Type',
                    value: inviteType.apiValue,
                    items: const {
                      'single_use': 'Single Use',
                      'reusable': 'Reusable',
                    },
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
                      label: (d) => '${d.day} ${_monthNames[d.month - 1]} ${d.year}',
                    ),
                  ],
                  const SizedBox(height: 16),
                  PrimaryBtn(
                    label: 'Generate Invite Code',
                    loading: generating,
                    onPressed: onGenerate,
                  ),
                ],
              ),
            ),
        ],
      ),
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
              _StepperButton(icon: Icons.remove, onTap: () => onChanged(value - 1)),
              Expanded(
                child: Center(
                  child: Text(
                    '$value',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              _StepperButton(icon: Icons.add, onTap: () => onChanged(value + 1)),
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
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, size: 18),
      ),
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
                    expiresAt != null ? label(expiresAt!) : 'No expiry (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      color: expiresAt != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.outline,
                    ),
                  ),
                ),
                Icon(Icons.calendar_today, size: 16, color: theme.colorScheme.outline),
              ],
            ),
          ),
        ),
      ],
    );
  }
}