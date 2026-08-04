import '../../../core/network/api_client.dart';
import '../domain/brand.dart';

/// Wraps GET /brands/. Read-only — brands aren't user-editable, so
/// unlike AcApi there's no create/update/delete here.
class BrandApi {
  BrandApi(this._client);

  final ApiClient _client;

  Future<List<Brand>> fetchBrands() async {
    final json = await _client.get('/brands/');
    // ApiClient wraps bare-list responses as {'data': [...]}.
    final data = json['data'] as List<dynamic>? ?? const [];
    return data
        .map((item) => Brand.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
