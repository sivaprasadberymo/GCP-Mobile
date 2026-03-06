import 'package:http/http.dart' as http;

import 'api_client.dart';

class EmployeeApi {
  static String _withBasePath(String path) {
    final cleanedPath = path.startsWith('/') ? path.substring(1) : path;
    return '/api/employee/$cleanedPath';
  }

  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    return ApiClient.get(context, _withBasePath(path));
  }

  static Future<http.Response> post(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.post(context, _withBasePath(path), body: body);
  }

  static Future<http.Response> put(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.put(context, _withBasePath(path), body: body);
  }

  static Future<http.Response> delete(
    ApiContext context,
    String path,
  ) {
    return ApiClient.delete(context, _withBasePath(path));
  }

  static Future<http.Response> fetchEmployee(
    ApiContext context, {
    required int employeeId,
  }) {
    return ApiClient.get(
      context,
      _withBasePath('employees/$employeeId'),
    );
  }

  static Future<http.Response> multipart(
    ApiContext context, {
    required String method,
    required String path,
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
  }) async {
    final request = http.MultipartRequest(
      method,
      ApiClient.buildUri(context.baseUrl, _withBasePath(path)),
    );
    request.fields.addAll(fields);
    if (fileField != null &&
        filePath != null &&
        filePath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath(fileField, filePath),
      );
    }
    request.headers['Authorization'] = 'Bearer ${context.token}';
    final response = await request.send();
    final result = await http.Response.fromStream(response);
    ApiClient.logIfAuthOrNotFound(
      method: method,
      uri: ApiClient.buildUri(context.baseUrl, _withBasePath(path)),
      statusCode: result.statusCode,
    );
    return result;
  }
}
