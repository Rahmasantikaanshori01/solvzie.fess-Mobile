
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kAuthTokenPrefKey = 'solvzie_auth_token_v1';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, List<String>> errors;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.errors = const {},
  });

  String? firstFieldError(String field) {
    final list = errors[field];
    if (list != null && list.isNotEmpty) return list.first;
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiResponse {
  final int statusCode;
  final Map<String, dynamic> body;

  const ApiResponse({
    required this.statusCode,
    required this.body,
  });

  dynamic get data => body['data'];

  Map<String, dynamic> get meta =>
      body['meta'] is Map<String, dynamic>
          ? body['meta'] as Map<String, dynamic>
          : const {};

  String get message => body['message']?.toString() ?? '';
}

class MultipartFilePayload {
  final String field;
  final String fileName;
  final Uint8List bytes;
  final String contentType;

  const MultipartFilePayload({
    required this.field,
    required this.fileName,
    required this.bytes,
    this.contentType = 'image/jpeg',
  });
}

abstract class ApiTransport {
  Future<ApiResponse> sendJson({
    required String method,
    required String url,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  });

  Future<ApiResponse> sendMultipart({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Map<String, String> fields,
    required List<MultipartFilePayload> files,
  });

  Future<Uint8List?> downloadBytes(String url);
}

class HttpApiTransport implements ApiTransport {
  final http.Client _client;

  HttpApiTransport({http.Client? client})
      : _client = client ?? http.Client();

  @override
  Future<ApiResponse> sendJson({
    required String method,
    required String url,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request(method, Uri.parse(url));

    request.headers.addAll(headers);

    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final streamedResponse = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));

    final response = await http.Response.fromStream(streamedResponse)
        .timeout(const Duration(seconds: 20));

    return _parseResponse(response.statusCode, response.body);
  }

  @override
  Future<ApiResponse> sendMultipart({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Map<String, String> fields,
    required List<MultipartFilePayload> files,
  }) async {
    final request = http.MultipartRequest(method, Uri.parse(url));

    request.headers.addAll(headers);
    request.fields.addAll(fields);

    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          file.field,
          file.bytes,
          filename: file.fileName,
          contentType: MediaType.parse(file.contentType),
        ),
      );
    }

    final streamedResponse = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));

    final response = await http.Response.fromStream(streamedResponse)
        .timeout(const Duration(seconds: 30));

    return _parseResponse(response.statusCode, response.body);
  }

  @override
  Future<Uint8List?> downloadBytes(String url) async {
    try {
      final request = http.Request('GET', Uri.parse(url));

      final streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));

      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      return response.bodyBytes.isEmpty ? null : response.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  ApiResponse _parseResponse(int statusCode, String text) {
    Map<String, dynamic> decoded = const {};

    if (text.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(text);

        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        decoded = {'message': text};
      }
    }

    return ApiResponse(
      statusCode: statusCode,
      body: decoded,
    );
  }
}

class ApiClient {
  final String baseUrl;
  final ApiTransport _transport;

  SharedPreferences? _prefs;
  String? _token;

  VoidCallback? onSessionExpired;

  ApiClient({
    String? baseUrl,
    ApiTransport? transport,
    SharedPreferences? preferences,
  })  : baseUrl =
            (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _transport = transport ?? HttpApiTransport(),
        _prefs = preferences;

  String? get token => _token;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<String?> loadSavedToken() async {
    if (_token != null && _token!.isNotEmpty) return _token;

    final prefs = await _getPrefs();
    final saved = prefs.getString(kAuthTokenPrefKey);

    if (saved != null && saved.isNotEmpty) {
      _token = saved;
    }

    return _token;
  }

  Future<void> setToken(
    String token, {
    required bool persist,
  }) async {
    _token = token;

    final prefs = await _getPrefs();

    if (persist) {
      await prefs.setString(kAuthTokenPrefKey, token);
    } else {
      await prefs.remove(kAuthTokenPrefKey);
    }
  }

  Future<void> clearToken() async {
    _token = null;

    final prefs = await _getPrefs();
    await prefs.remove(kAuthTokenPrefKey);
  }

  Map<String, String> _buildHeaders() {
    return <String, String>{
      'Accept': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
  }

  String _resolveUrl(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$normalized';
  }

  Future<ApiResponse> get(String path) => _request('GET', path);

  Future<ApiResponse> post(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('POST', path, body: body);

  Future<ApiResponse> patch(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('PATCH', path, body: body);

  Future<ApiResponse> delete(String path) => _request('DELETE', path);

  Future<ApiResponse> multipart(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    List<MultipartFilePayload> files = const [],
  }) async {
    await loadSavedToken();

    try {
      final res = await _transport.sendMultipart(
        method: method,
        url: _resolveUrl(path),
        headers: _buildHeaders(),
        fields: fields,
        files: files,
      );

      return await _handleResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Koneksi ke server timeout. Coba lagi sebentar.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringanmu.',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Terjadi kesalahan jaringan: $e',
      );
    }
  }

  Future<Uint8List?> downloadBytes(String url) async {
    if (url.trim().isEmpty) return null;

    final resolved = url.startsWith('http') ? url : _resolveUrl(url);

    return _transport.downloadBytes(resolved);
  }

  Future<ApiResponse> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    await loadSavedToken();

    try {
      final res = await _transport.sendJson(
        method: method,
        url: _resolveUrl(path),
        headers: _buildHeaders(),
        body: body,
      );

      return await _handleResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Koneksi ke server timeout. Coba lagi sebentar.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringanmu.',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Terjadi kesalahan jaringan: $e',
      );
    }
  }

  Future<ApiResponse> _handleResponse(ApiResponse res) async {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res;
    }

    if (res.statusCode == 401 && _token != null) {
      await clearToken();
      onSessionExpired?.call();
    }

    final parsedErrors = <String, List<String>>{};

    final rawErrors = res.body['errors'];

    if (rawErrors is Map<String, dynamic>) {
      rawErrors.forEach((key, value) {
        if (value is List) {
          parsedErrors[key] = value.map((e) => e.toString()).toList();
        } else if (value != null) {
          parsedErrors[key] = [value.toString()];
        }
      });
    }

    String msg = res.body['message']?.toString().trim() ?? '';

    if (msg.isEmpty && parsedErrors.isNotEmpty) {
      msg = parsedErrors.values.first.first;
    }

    if (msg.isEmpty) {
      msg = 'Permintaan gagal (${res.statusCode}).';
    }

    throw ApiException(
      statusCode: res.statusCode,
      message: msg,
      errors: parsedErrors,
    );
  }
}

typedef VoidCallback = void Function();
