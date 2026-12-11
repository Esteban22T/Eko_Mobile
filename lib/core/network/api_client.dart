import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.details,
  });

  final int statusCode;
  final String message;
  final Object? details;

  @override
  String toString() => message;
}

Map<String, String> apiExceptionFieldErrors(
  ApiException error, {
  required Map<String, List<String>> fieldKeywords,
}) {
  final details = error.details;
  final explicitField = details is Map
      ? (details['field'] ?? details['campo'])?.toString().toLowerCase()
      : null;

  if (explicitField != null) {
    for (final entry in fieldKeywords.entries) {
      if (entry.key.toLowerCase() == explicitField ||
          entry.value.any((alias) => alias.toLowerCase() == explicitField)) {
        return {entry.key: error.message};
      }
    }
  }

  final normalizedMessage = error.message.toLowerCase();
  for (final entry in fieldKeywords.entries) {
    if (entry.value.any(
      (keyword) => normalizedMessage.contains(keyword.toLowerCase()),
    )) {
      return {entry.key: error.message};
    }
  }

  return {'form': error.message};
}

String _errorMessage(Map<String, dynamic> data, int statusCode) {
  final message = data['message']?.toString();
  final details = data['details'];
  if (details == null || details.toString().isEmpty) {
    return message ?? 'No se pudo completar la solicitud ($statusCode).';
  }
  if (details is Map) {
    if (details.containsKey('field') || details.containsKey('code')) {
      return message ?? 'No se pudo completar la solicitud ($statusCode).';
    }
    final readable = details.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join(', ');
    return '${message ?? 'Error de validación.'} $readable';
  }
  if (details is List) {
    return '${message ?? 'Error de validación.'} ${details.join(', ')}';
  }
  return '${message ?? 'Error de validación.'} $details';
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.onUnauthorized,
  })  : _client = client ?? http.Client(),
        baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'API_BASE_URL',
                  defaultValue: 'https://api-de-proyecto.onrender.com/',
                ))
            .replaceFirst(RegExp(r'/$'), '');

  final http.Client _client;
  final String baseUrl;
  void Function()? onUnauthorized;
  String? token;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return _send('GET', path, queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> post(String path, [Object? body]) {
    return _send('POST', path, body: body);
  }

  Future<Map<String, dynamic>> put(String path, [Object? body]) {
    return _send('PUT', path, body: body);
  }

  Future<Map<String, dynamic>> patch(String path, [Object? body]) {
    return _send('PATCH', path, body: body);
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send('DELETE', path);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: queryParameters,
    );
    final headers = <String, String>{'Content-Type': 'application/json'};
    final activeToken = token;
    if (activeToken != null && activeToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $activeToken';
    }

    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : _decodeBody(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) {
          token = null;
          onUnauthorized?.call();
        }
        throw ApiException(
          statusCode: response.statusCode,
          message: _errorMessage(decoded, response.statusCode),
          details: decoded['details'],
        );
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on http.ClientException catch (error) {
      throw ApiException(
        statusCode: 0,
        message: 'No se pudo conectar con el servidor: ${error.message}',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'La solicitud al servidor excedió el tiempo de espera.',
      );
    } on FormatException {
      throw const ApiException(
        statusCode: 0,
        message: 'El servidor devolvió una respuesta JSON inválida.',
      );
    }
  }

  Map<String, dynamic> _decodeBody(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('La respuesta no es un objeto JSON.');
  }

  void close() => _client.close();
}
