import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

/// An error from the API, or a network failure, with a message that is safe to show the user.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  /// The HTTP status code, or 0 when the server could not be reached.
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Sends JSON requests, adds the bearer token, and turns error responses into [ApiException].
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;
  String? _token;

  /// Called when the server rejects the current token. Usually signs the user out.
  void Function()? onUnauthorized;

  void setToken(String? token) => _token = token;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, Map<String, String>? headers}) =>
      _send('POST', path, body: body, headers: headers);

  Future<dynamic> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$apiBaseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
        ...?headers,
      });
    if (body != null) {
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(apiTimeout);
      response = await http.Response.fromStream(streamed);
    } on SocketException {
      throw ApiException(0, 'Cannot reach the server. Check your connection and the API address.');
    } on TimeoutException {
      throw ApiException(0, 'The server took too long to respond. Please try again.');
    }
    return _decode(response);
  }

  dynamic _decode(http.Response response) {
    final text = utf8.decode(response.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }
    if (response.statusCode == 401 && _token != null) {
      onUnauthorized?.call();
    }
    throw ApiException(response.statusCode, _messageFrom(response.statusCode, data));
  }

  /// The backend returns RFC 7807 problem details: "errors" for validation, "detail" otherwise.
  String _messageFrom(int status, dynamic data) {
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        return errors.values.join('\n');
      }
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }
    }
    return 'Request failed ($status). Please try again.';
  }
}
