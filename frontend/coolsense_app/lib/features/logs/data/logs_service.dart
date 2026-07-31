import '../../../core/network/api_client.dart';
import '../domain/logs_models.dart';

/// Thin wrapper over ApiClient for `/logs/{log_type}`. [level] and
/// [search] are supported by the backend (api.md) but not wired into
/// the current UI — the mockup only exposes the 5 type chips — kept as
/// optional params so a future search/level filter can use this
/// unchanged.
class LogsService {
  LogsService(this._client);

  final ApiClient _client;

  Future<LogsResponse> fetchLogs(
    LogType logType, {
    int limit = 100,
    String? level,
    String? search,
  }) async {
    final query = <String, dynamic>{'limit': limit};
    if (level != null && level.isNotEmpty) query['level'] = level;
    if (search != null && search.isNotEmpty) query['search'] = search;

    final json = await _client.get(
      '/logs/${logType.apiValue}',
      queryParameters: query,
    );
    return LogsResponse.fromJson(json);
  }
}