import 'dart:async';
import 'package:coolsense_app/features/dashboard/domain/sensor_readings.dart';
import 'package:flutter/foundation.dart';

import '../data/dashboard_service.dart';
import '../domain/ac_settings.dart';
import '../domain/group.dart';

/// Owns Dashboard/Remote screen state: floors+ACs, groups, current
/// selection, and the resolved AC settings for that selection. Controls
/// (temp/power/mode/fan/swing/eco) write optimistically then confirm
/// via the bulk PATCH.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._service);

  final DashboardService _service;

  int? _buildingId;

  List<FloorWithAcs> floorsWithAcs = [];
  List<AcGroup> groups = [];
  AcSettings? settings;
  SensorReadings? sensorReadings;

  final Set<int> selectedGroupIds = {};
  final Set<int> selectedAcIds = {};

  bool isLoading = false;
  bool isApplying = false;
  String? errorMessage;

  Timer? _tempDebounce;

  List<int> get effectiveAcIds {
    if (selectedGroupIds.isEmpty && selectedAcIds.isEmpty) return [];
    return _service.resolveSelectedAcIds(
      selectedAcIds: selectedAcIds.toList(),
      selectedGroupIds: selectedGroupIds.toList(),
      groups: groups,
    );
  }

  Future<void> loadAll(int buildingId) async {
    _buildingId = buildingId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      // Fire both immediately — groupsFuture doesn't block settings/sensor
      // fetch below, it only needs to resolve before UI reads `groups`.
      final floorsFuture = _service.loadFloorsWithAcs(buildingId);
      final groupsFuture = _service.loadGroups(buildingId);

      floorsWithAcs = await floorsFuture;

      // Default to "all ACs in the building" selected so the remote is
      // visible on first load. Only seed this on a genuinely fresh
      // load — if there's already a selection (e.g. returning to this
      // screen), leave the user's choice alone.
      if (selectedAcIds.isEmpty && selectedGroupIds.isEmpty) {
        selectedAcIds.addAll(
          floorsWithAcs.expand((f) => f.acs.map((ac) => ac.id)),
        );
      }

      // This now overlaps with groupsFuture still in flight instead of
      // waiting for it first.
      await _refreshSettings();

      groups = await groupsFuture;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshSettings() async {
    final ids = effectiveAcIds;
    if (ids.isEmpty) {
      settings = null;
      sensorReadings = null;
      return;
    }
    final results = await Future.wait([
      _service.fetchSettings(ids),
      _service.fetchSensorReadings(ids),
    ]);
    settings = results[0] as AcSettings;
    sensorReadings = results[1] as SensorReadings;
  }

  Future<void> toggleGroup(int groupId) async {
    if (!selectedGroupIds.add(groupId)) selectedGroupIds.remove(groupId);
    await _onSelectionChanged();
  }

  Future<void> toggleAc(int acId) async {
    if (!selectedAcIds.add(acId)) selectedAcIds.remove(acId);
    await _onSelectionChanged();
  }

  /// Replaces the current selection with exactly one AC — used when
  /// jumping to the dashboard from a specific AC's "Remote" button
  /// (AcDevicesScreen). Single _onSelectionChanged call, unlike
  /// clearSelection() + toggleAc() which would trigger two settings
  /// fetches.
  Future<void> selectOnlyAc(int acId) async {
    selectedGroupIds.clear();
    selectedAcIds
      ..clear()
      ..add(acId);
    await _onSelectionChanged();
  }

  Future<void> selectAllAcs(List<int> acIds) async {
    final allSelected = acIds.every(selectedAcIds.contains);
    if (allSelected) {
      selectedAcIds.removeAll(acIds);
    } else {
      selectedAcIds.addAll(acIds);
    }
    await _onSelectionChanged();
  }

  Future<void> clearSelection() async {
    selectedGroupIds.clear();
    selectedAcIds.clear();
    await _onSelectionChanged();
  }

  Future<void> _onSelectionChanged() async {
    notifyListeners();
    try {
      await _refreshSettings();
    } catch (e) {
      errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> createGroup(String groupName, {required List<int> acIds}) async {
    if (_buildingId == null || acIds.isEmpty) return;
    final group = await _service.createGroup(
      groupName: groupName,
      buildingId: _buildingId!,
      acIds: acIds,
    );
    groups = [...groups, group];
    notifyListeners();
  }

  Future<void> deleteGroup(int groupId) async {
    await _service.deleteGroup(groupId);
    groups = groups.where((g) => g.id != groupId).toList();
    selectedGroupIds.remove(groupId);
    await _onSelectionChanged();
  }

  /// Guards every control action below. Returns false (and surfaces an
  /// error as plain text via `errorMessage`) if nothing is selected,
  /// instead of silently no-op'ing.
  bool _ensureSelection() {
    if (effectiveAcIds.isEmpty) {
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<void> _apply(AcSettingsUpdate update) async {
    errorMessage = null;
    isApplying = true;
    notifyListeners();
    try {
      await _service.applyUpdate(update);
    } catch (e) {
      errorMessage = e.toString();
      await _refreshSettings();
    } finally {
      isApplying = false;
      notifyListeners();
    }
  }

  void setTemperature(double value) {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    settings = AcSettings(
      temperature: Aggregate(value: value, isMixed: false),
      temperatureAnchor: value,
      isPowerOn: current.isPowerOn,
      mode: current.mode,
      fanSpeed: current.fanSpeed,
      swingEnabled: current.swingEnabled,
      ecoMode: current.ecoMode,
    );
    notifyListeners();

    _tempDebounce?.cancel();
    _tempDebounce = Timer(const Duration(milliseconds: 400), () {
      _apply(AcSettingsUpdate(acIds: effectiveAcIds, temperature: value));
    });
  }

  void togglePower() {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    final newValue =
        !(current.isPowerOn.value ?? false); // was: !current.isPowerOn.value
    settings = AcSettings(
      temperature: current.temperature,
      temperatureAnchor: current.temperatureAnchor,
      isPowerOn: Aggregate(value: newValue, isMixed: false),
      mode: current.mode,
      fanSpeed: current.fanSpeed,
      swingEnabled: current.swingEnabled,
      ecoMode: current.ecoMode,
    );
    notifyListeners();
    _apply(AcSettingsUpdate(acIds: effectiveAcIds, isPowerOn: newValue));
  }

  void setMode(String mode) {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    settings = AcSettings(
      temperature: current.temperature,
      temperatureAnchor: current.temperatureAnchor,
      isPowerOn: current.isPowerOn,
      mode: Aggregate(value: mode, isMixed: false),
      fanSpeed: current.fanSpeed,
      swingEnabled: current.swingEnabled,
      ecoMode: current.ecoMode,
    );
    notifyListeners();
    _apply(AcSettingsUpdate(acIds: effectiveAcIds, mode: mode));
  }

  void setFanSpeed(String fanSpeed) {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    settings = AcSettings(
      temperature: current.temperature,
      temperatureAnchor: current.temperatureAnchor,
      isPowerOn: current.isPowerOn,
      mode: current.mode,
      fanSpeed: Aggregate(value: fanSpeed, isMixed: false),
      swingEnabled: current.swingEnabled,
      ecoMode: current.ecoMode,
    );
    notifyListeners();
    _apply(AcSettingsUpdate(acIds: effectiveAcIds, fanSpeed: fanSpeed));
  }

  void toggleSwing() {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    final newValue =
        !(current.swingEnabled.value ??
            false); // was: !current.swingEnabled.value
    settings = AcSettings(
      temperature: current.temperature,
      temperatureAnchor: current.temperatureAnchor,
      isPowerOn: current.isPowerOn,
      mode: current.mode,
      fanSpeed: current.fanSpeed,
      swingEnabled: Aggregate(value: newValue, isMixed: false),
      ecoMode: current.ecoMode,
    );
    notifyListeners();
    _apply(AcSettingsUpdate(acIds: effectiveAcIds, swingEnabled: newValue));
  }

  void toggleEco() {
    if (!_ensureSelection()) return;
    final current = settings;
    if (current == null) return;
    final newValue = !(current.ecoMode.value ?? false);
    settings = AcSettings(
      temperature: current.temperature,
      temperatureAnchor: current.temperatureAnchor,
      isPowerOn: current.isPowerOn,
      mode: current.mode,
      fanSpeed: current.fanSpeed,
      swingEnabled: current.swingEnabled,
      ecoMode: Aggregate(value: newValue, isMixed: false),
    );
    notifyListeners();
    _apply(AcSettingsUpdate(acIds: effectiveAcIds, ecoMode: newValue));
  }

  @override
  void dispose() {
    _tempDebounce?.cancel();
    super.dispose();
  }
}
