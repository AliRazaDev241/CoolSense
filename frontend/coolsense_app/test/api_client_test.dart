import 'package:flutter_test/flutter_test.dart';
import 'package:coolsense_app/core/network/api_client.dart';
import 'package:coolsense_app/features/auth/data/jwt_storage.dart';
import 'package:coolsense_app/features/auth/domain/user_models.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class FailingJwtStorage extends JwtStorage {
  FailingJwtStorage()
      : super(
          storage: const FlutterSecureStorage(),
        );

  @override
  Future<AuthToken?> getToken() async {
    throw Exception('Secure storage failed');
  }
}

void main() {
  test('ApiException contains status code and message', () {
    final exception = ApiException(statusCode: 422, message: 'Invalid email address');
    expect(exception.statusCode, 422);
    expect(exception.isValidationError, isTrue);
    expect(exception.message, 'Invalid email address');
  });

  test('ApiClient instantiates safely with failing storage wrapper', () {
    final client = ApiClient(jwtStorage: FailingJwtStorage());
    expect(client, isNotNull);
  });
}
