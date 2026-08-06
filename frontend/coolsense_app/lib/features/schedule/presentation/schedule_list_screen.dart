import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/top_bar_actions.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/day_chip.dart';
import '../../../shared/ui/status_toggle_btn.dart';
import '../../auth/domain/auth_provider.dart';
import '../../dashboard/data/dashboard_service.dart';
import '../../dashboard/domain/group.dart';
import '../data/schedule_api.dart';
import '../domain/schedule.dart';
import 'add_schedule_screen.dart';
import 'skeleton_schedule_list_screen.dart';

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class ScheduleListScreen extends StatefulWidget {
  const ScheduleListScreen({super.key});

  @override
  State<ScheduleListScreen> createState() => _ScheduleListScreenState();
}

class _ScheduleListScreenState extends State<ScheduleListScreen> {
  List<Schedule> _schedules = [];
  List<FloorWithAcs> _floorsWithAcs = [];
  List<AcGroup> _groups = [];
  bool _loading = true;
  String? _error;
  int? _confirmingDeleteId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _syncAddAction() {
    final isManager = context.read<AuthProvider>().isManager;
    final hasAcs = _floorsWithAcs.any((f) => f.acs.isNotEmpty);
    context.read<TopBarActionsController>().setAddAction(
      (isManager && hasAcs) ? _openAdd : null,
    );
  }

  @override
  void dispose() {
    context.read<TopBarActionsController>().clear();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final buildingId = context.read<AuthProvider>().activeBuildingId!;
      final scheduleApi = context.read<ScheduleApi>();
      final dashboardService = context.read<DashboardService>();

      final results = await Future.wait([
        scheduleApi.getSchedules(buildingId),
        dashboardService.loadFloorsWithAcs(buildingId),
        dashboardService.loadGroups(buildingId),
      ]);

      setState(() {
        _schedules = results[0] as List<Schedule>;
        _floorsWithAcs = results[1] as List<FloorWithAcs>;
        _groups = results[2] as List<AcGroup>;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    } finally {
      if (mounted) _syncAddAction();
    }
  }

  /// Best-effort label for a schedule's ac_ids: "All ACs" if it matches
  /// every AC in the building, a floor/group name if it matches one
  /// exactly, a single AC's name if there's just one, else a count.
  String _assignLabel(Schedule s) {
    final allAcIds = {
      for (final f in _floorsWithAcs)
        for (final ac in f.acs) ac.id,
    };
    final ids = s.acIds.toSet();

    if (ids.length == allAcIds.length && ids.containsAll(allAcIds)) {
      return 'All ACs';
    }
    for (final f in _floorsWithAcs) {
      final floorIds = f.acs.map((a) => a.id).toSet();
      if (ids.length == floorIds.length && ids.containsAll(floorIds)) {
        return f.floor.floorName;
      }
    }
    for (final g in _groups) {
      final groupIds = g.acIds.toSet();
      if (ids.length == groupIds.length && ids.containsAll(groupIds)) {
        return g.groupName;
      }
    }
    if (ids.length == 1) {
      for (final f in _floorsWithAcs) {
        for (final ac in f.acs) {
          if (ac.id == ids.first) return ac.deviceName;
        }
      }
    }
    return '${ids.length} AC${ids.length == 1 ? '' : 's'}';
  }

  Future<void> _toggleField(
    Schedule s, {
    bool? power,
    bool? eco,
    bool? active,
  }) async {
    final scheduleApi = context.read<ScheduleApi>();
    final req = ScheduleWriteRequest(
      acIds: s.acIds,
      scheduleName: s.scheduleName,
      daysOfWeek: s.daysOfWeek,
      startTime: s.startTime,
      endTime: s.endTime,
      isPowerOn: power ?? s.isPowerOn,
      temperature: s.temperature,
      fanSpeed: s.fanSpeed,
      mode: s.mode,
      ecoMode: eco ?? s.ecoMode,
      isActive: active ?? s.isActive,
    );
    try {
      final updated = await scheduleApi.updateSchedule(s.id, req);
      setState(() {
        _schedules = [
          for (final x in _schedules)
            if (x.id == s.id) updated else x,
        ];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
      }
    }
  }

  Future<void> _delete(int id) async {
    try {
      await context.read<ScheduleApi>().deleteSchedule(id);
      setState(() {
        _schedules = _schedules.where((x) => x.id != id).toList();
        _confirmingDeleteId = null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  Future<void> _openAdd() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AddScheduleScreen(floorsWithAcs: _floorsWithAcs, groups: _groups),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _openEdit(Schedule s) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddScheduleScreen(
          floorsWithAcs: _floorsWithAcs,
          groups: _groups,
          editingSchedule: s,
          initialAssignLabel: _assignLabel(s),
        ),
      ),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return _buildBody();
  }

  Widget _buildBody() {
    if (_loading) return const SkeletonScheduleListScreen();
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Failed to load schedules: $_error'),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_schedules.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No schedules found',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4),
            Text('Add a new one to get started.'),
          ],
        ),
      );
    }

