import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/domain/auth_provider.dart';
import '../domain/ac_settings.dart';
import '../domain/dashboard_provider.dart';
import 'widgets/temperature_controller.dart';
import 'widgets/control_cards.dart';
import 'widgets/filter_section.dart';
import 'widgets/delete_group_modal.dart';
import 'widgets/mode_fan_sheet.dart';
import 'skeleton_dashboard_screen.dart';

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

  // Shown when nothing is selected yet, so the remote is always visible
  // (matches the reference UI, which has no "empty" state at all).
  // Controls stay enabled even in this state — tapping them now routes
  // through DashboardProvider's _ensureSelection guard, which surfaces
  // an error via dash.errorMessage instead of doing nothing.
  static const _placeholderSettings = AcSettings(
    temperature: Aggregate(value: 24.0, isMixed: false),
    temperatureAnchor: 24.0,
    isPowerOn: Aggregate(value: false, isMixed: false),
    mode: Aggregate(value: 'cool', isMixed: false),
    fanSpeed: Aggregate(value: 'auto', isMixed: false),
    swingEnabled: Aggregate(value: false, isMixed: false),
    ecoMode: Aggregate(value: false, isMixed: false),
  );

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
    // Manager-only controls (add/delete group) are gated on role here and
    // passed down as null for Members — FilterSection hides them entirely
    // rather than just disabling, matching RBAC (Members can't manage groups).
    final isManager = context.watch<AuthProvider>().isManager;

    return Consumer<DashboardProvider>(
      builder: (context, dash, _) {
        if (dash.isLoading && dash.floorsWithAcs.isEmpty) {
          return const SkeletonDashboardScreen();
        }

        final displaySettings = dash.settings ?? _placeholderSettings;
        final hasAcs = dash.floorsWithAcs.any((f) => f.acs.isNotEmpty);

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (dash.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        dash.errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  TemperatureController(
                    settings: displaySettings,
                    enabled: true,
                    onTempChanged: dash.setTemperature,
                    onTogglePower: dash.togglePower,
                    roomTemperature:
                        dash.sensorReadings?.surroundingTemperature,
                    roomHumidity: dash.sensorReadings?.roomHumidity,
                  ),
                  ControlCards(
                    settings: displaySettings,
                    enabled: true,
                    onModeTap: () => setState(() => _sheet = _Sheet.mode),
                    onFanTap: () => setState(() => _sheet = _Sheet.fan),
                    onToggleSwing: dash.toggleSwing,
                    onToggleEco: dash.toggleEco,
                  ),
                  FilterSection(
                    groups: dash.groups,
                    selectedGroupIds: dash.selectedGroupIds,
                    onToggleGroup: (id) => dash.toggleGroup(id),
                    onDeleteGroup: isManager
                        ? (id) => setState(() => _deleteGroupId = id)
                        : null,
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
                    onAddGroup: (isManager && hasAcs)
                        ? widget.onAddGroup
                        : null,
                    selectedCount: dash.effectiveAcIds.length,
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
                settings: displaySettings,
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
