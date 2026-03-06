import 'package:http/http.dart' as http;

import 'api_client.dart';

class FaceDetectionApi {
  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    return ApiClient.get(context, '/api/facedetection/$path');
  }

  static Future<http.Response> uploadSetupImage({
    required ApiContext context,
    required String filePath,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      ApiClient.buildUri(context.baseUrl, '/api/facedetection/setup/'),
    );
    request.headers['Authorization'] = 'Bearer ${context.token}';
    request.files.add(await http.MultipartFile.fromPath('image', filePath));
    final streamedResponse = await request.send();
    return http.Response.fromStream(streamedResponse);
  }

  static Future<http.Response> put(
    ApiContext context,
    String path, {
    Object? body,
  }) {
    return ApiClient.put(context, '/api/facedetection/$path', body: body);
  }
}
