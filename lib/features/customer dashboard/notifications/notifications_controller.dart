import 'package:get/get.dart';

import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class CustomerNotification {
  const CustomerNotification({
    required this.type,
    required this.title,
    required this.message,
    required this.dateTime,
    required this.isRead,
  });

  final String type;
  final String title;
  final String message;
  final DateTime dateTime;
  final bool isRead;

  factory CustomerNotification.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Notification entry is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final type = json['type'];
    final title = json['title'];
    final message = json['message'];
    final dateTime = json['date_time'];
    final isRead = json['is_read'];

    if (type is! String ||
        title is! String ||
        message is! String ||
        dateTime is! String ||
        isRead is! bool) {
      throw const FormatException('Notification entry has invalid fields');
    }

    final parsedDateTime = DateTime.tryParse(dateTime);
    if (parsedDateTime == null) {
      throw const FormatException('Notification date_time is invalid');
    }

    return CustomerNotification(
      type: type,
      title: title,
      message: message,
      dateTime: parsedDateTime,
      isRead: isRead,
    );
  }
}

class NotificationsController extends GetxController {
  final notificationsList = <CustomerNotification>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final customerId = await SessionService.getUserId();
      if (customerId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final token = await SessionService.getToken();
      final url = ApiEndpoints.customerNotificationsUrl(customerId);
      final response = await _connect.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('[CUSTOMER_NOTIFICATIONS] URL: $url');
      print('[CUSTOMER_NOTIFICATIONS] Status code: ${response.statusCode}');
      print('[CUSTOMER_NOTIFICATIONS] Response body: ${response.body}');

      if (response.statusCode != 200 || response.body == null) {
        throw Exception(
          'Customer notifications GET failed with status ${response.statusCode}',
        );
      }

      final notifications = _parseNotifications(response.body);
      notificationsList.assignAll(notifications);
    } on Exception catch (error) {
      errorMessage.value = 'Unable to load notifications. Please try again.';
      print('[CUSTOMER_NOTIFICATIONS] Error: $error');
    } finally {
      isLoading.value = false;
    }
  }

  void clearNotification(int index) {
    if (index >= 0 && index < notificationsList.length) {
      notificationsList.removeAt(index);
    }
  }

  void clearAll() {
    notificationsList.clear();
  }

  List<CustomerNotification> _parseNotifications(Object? responseBody) {
    Object? value = responseBody;
    if (value is Map && value['data'] != null) {
      value = value['data'];
    }
    if (value is! Map || value['notifications'] is! List) {
      throw const FormatException(
        'Customer notifications response has no notifications list',
      );
    }

    return (value['notifications'] as List)
        .map(CustomerNotification.fromJson)
        .toList();
  }
}
