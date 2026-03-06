import 'package:http/http.dart' as http;

import 'api_client.dart';

class WardApi {
  static Future<http.Response> get(
    ApiContext context,
    String path,
  ) {
    return ApiClient.get(context, '/api/ward/$path');
  }
}
