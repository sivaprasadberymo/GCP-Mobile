import 'package:http/http.dart' as http;

import 'api_client.dart';

class NotificationsApi {
  static Future<http.Response> fetchUnread({
    required ApiContext context,
    required int page,
  }) {
    return ApiClient.get(
      context,
      '/api/notifications/notifications/list/unread?page=$page',
    );
  }

  static Future<http.Response> fetchUnreadCount({
    required ApiContext context,
  }) {
    return ApiClient.get(
      context,
      '/api/notifications/notifications/list/unread',
    );
  }

  static Future<http.Response> fetchAll({
    required ApiContext context,
    required int page,
  }) {
    return ApiClient.get(
      context,
      '/api/notifications/notifications/list/all?page=$page',
    );
  }

  static Future<http.Response> fetchAllFirstPage({
    required ApiContext context,
  }) {
    return ApiClient.get(
      context,
      '/api/notifications/notifications/list/all',
    );
  }

  static Future<http.Response> markAllRead({
    required ApiContext context,
  }) {
    return ApiClient.post(
      context,
      '/api/notifications/notifications/bulk-read/',
    );
  }

  static Future<http.Response> bulkDelete({
    required ApiContext context,
  }) {
    return ApiClient.delete(
      context,
      '/api/notifications/notifications/bulk-delete/',
    );
  }

  static Future<http.Response> deleteNotification({
    required ApiContext context,
    required int notificationId,
  }) {
    return ApiClient.delete(
      context,
      '/api/notifications/notifications/$notificationId/',
    );
  }

  static Future<http.Response> markRead({
    required ApiContext context,
    required int notificationId,
  }) {
    return ApiClient.post(
      context,
      '/api/notifications/notifications/$notificationId/',
    );
  }

  static Future<http.Response> bulkDeleteUnread({
    required ApiContext context,
  }) {
    return ApiClient.delete(
      context,
      '/api/notifications/notifications/bulk-delete-unread/',
    );
  }
}
