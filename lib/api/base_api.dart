import 'package:http/http.dart' as http;

import 'api_client.dart';

class BaseApi {
  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    return ApiClient.get(context, '/api/base/$path');
  }

  static Future<http.Response> post(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.post(context, '/api/base/$path', body: body);
  }

  static Future<http.Response> put(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.put(context, '/api/base/$path', body: body);
  }

  static Future<http.Response> delete(
    ApiContext context,
    String path,
  ) {
    return ApiClient.delete(context, '/api/base/$path');
  }
}
