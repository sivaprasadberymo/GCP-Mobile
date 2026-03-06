import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiContext {
  final String baseUrl;
  final String token;

  const ApiContext({
    required this.baseUrl,
    required this.token,
  });

  Uri uri(String path) => ApiClient.buildUri(baseUrl, path);

  Map<String, String> get jsonHeaders => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
}

class ApiClient {
  static void logIfAuthOrNotFound({
    required String method,
    required Uri uri,
    required int statusCode,
  }) {
    if (statusCode == 401 || statusCode == 404) {
      debugPrint('[API $method] $statusCode ${uri.toString()}');
    }
  }
  static Future<ApiContext?> contextFromPrefs({
    SharedPreferences? prefs,
  }) async {
    final effectivePrefs = prefs ?? await SharedPreferences.getInstance();
    final token = effectivePrefs.getString('token');
    final baseUrl = effectivePrefs.getString('typed_url');

    if (token == null || baseUrl == null) return null;

    return ApiContext(baseUrl: baseUrl, token: token);
  }

  static Uri buildUri(String baseUrl, String path) {
    final cleanedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final cleanedPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$cleanedBase/$cleanedPath');
  }

  static String pathWithQuery(Uri uri) {
    return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
  }

  static Future<http.Response?> getByUri(
    Uri uri, {
    SharedPreferences? prefs,
    Duration? timeout,
  }) {
    return getFromPrefs(
      pathWithQuery(uri),
      prefs: prefs,
      timeout: timeout,
    );
  }

  static Future<http.Response?> postByUri(
    Uri uri, {
    SharedPreferences? prefs,
    Object? body,
    Duration? timeout,
  }) {
    return postFromPrefs(
      pathWithQuery(uri),
      prefs: prefs,
      body: body,
      timeout: timeout,
    );
  }

  static Future<http.Response?> putByUri(
    Uri uri, {
    SharedPreferences? prefs,
    Object? body,
    Duration? timeout,
  }) {
    return putFromPrefs(
      pathWithQuery(uri),
      prefs: prefs,
      body: body,
      timeout: timeout,
    );
  }

  static Future<http.Response?> deleteByUri(
    Uri uri, {
    SharedPreferences? prefs,
    Duration? timeout,
  }) {
    return deleteFromPrefs(
      pathWithQuery(uri),
      prefs: prefs,
      timeout: timeout,
    );
  }

  static Future<http.Response?> getFromPrefs(
    String path, {
    SharedPreferences? prefs,
    Duration? timeout,
  }) async {
    final context = await contextFromPrefs(prefs: prefs);
    if (context == null) return null;
    final future = get(context, path);
    return timeout == null ? future : future.timeout(timeout);
  }

  static Future<http.Response?> postFromPrefs(
    String path, {
    SharedPreferences? prefs,
    Object? body,
    Duration? timeout,
  }) async {
    final context = await contextFromPrefs(prefs: prefs);
    if (context == null) return null;
    final future = post(context, path, body: body);
    return timeout == null ? future : future.timeout(timeout);
  }

  static Future<http.Response?> putFromPrefs(
    String path, {
    SharedPreferences? prefs,
    Object? body,
    Duration? timeout,
  }) async {
    final context = await contextFromPrefs(prefs: prefs);
    if (context == null) return null;
    final future = put(context, path, body: body);
    return timeout == null ? future : future.timeout(timeout);
  }

  static Future<http.Response?> deleteFromPrefs(
    String path, {
    SharedPreferences? prefs,
    Duration? timeout,
  }) async {
    final context = await contextFromPrefs(prefs: prefs);
    if (context == null) return null;
    final future = delete(context, path);
    return timeout == null ? future : future.timeout(timeout);
  }

  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    final uri = context.uri(path);
    return http.get(uri, headers: context.jsonHeaders).then((response) {
      logIfAuthOrNotFound(
        method: 'GET',
        uri: uri,
        statusCode: response.statusCode,
      );
      return response;
    });
  }

  static Future<http.Response> post(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    final uri = context.uri(path);
    return http
        .post(uri, headers: context.jsonHeaders, body: body)
        .then((response) {
      logIfAuthOrNotFound(
        method: 'POST',
        uri: uri,
        statusCode: response.statusCode,
      );
      return response;
    });
  }

  static Future<http.Response> put(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    final uri = context.uri(path);
    return http
        .put(uri, headers: context.jsonHeaders, body: body)
        .then((response) {
      logIfAuthOrNotFound(
        method: 'PUT',
        uri: uri,
        statusCode: response.statusCode,
      );
      return response;
    });
  }

  static Future<http.Response> delete(
    ApiContext context,
    String path,
  ) {
    final uri = context.uri(path);
    return http.delete(uri, headers: context.jsonHeaders).then((response) {
      logIfAuthOrNotFound(
        method: 'DELETE',
        uri: uri,
        statusCode: response.statusCode,
      );
      return response;
    });
  }
}
