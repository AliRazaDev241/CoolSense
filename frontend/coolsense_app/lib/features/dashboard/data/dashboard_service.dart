import '../../floors/data/ac_api.dart';
import '../../floors/data/floor_api.dart';
import 'ac_settings_api.dart';
import 'group_api.dart';
import '../domain/ac_settings.dart';
import '../domain/floor_with_acs.dart';
import '../domain/group.dart';
import '../domain/sensor_readings.dart';
export '../domain/floor_with_acs.dart';

/// Orchestrates FloorApi/AcApi/AcSettingsApi/GroupApi for
/// dashboard_screen.dart and add_group_screen.dart. Same shape as
/// floors/data/floor_service.dart.
class DashboardService {
  DashboardService(
    this._floorApi,
    this._acApi,
    this._acSettingsApi,
    this._groupApi,
  );

  final FloorApi _floorApi;
  final AcApi _acApi;
  final AcSettingsApi _acSettingsApi;
  final GroupApi _groupApi;

  /// Fetches floors, then fetches ACs per floor in parallel, zips into
  /// FloorWithAcs. Used by both Dashboard's filter tree and AddGroup's
  /// AC picker.
  Future<List<FloorWithAcs>> loadFloorsWithAcs(int buildingId) async {
    final floors = await _floorApi.listFloors(buildingId);
    final acLists = await Future.wait(floors.map((f) => _acApi.listAcs(f.id)));
    return [
      for (var i = 0; i < floors.length; i++)
        FloorWithAcs(floor: floors[i], acs: acLists[i]),
    ];
  }

  Future<List<AcGroup>> loadGroups(int buildingId) =>
      _groupApi.listGroups(buildingId);

  Future<AcGroup> createGroup({
    required String groupName,
    required int buildingId,
    required List<int> acIds,
  }) => _groupApi.createGroup(
    groupName: groupName,
    buildingId: buildingId,
    acIds: acIds,
  );

  Future<void> deleteGroup(int groupId) => _groupApi.deleteGroup(groupId);

  Future<AcSettings> fetchSettings(List<int> acIds) =>
      _acSettingsApi.fetchSettings(acIds);

  Future<void> applyUpdate(AcSettingsUpdate update) =>
      _acSettingsApi.updateSettings(update);

  Future<SensorReadings> fetchSensorReadings(List<int> acIds) =>
      _acSettingsApi.fetchSensorReadings(acIds);

  /// Merges individually-checked AC ids with all ACs belonging to
  /// checked groups, deduplicated. Pure function — no API calls.
  List<int> resolveSelectedAcIds({
    required List<int> selectedAcIds,
    required List<int> selectedGroupIds,
    required List<AcGroup> groups,
  }) {
    final resolved = <int>{...selectedAcIds};
    for (final groupId in selectedGroupIds) {
      for (final g in groups) {
        if (g.id == groupId) {
          resolved.addAll(g.acIds);
          break;
        }
      }
    }
    return resolved.toList();
  }
}
