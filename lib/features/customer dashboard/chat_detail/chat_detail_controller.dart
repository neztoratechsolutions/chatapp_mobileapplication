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
  final deletingMessageId = ''.obs;
  final selectedMessageId = ''.obs;
  final isLoadingMessages = false.obs;
  final messageLoadError = ''.obs;

  Map<String, dynamic>? get selectedMessage {
    final selectedId = selectedMessageId.value;
    if (selectedId.isEmpty) return null;
    for (final message in messages) {
      if (message['message_id']?.toString() == selectedId) return message;
    }
    return null;
  }

  void selectMessage(Map<String, dynamic> message) {
    final messageId = message['message_id']?.toString() ?? '';
    if (messageId.isEmpty) return;
    selectedMessageId.value = selectedMessageId.value == messageId
        ? ''
        : messageId;
  }

  void clearMessageSelection() {
    selectedMessageId.value = '';
  }

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    if (Get.arguments != null) {
      creator.addAll(Map<String, String>.from(Get.arguments));
    }
    fetchMessages();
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

  Future<void> fetchMessages() async {
    final chatId = int.tryParse(creator['chat_id'] ?? '') ?? 0;
    if (chatId <= 0) {
      messageLoadError.value = 'Chat ID is not available.';
      return;
    }

    isLoadingMessages.value = true;
    messageLoadError.value = '';
    try {
      var userId = await SessionService.getUserId();
      if (userId <= 0) userId = SessionService.cachedUserId;
      if (userId <= 0) {
        messageLoadError.value = 'Please log in to load messages.';
        return;
      }

      final url = ApiEndpoints.chatMessagesUrl(chatId: chatId, userId: userId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[GET CHAT MESSAGES API] Request Method: GET');
      print('[GET CHAT MESSAGES API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print('[GET CHAT MESSAGES API] Response Code: ${response.statusCode}');
      print('[GET CHAT MESSAGES API] Response Body: ${response.body}');

      if (!response.isOk) {
        messageLoadError.value =
            'Could not load messages (${response.statusCode ?? 'no response'}).';
        return;
      }

      final responseMessages = _extractMessages(response.body);
      if (responseMessages == null) {
        messageLoadError.value =
            'The messages API returned an unexpected response.';
        return;
      }

      final loadedMessages = <Map<String, dynamic>>[];
      for (final item in responseMessages) {
        if (item is! Map) {
          messageLoadError.value =
              'The messages API returned an invalid message.';
          return;
        }
        loadedMessages.add(_normalizeMessage(item, userId));
      }
      messages.assignAll(loadedMessages);
      _scrollToBottom();
    } catch (e) {
      print('[GET CHAT MESSAGES API] Error: $e');
      messageLoadError.value = 'Could not load messages: $e';
    } finally {
      isLoadingMessages.value = false;
    }
  }

  List? _extractMessages(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;

    for (final key in ['messages', 'data', 'results', 'chat']) {
      final value = body[key];
      if (value is List) return value;
      final nestedMessages = _extractMessages(value);
      if (nestedMessages != null) return nestedMessages;
    }
    return null;
  }

  Map<String, dynamic> _normalizeMessage(Map raw, int currentUserId) {
    final sender = raw['sender'];
    final senderMap = sender is Map ? sender : null;
    final senderId =
        raw['sender_id'] ??
        raw['sender_user_id'] ??
        raw['from_user_id'] ??
        raw['user_id'] ??
        raw['customer_id'] ??
        raw['creator_id'] ??
        senderMap?['id'] ??
        (sender is num || int.tryParse(sender?.toString() ?? '') != null
            ? sender
            : null);
    final senderType =
        (raw['sender_type'] ??
                raw['sender_role'] ??
                (sender is String ? sender : ''))
            .toString()
            .toLowerCase();
    final isCurrentUser =
        senderId?.toString() == currentUserId.toString() ||
        const {'user', 'customer', 'me', 'self'}.contains(senderType);
    final text =
        raw['message'] ??
        raw['text'] ??
        raw['content'] ??
        raw['message_text'] ??
        raw['body'];

    return {
      'message_id': (raw['message_id'] ?? raw['id'] ?? '').toString(),
      'sender': isCurrentUser ? 'user' : 'creator',
      'text': text?.toString() ?? '',
    };
  }

  String? _extractMessageId(dynamic body) {
    if (body is! Map) return null;

    final candidates = [
      body,
      if (body['data'] is Map) body['data'] as Map,
      if (body['message'] is Map) body['message'] as Map,
    ];
    for (final candidate in candidates) {
      final id = candidate['message_id'] ?? candidate['id'];
      if (id != null && id.toString().isNotEmpty) return id.toString();
    }
    return null;
  }

  Future<void> sendMessage() async {
    if (isSending.value) return;

    final text = messageController.text.trim();
    if (text.isEmpty) return;

    final chatId = int.tryParse(creator['chat_id'] ?? '') ?? 0;
    if (chatId <= 0) {
      _showSendError(
        'Chat ID is not available. Reopen the chat and try again.',
      );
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

      final url = ApiEndpoints.chatMessagesUrl(chatId: chatId, userId: userId);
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
        'message_id': _extractMessageId(response.body) ?? '',
        'sender': 'user',
        'text': text,
        'time': _formatTime(DateTime.now()),
      });
      _scrollToBottom();
      if (messages.last['message_id'] == '') {
        await fetchMessages();
      }
    } catch (e) {
      print('[SEND CHAT MESSAGE API] Error: $e');
      _showSendError('Could not send message: $e');
    } finally {
      isSending.value = false;
    }
  }

  Future<void> confirmDeleteMessage(Map<String, dynamic> message) async {
    final shouldDelete = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF1F1834),
        title: const Text(
          'Delete message?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This message will be removed from the chat.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (shouldDelete == true) await deleteMessage(message);
  }

  Future<void> deleteMessage(Map<String, dynamic> message) async {
    if (deletingMessageId.value.isNotEmpty) return;

    final messageId = message['message_id']?.toString() ?? '';
    final chatId = int.tryParse(creator['chat_id'] ?? '') ?? 0;
    if (messageId.isEmpty || chatId <= 0) {
      _showDeleteError('Message ID or chat ID is not available.');
      return;
    }

    deletingMessageId.value = messageId;
    try {
      var userId = await SessionService.getUserId();
      if (userId <= 0) userId = SessionService.cachedUserId;
      if (userId <= 0) {
        _showDeleteError('Please log in to delete messages.');
        return;
      }

      final url = ApiEndpoints.chatMessageUrl(
        chatId: chatId,
        messageId: messageId,
        userId: userId,
      );
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[DELETE CHAT MESSAGE API] Request Method: DELETE');
      print('[DELETE CHAT MESSAGE API] Endpoint: $url');
      final response = await _connect.delete(url, headers: headers);
      print('[DELETE CHAT MESSAGE API] Response Code: ${response.statusCode}');
      print('[DELETE CHAT MESSAGE API] Response Body: ${response.body}');

      if (!response.isOk) {
        _showDeleteError(
          'Could not delete message (${response.statusCode ?? 'no response'}).',
        );
        return;
      }

      messages.removeWhere(
        (item) => item['message_id']?.toString() == messageId,
      );
      clearMessageSelection();
      Get.snackbar(
        'Message deleted',
        'The message was removed from the chat.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } catch (e) {
      print('[DELETE CHAT MESSAGE API] Error: $e');
      _showDeleteError('Could not delete message: $e');
    } finally {
      deletingMessageId.value = '';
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

  void _showDeleteError(String message) {
    Get.snackbar(
      'Delete failed',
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
    final hour = dateTime.hour > 12
        ? dateTime.hour - 12
        : (dateTime.hour == 0 ? 12 : dateTime.hour);
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}
