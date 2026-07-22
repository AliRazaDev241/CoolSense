import '../../../core/network/api_client.dart';
import '../domain/ac.dart';

/// Thin wrapper over the AC device endpoints (list/create/update/delete
/// all live now). Manager-or-technician gating for write ops happens
/// server-side; client just calls and surfaces the 403 via ApiException.
class AcApi {
  AcApi(this._client);

  final ApiClient _client;

  Future<List<Ac>> listAcs(int floorId, {String? search}) async {
    final json = await _client.get(
      '/ac/floor/$floorId',
      queryParameters: (search != null && search.isNotEmpty)
          ? {'search': search}
          : null,
    );
    final list = json['data'] as List;
    return list.map((e) => Ac.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Ac> createAc({
    required int floorId,
    required String deviceName,
    required String brand,
    required String model,
  }) async {
    final json = await _client.post(
      '/ac',
      data: {
        'floor_id': floorId,
        'device_name': deviceName,
        'brand': brand,
        'model': model,
      },
    );
    return Ac.fromJson(json);
  }

  Future<Ac> updateAc(
    int acId, {
    String? deviceName,
    String? brand,
    String? model,
  }) async {
    final json = await _client.patch(
      '/ac/$acId',
      data: {
        if (deviceName != null) 'device_name': deviceName,
        if (brand != null) 'brand': brand,
        if (model != null) 'model': model,
      },
    );
    return Ac.fromJson(json);
  }

  Future<void> deleteAc(int acId) async {
    await _client.delete('/ac/$acId');
  }
}