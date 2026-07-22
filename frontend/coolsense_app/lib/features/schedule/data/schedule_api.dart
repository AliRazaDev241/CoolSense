import '../../../core/network/api_client.dart';
import '../domain/schedule.dart';

class ScheduleApi {
  ScheduleApi(this._client);
  final ApiClient _client;

  Future<List<Schedule>> getSchedules(int buildingId) async {
    final json = await _client.get('/schedule/$buildingId');
    final list = json['data'] as List;
    return list
        .map((e) => Schedule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Schedule> createSchedule(ScheduleWriteRequest req) async {
    final json = await _client.post('/schedule', data: req.toJson());
    return Schedule.fromJson(json);
  }

  Future<Schedule> updateSchedule(int scheduleId, ScheduleWriteRequest req) async {
    final json = await _client.patch('/schedule/$scheduleId', data: req.toJson());
    return Schedule.fromJson(json);
  }

  Future<void> deleteSchedule(int scheduleId) {
    return _client.delete('/schedule/$scheduleId');
  }
}