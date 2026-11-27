import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class ChatDetailController extends GetxController {
  final GetConnect _connect = GetConnect();
  final creator = <String, String>{}.obs;
  final messageController = TextEditingController();
  final scrollController = ScrollController();
  final messages = <Map<String, dynamic>>[].obs;
  final isSending = false.obs;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    if (Get.arguments != null) {
      creator.addAll(Map<String, String>.from(Get.arguments));
    }
    // Auto scroll to bottom initially
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  @override
  void onClose() {
    messageController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> sendMessage() async {
    if (isSending.value) return;

    final text = messageController.text.trim();
    if (text.isEmpty) return;

    final chatId = int.tryParse(creator['chat_id'] ?? '') ?? 0;
    if (chatId <= 0) {
      _showSendError('Chat ID is not available. Reopen the chat and try again.');
      return;
    }

    isSending.value = true;
    try {
      var userId = await SessionService.getUserId();
      if (userId <= 0) userId = SessionService.cachedUserId;
      if (userId <= 0) {
        _showSendError('Please log in to send messages.');
        return;
      }

      final url = ApiEndpoints.chatMessagesUrl(
        chatId: chatId,
        userId: userId,
      );
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final body = {'message': text};

      print('[SEND CHAT MESSAGE API] Request Method: POST');
      print('[SEND CHAT MESSAGE API] Request URL: $url');
      print('[SEND CHAT MESSAGE API] Request Body: $body');
      final response = await _connect.post(url, body, headers: headers);
      print('[SEND CHAT MESSAGE API] Response Code: ${response.statusCode}');
      print('[SEND CHAT MESSAGE API] Response Body: ${response.body}');

      if (!response.isOk) {
        final responseBody = response.body;
        final message = responseBody is Map
            ? (responseBody['message'] ??
                    responseBody['detail'] ??
                    responseBody['error'] ??
                    'Could not send message.')
                .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                ? responseBody.toString()
                : 'Could not send message.');
        _showSendError(message);
        return;
      }

      messageController.clear();
      messages.add({
        'sender': 'user',
        'text': text,
        'time': _formatTime(DateTime.now()),
      });
      _scrollToBottom();
    } catch (e) {
      print('[SEND CHAT MESSAGE API] Error: $e');
      _showSendError('Could not send message: $e');
    } finally {
      isSending.value = false;
    }
  }

  void _showSendError(String message) {
    Get.snackbar(
      'Message failed',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F1834),
      colorText: Colors.white,
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent + 100,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour > 12 ? dateTime.hour - 12 : (dateTime.hour == 0 ? 12 : dateTime.hour);
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

}
