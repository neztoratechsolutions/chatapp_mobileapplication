import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class InboxController extends GetxController {
  // Selected tab: 'Dashboard', 'Profile Setup', 'KYC', 'Gallery', 'Pricing', 'Earnings', 'Gifts', 'Inbox'
  final selectedTab = 'Inbox'.obs;

  // Status: Online / Offline
  final isOnline = true.obs;
  final isUpdatingStatus = false.obs;
  final userId = 0.obs;

  final GetConnect _connect = GetConnect();
  final conversations = <Map<String, dynamic>>[].obs;
  final chatCount = 0.obs;
  final isLoadingCustomers = false.obs;
  final openingCustomerId = 0.obs;
  final customerLoadError = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 15);
    _loadSession();
    fetchCustomers();
  }

  Future<void> _loadSession() async {
    final id = await SessionService.getUserId();
    if (id > 0) userId.value = id;
  }

  Future<void> fetchCustomers() async {
    isLoadingCustomers.value = true;
    customerLoadError.value = '';
    try {
      final url = ApiEndpoints.customersUrl;
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[GET CUSTOMERS API] Request Method: GET');
      print('[GET CUSTOMERS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print('[GET CUSTOMERS API] Response Code: ${response.statusCode}');
      print('[GET CUSTOMERS API] Response Body: ${response.body}');

      if (!response.isOk) {
        customerLoadError.value =
            'Could not load customers (${response.statusCode ?? 'no response'}).';
        return;
      }

      final customerRecords = _extractCustomerRecords(response.body);
      if (customerRecords == null) {
        customerLoadError.value =
            'The customers API returned an unexpected response.';
        return;
      }

      final loadedCustomers = <Map<String, dynamic>>[];
      for (final record in customerRecords) {
        if (record is! Map) {
          customerLoadError.value =
              'The customers API returned an invalid customer.';
          return;
        }

        final customer = record['customer'] is Map
            ? record['customer'] as Map
            : record;
        final customerId =
            record['customer_id'] ??
            record['user_id'] ??
            customer['customer_id'] ??
            customer['user_id'] ??
            customer['id'] ??
            record['id'];
        final name =
            record['display_name'] ??
            record['name'] ??
            record['full_name'] ??
            record['customer_name'] ??
            customer['display_name'] ??
            customer['name'] ??
            customer['full_name'] ??
            customer['customer_name'] ??
            customerId ??
            '';
        final avatar =
            record['profile_photo'] ??
            record['profile_picture'] ??
            record['avatar'] ??
            record['image'] ??
            customer['profile_photo'] ??
            customer['profile_picture'] ??
            customer['avatar'] ??
            customer['image'] ??
            '';
        final rawLatestMessage =
            record['last_message'] ??
            record['latest_message'] ??
            record['last_message_text'] ??
            record['message'] ??
            '';
        final latestMessage = rawLatestMessage is Map
            ? rawLatestMessage['message'] ??
                  rawLatestMessage['text'] ??
                  rawLatestMessage['content'] ??
                  ''
            : rawLatestMessage;
        final time =
            record['last_message_at'] ??
            record['updated_at'] ??
            record['time'] ??
            (rawLatestMessage is Map ? rawLatestMessage['created_at'] : null) ??
            '';
        final chatRate =
            record['chat_amount'] ??
            record['chat_rate'] ??
            customer['chat_amount'] ??
            customer['chat_rate'] ??
            '';
        final unread =
            record['unread_count'] ?? record['unread'] ?? 0;
        final online =
            record['is_online'] ?? record['online'] ?? customer['is_online'];

        loadedCustomers.add({
          'customer_id': customerId?.toString() ?? '',
          'chat_id':
              (record['chat_id'] ?? record['conversation_id'] ?? '').toString(),
          'name': name.toString(),
          'avatar': _buildProfilePhotoUrl(avatar),
          'message': latestMessage.toString(),
          'time': time.toString(),
          'chat': chatRate.toString(),
          'unread': int.tryParse(unread.toString()) ?? 0,
          'online': online == true ||
              online?.toString().toLowerCase() == 'true' ||
              online?.toString() == '1' ||
              online?.toString().toLowerCase() == 'online',
        });
      }
      chatCount.value = loadedCustomers.length;
      conversations.assignAll(loadedCustomers);
    } catch (e) {
      print('[GET CUSTOMERS API] Error: $e');
      customerLoadError.value = 'Could not load customers: $e';
    } finally {
      isLoadingCustomers.value = false;
    }
  }

  List? _extractCustomerRecords(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;

    for (final key in ['customers', 'data', 'results']) {
      final value = body[key];
      if (value is List) return value;
      final nestedRecords = _extractCustomerRecords(value);
      if (nestedRecords != null) return nestedRecords;
    }
    if (body.containsKey('id') ||
        body.containsKey('customer_id') ||
        body.containsKey('user_id')) {
      return [body];
    }
    return null;
  }

  String _buildProfilePhotoUrl(dynamic value) {
    final path = value?.toString().trim() ?? '';
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.encodeFull(path);
    }

    final base = BaseUrl.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = path.replaceAll(RegExp(r'^/+'), '').replaceAll(r'\', '/');
    return Uri.encodeFull('$base/$cleanPath');
  }

  Future<void> openCustomerChat(Map<String, dynamic> customer) async {
    if (openingCustomerId.value != 0) return;

    final customerId = int.tryParse(
      customer['customer_id']?.toString() ?? '',
    );
    if (customerId == null || customerId <= 0) {
      _showInboxError('Customer ID is not available.');
      return;
    }

    openingCustomerId.value = customerId;
    try {
      var currentUserId = userId.value;
      if (currentUserId <= 0) {
        currentUserId = await SessionService.getUserId();
        if (currentUserId <= 0) {
          currentUserId = SessionService.cachedUserId;
        }
        if (currentUserId > 0) userId.value = currentUserId;
      }
      if (currentUserId <= 0) {
        _showInboxError('Please log in to open this inbox.');
        return;
      }

      var chatId = int.tryParse(customer['chat_id']?.toString() ?? '');
      if (chatId == null || chatId <= 0) {
        final url = ApiEndpoints.chatWithUrl(
          otherUserId: customerId,
          userId: currentUserId,
        );
        final token = await SessionService.getToken();
        final headers = {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        };

        print('[CREATOR INBOX CHAT API] Request Method: POST');
        print('[CREATOR INBOX CHAT API] Endpoint: $url');
        print('[CREATOR INBOX CHAT API] Request Body: null');
        final response = await _connect.post(url, null, headers: headers);
        print(
          '[CREATOR INBOX CHAT API] Response Code: ${response.statusCode}',
        );
        print('[CREATOR INBOX CHAT API] Response Body: ${response.body}');

        if (!response.isOk) {
          _showInboxError(
            'Could not open chat (${response.statusCode ?? 'no response'}).',
          );
          return;
        }

        chatId = _extractChatId(response.body);
        if (chatId == null || chatId <= 0) {
          _showInboxError('The chat API did not return a valid chat ID.');
          return;
        }
      }

      Get.toNamed(
        '/inbox-chat-details',
        arguments: {
          'id': customerId.toString(),
          'customer_id': customerId.toString(),
          'chat_id': chatId.toString(),
          'name': customer['name']?.toString() ?? '',
          'image': customer['avatar']?.toString() ?? '',
          'chat': customer['chat']?.toString() ?? '',
        },
      );
    } catch (e) {
      print('[CREATOR INBOX CHAT API] Error: $e');
      _showInboxError('Could not open chat: $e');
    } finally {
      openingCustomerId.value = 0;
    }
  }

  int? _extractChatId(dynamic body) {
    if (body is! Map) return null;

    final chat = body['chat'] is Map ? body['chat'] as Map : null;
    final data = body['data'] is Map ? body['data'] as Map : null;
    final value =
        body['chat_id'] ??
        body['id'] ??
        chat?['chat_id'] ??
        chat?['id'] ??
        data?['chat_id'] ??
        data?['id'];
    return int.tryParse(value?.toString() ?? '');
  }

  void _showInboxError(String message) {
    Get.snackbar(
      'Inbox',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F1834),
      colorText: Colors.white,
    );
  }

  Future<void> toggleOnlineStatus() async {
    if (isUpdatingStatus.value) return;
    isUpdatingStatus.value = true;

    final targetStatus = !isOnline.value;

    try {
      if (userId.value <= 0) {
        userId.value = await SessionService.getUserId();
      }
      if (userId.value <= 0) {
        Get.snackbar(
          'Login Required',
          'Please log in to update your online status.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        return;
      }

      final body = {
        'user_id': userId.value,
        'is_online': targetStatus,
      };

      final token = await SessionService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      Response response = await _connect.post(
        ApiEndpoints.userStatusUrl,
        body,
        headers: headers,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body != null && response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['is_online'] != null) {
            isOnline.value = resMap['is_online'] == true;
          } else {
            isOnline.value = targetStatus;
          }
        } else {
          isOnline.value = targetStatus;
        }

        Get.snackbar(
          'Status Updated',
          isOnline.value ? 'You are now Online' : 'You are now Offline',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: isOnline.value ? const Color(0xFF0F3223) : const Color(0xFF221F35),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      Get.snackbar(
        'Status Update Failed',
        'Could not update online status: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  void changeTab(String tabName) {
    if (tabName == 'Dashboard') {
      Get.offNamed('/creator-dashboard');
    } else if (tabName == 'Profile Setup') {
      Get.offNamed('/profile-setup');
    } else if (tabName == 'KYC') {
      Get.offNamed('/kyc-verify');
    } else if (tabName == 'Gallery') {
      Get.offNamed('/creator-gallery');
    } else if (tabName == 'Pricing') {
      Get.offNamed('/creator-pricing');
    } else if (tabName == 'Earnings') {
      Get.offNamed('/creator-earnings');
    } else if (tabName == 'Gifts') {
      Get.offNamed('/gifts-received');
    } else if (tabName == 'Logout') {
      confirmLogout();
    } else {
      selectedTab.value = tabName;
    }
  }

  void confirmLogout() {
    Get.defaultDialog(
      title: 'Logout',
      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      middleText: 'Are you sure you want to logout?',
      middleTextStyle: const TextStyle(color: Colors.white70),
      backgroundColor: const Color(0xFF17132F),
      textConfirm: 'Yes',
      textCancel: 'No',
      confirmTextColor: Colors.white,
      cancelTextColor: Colors.white70,
      buttonColor: const Color(0xFFFF58D6),
      onConfirm: () {
        Get.back();
        logout();
      },
    );
  }

  Future<void> logout() async {
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      await _connect.post(ApiEndpoints.logoutUrl, {}, headers: headers);
    } catch (_) {}
    await SessionService.clearSession();
    Get.offAllNamed('/login');
  }
}
