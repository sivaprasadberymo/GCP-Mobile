import 'package:http/http.dart' as http;

import 'api_client.dart';

class AttendanceApi {
  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    return ApiClient.get(context, '/api/attendance/$path');
  }

  static Future<http.Response> post(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.post(context, '/api/attendance/$path', body: body);
  }

  static Future<http.Response> put(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.put(context, '/api/attendance/$path', body: body);
  }

  static Future<http.Response> delete(
    ApiContext context,
    String path,
  ) {
    return ApiClient.delete(context, '/api/attendance/$path');
  }

  static Future<http.Response> convertMailTemplate({
    required ApiContext context,
    required String templateId,
    required String employeeId,
  }) async {
    final request = http.MultipartRequest(
      'PUT',
      ApiClient.buildUri(context.baseUrl, '/api/attendance/converted-mail-template'),
    );
    request.headers['Authorization'] = 'Bearer ${context.token}';
    request.fields['template_id'] = templateId;
    request.fields['employee_id'] = employeeId;
    final streamedResponse = await request.send();
    return http.Response.fromStream(streamedResponse);
  }

  static Future<http.Response> sendOfflineEmployeeMail({
    required ApiContext context,
    required String employeeId,
    required String subject,
    required String body,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      ApiClient.buildUri(
        context.baseUrl,
        '/api/attendance/offline-employee-mail-send',
      ),
    );
    request.headers['Authorization'] = 'Bearer ${context.token}';
    request.fields['employee_id'] = employeeId;
    request.fields['subject'] = subject;
    request.fields['body'] = body;
    final streamedResponse = await request.send();
    return http.Response.fromStream(streamedResponse);
  }
}
