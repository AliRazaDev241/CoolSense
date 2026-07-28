import '../../../core/network/api_client.dart';
import '../domain/technician_models.dart';

/// Thin wrapper over ApiClient for `/technician` — no state, no
/// caching, just request/response mapping. TechnicianProvider owns
/// state; this owns the HTTP shape.

class TechnicianService {
  TechnicianService(this._client);

  final ApiClient _client;

  /// GET /technician. Backend supports an optional `search` query
  /// param (partial username match), included here for completeness —
  /// TechnicianProvider currently filters client-side instead (matches
  /// existing member/manager list screens), so this is safe to call
  /// with or without [search].
  Future<List<Technician>> list({String? search}) async {
    final json = await _client.get(
      '/technician',
      queryParameters: (search != null && search.trim().isNotEmpty)
          ? {'search': search.trim()}
          : null,
    );
    final raw = json['data'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => Technician.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /technician. Returns 201 with the created technician.
  Future<Technician> create(CreateTechnicianRequest request) async {
    final json = await _client.post('/technician', data: request.toJson());
    return Technician.fromJson(json);
  }

  /// PATCH /technician/{id}. [request] should already be pruned to
  /// only the fields that changed — see UpdateTechnicianRequest.toJson.
  Future<Technician> update(int id, UpdateTechnicianRequest request) async {
    final json = await _client.patch(
      '/technician/$id',
      data: request.toJson(),
    );
    return Technician.fromJson(json);
  }

  /// DELETE /technician/{id}. 204 No Content — nothing to return.
  Future<void> delete(int id) async {
    await _client.delete('/technician/$id');
  }
}