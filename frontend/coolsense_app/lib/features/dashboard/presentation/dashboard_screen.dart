import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/domain/auth_provider.dart';
import '../domain/dashboard_provider.dart';
import 'widgets/temperature_controller.dart';
import 'widgets/control_cards.dart';
import 'widgets/filter_section.dart';
import 'widgets/delete_group_modal.dart';
import 'widgets/mode_fan_sheet.dart';

/// The AC remote screen. NOTE: does not draw its own top bar — the
/// dashboard shell already renders CoolSenseTopBar above this widget.
/// Drawing one here was a recurring bug when other screens were first
/// generated from the .tsx mockups.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onAddGroup});

  final VoidCallback onAddGroup;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _groupsOpen = false;
  bool _floorsOpen = false;
  final Set<int> _expandedFloorIds = {};
  int? _deleteGroupId;
  _Sheet? _sheet;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final buildingId = context.read<AuthProvider>().activeBuildingId;
      if (buildingId != null) {
        context.read<DashboardProvider>().loadAll(buildingId);
      }
    });
  }

  void _toggleFloor(int floorId) {
    setState(() {
      if (!_expandedFloorIds.add(floorId)) _expandedFloorIds.remove(floorId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, dash, _) {
        if (dash.isLoading && dash.floorsWithAcs.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (dash.settings == null) ...[
                    const _EmptySelectionState(),
                  ] else ...[
                    TemperatureController(
                      settings: dash.settings!,
                      onTempChanged: dash.setTemperature,
                      onTogglePower: dash.togglePower,
                    ),
                    ControlCards(
                      settings: dash.settings!,
                      onModeTap: () => setState(() => _sheet = _Sheet.mode),
                      onFanTap: () => setState(() => _sheet = _Sheet.fan),
                      onToggleSwing: dash.toggleSwing,
                      onToggleEco: dash.toggleEco,
                    ),
                  ],
                  FilterSection(
                    groups: dash.groups,
                    selectedGroupIds: dash.selectedGroupIds,
                    onToggleGroup: (id) => dash.toggleGroup(id),
                    onDeleteGroup: (id) => setState(() => _deleteGroupId = id),
                    groupsOpen: _groupsOpen,
                    onGroupsOpenChanged: (v) => setState(() => _groupsOpen = v),
                    floorsWithAcs: dash.floorsWithAcs,
                    expandedFloorIds: _expandedFloorIds,
                    onToggleFloorExpanded: _toggleFloor,
                    floorsOpen: _floorsOpen,
                    onFloorsOpenChanged: (v) => setState(() => _floorsOpen = v),
                    selectedAcIds: dash.selectedAcIds,
                    onToggleAc: (id) => dash.toggleAc(id),
                    onSelectAllInFloor: (acIds) => dash.selectAllAcs(acIds),
                    onClearAll: () => dash.clearSelection(),
                    onAddGroup: widget.onAddGroup,
                  ),
                ],
              ),
            ),
            if (dash.isApplying)
              const Positioned(
                top: 8,
                right: 8,
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            if (_deleteGroupId != null)
              DeleteGroupModal(
                onCancel: () => setState(() => _deleteGroupId = null),
                onConfirm: () {
                  final id = _deleteGroupId!;
                  setState(() => _deleteGroupId = null);
                  dash.deleteGroup(id);
                },
              ),
            if (_sheet != null)
              ModeFanSheet(
                showMode: _sheet == _Sheet.mode,
                settings: dash.settings!,
                onClose: () => setState(() => _sheet = null),
                onModeSelected: (m) {
                  dash.setMode(m);
                  setState(() => _sheet = null);
                },
                onFanSelected: (f) {
                  dash.setFanSpeed(f);
                  setState(() => _sheet = null);
                },
              ),
          ],
        );
      },
    );
  }
}

enum _Sheet { mode, fan }

class _EmptySelectionState extends StatelessWidget {
  const _EmptySelectionState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Icon(Icons.ac_unit, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            'Select an AC or group below to get started',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.outline, fontSize: 14),
          ),
        ],
      ),
    );
  }
}