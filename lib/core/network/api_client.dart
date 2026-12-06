import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
  final HttpClient _httpClient;

  HttpApiTransport({HttpClient? httpClient})
      : _httpClient = httpClient ?? HttpClient()
          ..connectionTimeout = const Duration(seconds: 15);

  @override
  Future<ApiResponse> sendJson({
    required String method,
    required String url,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(url);
    final req = await _httpClient
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 20));

    headers.forEach((key, value) {
      req.headers.set(key, value);
    });

    if (body != null) {
      final encoded = utf8.encode(jsonEncode(body));
      req.headers.contentType = ContentType.json;
      req.contentLength = encoded.length;
      req.add(encoded);
    }

    final res = await req.close().timeout(const Duration(seconds: 20));
    final text = await utf8.decodeStream(res);
    return _parseResponse(res.statusCode, text);
  }

  @override
  Future<ApiResponse> sendMultipart({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Map<String, String> fields,
    required List<MultipartFilePayload> files,
  }) async {
    final uri = Uri.parse(url);
    final boundary = '----solvzie${DateTime.now().microsecondsSinceEpoch}';
    final bytesBuilder = BytesBuilder();

    fields.forEach((key, value) {
      bytesBuilder.add(utf8.encode('--$boundary\r\n'));
      bytesBuilder.add(
        utf8.encode('Content-Disposition: form-data; name="$key"\r\n\r\n'),
      );
      bytesBuilder.add(utf8.encode('$value\r\n'));
    });

    for (final file in files) {
      bytesBuilder.add(utf8.encode('--$boundary\r\n'));
      bytesBuilder.add(
        utf8.encode(
          'Content-Disposition: form-data; name="${file.field}"; filename="${file.fileName}"\r\n',
        ),
      );
      bytesBuilder.add(utf8.encode('Content-Type: ${file.contentType}\r\n\r\n'));
      bytesBuilder.add(file.bytes);
      bytesBuilder.add(utf8.encode('\r\n'));
    }

    bytesBuilder.add(utf8.encode('--$boundary--\r\n'));
    final payload = bytesBuilder.toBytes();

    final req = await _httpClient
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 30));

    headers.forEach((key, value) {
      req.headers.set(key, value);
    });
    req.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );
    req.contentLength = payload.length;
    req.add(payload);

    final res = await req.close().timeout(const Duration(seconds: 30));
    final text = await utf8.decodeStream(res);
    return _parseResponse(res.statusCode, text);
  }

  @override
  Future<Uint8List?> downloadBytes(String url) async {
    try {
      final uri = Uri.parse(url);
      final req = await _httpClient
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return null;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in res) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      return bytes.isEmpty ? null : bytes;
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
    return ApiResponse(statusCode: statusCode, body: decoded);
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
  })  : baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(RegExp(r'/+$'), ''),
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

  Future<void> setToken(String token, {required bool persist}) async {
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
      if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    };
  }

  String _resolveUrl(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$normalized';
  }

  Future<ApiResponse> get(String path) => _request('GET', path);

  Future<ApiResponse> post(String path, {Map<String, dynamic>? body}) =>
      _request('POST', path, body: body);

  Future<ApiResponse> patch(String path, {Map<String, dynamic>? body}) =>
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
      return _handleResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Koneksi ke server timeout. Coba lagi sebentar.',
      );
    } on SocketException {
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
      return _handleResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Koneksi ke server timeout. Coba lagi sebentar.',
      );
    } on SocketException {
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