    final isManager = context.watch<AuthProvider>().isManager;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _schedules.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, i) => _ScheduleCard(
          schedule: _schedules[i],
          assignLabel: _assignLabel(_schedules[i]),
          confirmingDelete: _confirmingDeleteId == _schedules[i].id,
          isManager: isManager,
          onEdit: isManager ? () => _openEdit(_schedules[i]) : null,
          onDeleteRequest: isManager
              ? () => setState(() => _confirmingDeleteId = _schedules[i].id)
              : null,
          onDeleteCancel: () => setState(() => _confirmingDeleteId = null),
          onDeleteConfirm: () => _delete(_schedules[i].id),
          onTogglePower: (v) => _toggleField(_schedules[i], power: v),
          onToggleEco: (v) => _toggleField(_schedules[i], eco: v),
          onToggleActive: (v) => _toggleField(_schedules[i], active: v),
        ),
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.assignLabel,
    required this.confirmingDelete,
    required this.isManager,
    required this.onEdit,
    required this.onDeleteRequest,
    required this.onDeleteCancel,
    required this.onDeleteConfirm,
    required this.onTogglePower,
    required this.onToggleEco,
    required this.onToggleActive,
  });

  final Schedule schedule;
  final String assignLabel;
  final bool confirmingDelete;
  final bool isManager;
  final VoidCallback? onEdit; // null = hide Edit (Member)
  final VoidCallback? onDeleteRequest; // null = hide Delete (Member)
  final VoidCallback onDeleteCancel;
  final VoidCallback onDeleteConfirm;
  final ValueChanged<bool> onTogglePower;
  final ValueChanged<bool> onToggleEco;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = schedule;
    final days = s.daysAsBoolList;
    final start = ScheduleTimeUtils.display(
      ScheduleTimeUtils.fromApi(s.startTime),
    );
    final end = ScheduleTimeUtils.display(ScheduleTimeUtils.fromApi(s.endTime));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.scheduleName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      assignLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: s.isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  s.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: s.isActive
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                DayChip(day: _dayLetters[i], active: days[i]),
                const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _StatBox(label: 'Start', value: start),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatBox(label: 'End', value: end),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _StatBox(label: 'Temp', value: '${s.temperature}°C'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatBox(label: 'Mode', value: s.mode),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatBox(label: 'Fan', value: s.fanSpeed),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                StatusToggleBtn(
                  icon: Icons.power_settings_new,
                  label: 'AC Power',
                  on: s.isPowerOn,
                  onToggle: () => onTogglePower(!s.isPowerOn),
                ),
                Container(width: 1, height: 36, color: theme.dividerColor),
                StatusToggleBtn(
                  icon: Icons.eco,
                  label: 'Eco',
                  on: s.ecoMode,
                  onToggle: () => onToggleEco(!s.ecoMode),
                ),
                Container(width: 1, height: 36, color: theme.dividerColor),
                StatusToggleBtn(
                  icon: Icons.access_time,
                  label: 'Schedule',
                  on: s.isActive,
                  onToggle: () => onToggleActive(!s.isActive),
                ),
              ],
            ),
          ),
          if (isManager) ...[
            const SizedBox(height: AppSpacing.sm),
            if (!confirmingDelete)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onEdit,
                      child: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onDeleteRequest,
                      child: const Text('Delete'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Delete this schedule?',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onDeleteCancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: onDeleteConfirm,
                    child: const Text('Delete'),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
