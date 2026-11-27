import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class ChatController extends GetxController {
  final GetConnect _connect = GetConnect();
  final conversations = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final openingUserId = 0.obs;

  int _currentUserId = 0;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      _currentUserId = await SessionService.getUserId();
      if (_currentUserId <= 0) {
        _currentUserId = SessionService.cachedUserId;
      }
      if (_currentUserId <= 0) {
        errorMessage.value = 'Please log in to view users.';
        return;
      }

      final url = ApiEndpoints.usersUrl;
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CHAT USERS API] Request Method: GET');
      print('[CHAT USERS API] Request URL: $url');
      final response = await _connect.get(url, headers: headers);
      print('[CHAT USERS API] Response Code: ${response.statusCode}');
      print('[CHAT USERS API] Response Body: ${response.body}');

      if (!response.isOk) {
        errorMessage.value =
            'Could not load users (${response.statusCode ?? 'no response'}): '
            '${_responseMessage(response.body)}';
        return;
      }

      if (response.body is! List) {
        errorMessage.value = 'The users API returned an unexpected response.';
        return;
      }

      final users = <Map<String, dynamic>>[];
      for (final item in response.body as List) {
        if (item is! Map) {
          errorMessage.value = 'The users API returned an invalid user record.';
          return;
        }

        final user = Map<String, dynamic>.from(item);
        final userId = int.tryParse(user['id']?.toString() ?? '');
        if (userId == null) {
          errorMessage.value = 'A user record is missing its ID.';
          return;
        }
        if (userId != _currentUserId) users.add(user);
      }
      conversations.assignAll(users);
    } catch (e) {
      print('[CHAT USERS API] Error: $e');
      errorMessage.value = 'Could not load users: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> openChat(Map<String, dynamic> user) async {
    if (openingUserId.value != 0) return;

    final otherUserId = int.tryParse(user['id']?.toString() ?? '');
    if (otherUserId == null || otherUserId <= 0) {
      _showError('User ID is not available.');
      return;
    }
    if (_currentUserId <= 0) {
      _showError('Please log in to start a chat.');
      return;
    }

    openingUserId.value = otherUserId;
    try {
      final url = ApiEndpoints.chatWithUrl(
        otherUserId: otherUserId,
        userId: _currentUserId,
      );
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CREATE CHAT API] Request Method: POST');
      print('[CREATE CHAT API] Request URL: $url');
      print('[CREATE CHAT API] Request Body: null');
      final response = await _connect.post(url, null, headers: headers);
      print('[CREATE CHAT API] Response Code: ${response.statusCode}');
      print('[CREATE CHAT API] Response Body: ${response.body}');

      if (!response.isOk) {
        _showError(
          'Chat failed (${response.statusCode ?? 'no response'}): '
          '${_responseMessage(response.body)}',
        );
        return;
      }

      final chatId = _extractChatId(response.body);
      if (chatId == null) {
        _showError('The chat API succeeded but did not return a chat ID.');
        return;
      }

      final photo = user['profile_photo']?.toString() ?? '';
      Get.toNamed(
        '/chat-detail',
        arguments: {
          'id': otherUserId.toString(),
          'name': user['display_name']?.toString() ?? '',
          'image': buildFullImageUrl(photo),
          'chat_id': chatId.toString(),
        },
      );
    } catch (e) {
      print('[CREATE CHAT API] Error: $e');
      _showError('Could not start chat: $e');
    } finally {
      openingUserId.value = 0;
    }
  }

  String buildFullImageUrl(String path) {
    final cleanPath = path.trim();
    if (cleanPath.isEmpty ||
        cleanPath.startsWith('http://') ||
        cleanPath.startsWith('https://')) {
      return cleanPath;
    }
    final baseUrl = BaseUrl.baseUrl.endsWith('/')
        ? BaseUrl.baseUrl
        : '${BaseUrl.baseUrl}/';
    final relativePath = cleanPath.startsWith('/')
        ? cleanPath.substring(1)
        : cleanPath;
    return '$baseUrl$relativePath';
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

  String _responseMessage(dynamic body) {
    if (body is Map) {
      return (body['message'] ?? body['detail'] ?? body['error'] ?? body)
          .toString();
    }
    final text = body?.toString().trim() ?? '';
    return text.isEmpty ? 'No response body.' : text;
  }

  void _showError(String message) {
    Get.snackbar(
      'Unable to open chat',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F1834),
      colorText: Colors.white,
    );
  }
}
