import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:eko_mobile/core/network/api_client.dart';

void main() {
  test('sends JSON content type and the active bearer token', () async {
    final client = ApiClient(
      baseUrl: 'http://example.test',
      client: MockClient((request) async {
        expect(request.url.path, '/api/auth/me');
        expect(request.headers['content-type'], 'application/json');
        expect(request.headers['authorization'], 'Bearer jwt-test');
        return http.Response(
          jsonEncode({'ok': true, 'usuario': {'id': 7}}),
          200,
        );
      }),
    )..token = 'jwt-test';

    final response = await client.get('/api/auth/me');

    expect(response['usuario']['id'], 7);
    client.close();
  });

  test('exposes backend errors and clears an expired session', () async {
    var sessionCleared = false;
    final client = ApiClient(
      baseUrl: 'http://example.test',
      onUnauthorized: () => sessionCleared = true,
      client: MockClient((_) async => http.Response(
            jsonEncode({
              'ok': false,
              'message': 'Token inválido o expirado.',
            }),
            401,
          )),
    )..token = 'expired';

    await expectLater(
      client.get('/api/auth/me'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.message,
              'message',
              'Token inválido o expirado.',
            ),
      ),
    );

    expect(sessionCleared, isTrue);
    expect(client.token, isNull);
    client.close();
  });
}
