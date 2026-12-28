/// ORCA Financing - Network / API Client
///
/// Low-level HTTP client that communicates with the ORCA API.
/// Handles authentication headers, JSON serialization, error
/// normalization, and automatic logout on 401.
///
/// The base URL is supplied from [apiBase] (see core/config),
/// which is injected at build time via `--dart-define`.
library orca_frontend.core.network.api_client;

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:orca_frontend/core/config/app_config.dart';
import 'package:orca_frontend/core/storage/shared_prefs.dart';

/// Result of an API request.
class ApiResponse {
  final int statusCode;
  final dynamic data;

  ApiResponse({
    required this.statusCode,
    required this.data,
  });
}

/// Low-level HTTP client for the ORCA API.
class ApiClient {
  ApiClient({
    this.token,
    required this.onUnauthorized,
  });

  /// Current bearer token (nullable).
  final String? token;

  /// Callback invoked when a 401 response is received.
  final void Function() onUnauthorized;

  /// Builds request headers including the bearer token when present.
  Map<String, String> _headers(String? authToken) => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  /// Performs an HTTP request and returns a decoded [ApiResponse].
  ///
  /// Throws an [Exception] with a localized message on non-2xx responses.
  /// On 401, invokes [onUnauthorized] before throwing.
  Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$apiBase$path');
    final authToken = token ?? StorageService.instance.getToken();
    final headers = _headers(authToken);

    late http.Response response;

    switch (method.toUpperCase()) {
      case 'POST':
        response = await http.post(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;
      case 'PATCH':
        response = await http.patch(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;
      case 'PUT':
        response = await http.put(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;
      case 'DELETE':
        response = await http.delete(uri, headers: headers);
        break;
      default:
        response = await http.get(uri, headers: headers);
    }

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'message': response.body};
    }

    final map =
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

    if (response.statusCode == 401) {
      onUnauthorized();
      throw Exception(
        map['error'] ??
            map['message'] ??
            'Your session expired. Please sign in again.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        map['error'] ??
            map['message'] ??
            'Request failed (${response.statusCode})',
      );
    }

    return ApiResponse(statusCode: response.statusCode, data: data);
  }
}
