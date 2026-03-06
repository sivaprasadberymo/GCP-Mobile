import 'package:http/http.dart' as http;

import 'api_client.dart';

class AuthApi {
  static Future<http.Response> login({
    required String baseUrl,
    required String username,
    required String password,
  }) {
    return http.post(
      ApiClient.buildUri(baseUrl, '/api/auth/login/'),
      body: {
        'username': username,
        'password': password,
      },
    );
  }
}
