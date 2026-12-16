import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class ChatGift {
  const ChatGift({
    required this.id,
    required this.iconUrl,
    required this.coins,
  });

  final int id;
  final String iconUrl;
  final num coins;
}

class ChatDetailController extends GetxController {
  final GetConnect _connect = GetConnect();
  final ImagePicker _imagePicker = ImagePicker();
  final creator = <String, String>{}.obs;
  final messageController = TextEditingController();
  final scrollController = ScrollController();
  final messages = <Map<String, dynamic>>[].obs;
  final gifts = <ChatGift>[].obs;
  final isSending = false.obs;
  final isSendingImage = false.obs;
  final isSendingGift = false.obs;
  final isLoadingGifts = false.obs;
  final isGiftPickerOpen = false.obs;
  final deletingMessageId = ''.obs;
  final selectedMessageId = ''.obs;
  final isLoadingMessages = false.obs;
  final messageLoadError = ''.obs;
  final giftLoadError = ''.obs;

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
    fetchGifts();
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

  Future<void> fetchGifts() async {
    isLoadingGifts.value = true;
    giftLoadError.value = '';

    try {
      final url = ApiEndpoints.giftsUrl;
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[GET GIFTS API] Request Method: GET');
      print('[GET GIFTS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print('[GET GIFTS API] Response Code: ${response.statusCode}');
      print('[GET GIFTS API] Response Body: ${response.body}');

      if (!response.isOk) {
        giftLoadError.value =
            'Could not load gifts (${response.statusCode ?? 'no response'}).';
        return;
      }

      if (response.body is! List) {
        giftLoadError.value = 'The gifts API returned an unexpected response.';
        return;
      }

      final loadedGifts = <ChatGift>[];
      for (final item in response.body as List) {
        if (item is! Map) {
          giftLoadError.value = 'The gifts API returned an invalid item.';
          return;
        }

        final id = int.tryParse(item['id']?.toString() ?? '');
        final iconUrl = item['icon']?.toString().trim() ?? '';
        final coins = num.tryParse(item['coins']?.toString() ?? '');
        if (id == null || id <= 0 || iconUrl.isEmpty || coins == null) {
          giftLoadError.value = 'The gifts API returned an invalid item.';
          return;
        }
        loadedGifts.add(ChatGift(id: id, iconUrl: iconUrl, coins: coins));
      }
      gifts.assignAll(loadedGifts);
    } catch (error) {
      print('[GET GIFTS API] Error: $error');
      giftLoadError.value = 'Could not load gifts. Please try again.';
    } finally {
      isLoadingGifts.value = false;
    }
  }

  void toggleGiftPicker() {
    isGiftPickerOpen.toggle();
  }

  Future<void> sendGift(ChatGift gift) async {
    if (isSendingGift.value) return;

    final receiverId = int.tryParse(creator['id'] ?? '') ?? 0;
    if (receiverId <= 0) {
      _showGiftError('Creator ID is not available.');
      return;
    }

    isSendingGift.value = true;
    try {
      var senderId = await SessionService.getUserId();
      if (senderId <= 0) senderId = SessionService.cachedUserId;
      if (senderId <= 0) {
        _showGiftError('Please log in to send a gift.');
        return;
      }

      final url = ApiEndpoints.giftDetailsUrl;
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final body = {
        'user_id': receiverId,
        'sender_id': senderId,
        'gift_id': gift.id,
        'earnings': gift.coins * 0.2,
      };

      print('[SEND GIFT API] Request Method: POST');
      print('[SEND GIFT API] Endpoint: $url');
      print('[SEND GIFT API] Request Body: $body');
      final response = await _connect.post(url, body, headers: headers);
      print('[SEND GIFT API] Response Code: ${response.statusCode}');
      print('[SEND GIFT API] Response Body: ${response.body}');

      if (!response.isOk) {
        _showGiftError(
          _giftResponseMessage(response.body, response.statusCode),
        );
        return;
      }

      isGiftPickerOpen.value = false;
      Get.snackbar(
        'Gift sent',
        'Your gift was sent successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } catch (error) {
      print('[SEND GIFT API] Error: $error');
      _showGiftError('Could not send gift. Please try again.');
    } finally {
      isSendingGift.value = false;
    }
  }

  String _giftResponseMessage(dynamic body, int? statusCode) {
    if (body is Map) {
      final detail = body['detail'] ?? body['message'] ?? body['error'];
      if (detail != null && detail.toString().trim().isNotEmpty) {
        return detail.toString();
      }
    }

    return 'Could not send gift (${statusCode ?? 'no response'}).';
  }

  void _showGiftError(String message) {
    Get.snackbar(
      'Unable to send gift',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F1834),
      colorText: Colors.white,
    );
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
    final imageAttachment =
        raw['message_type']?.toString().toLowerCase() == 'image'
        ? raw['attachment']
        : null;

    return {
      'message_id': (raw['message_id'] ?? raw['id'] ?? '').toString(),
      'sender': isCurrentUser ? 'user' : 'creator',
      'text': text?.toString() ?? '',
      'image_url': _normalizeImageUrl(
        raw['image_url'] ??
            raw['image'] ??
            raw['photo_url'] ??
            raw['file_url'] ??
            raw['media_url'] ??
            imageAttachment,
      ),
    };
  }

  String _normalizeImageUrl(dynamic value) {
    if (value is Map) {
      value = value['url'] ?? value['image_url'] ?? value['path'];
    }
    final path = value?.toString().trim() ?? '';
    if (path.isEmpty) return '';
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return path;
    final base = BaseUrl.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$base/${path.replaceFirst(RegExp(r'^/+'), '')}';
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

  void showImageSourcePicker() {
    Get.bottomSheet(
      Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1F1834),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white,
                ),
                title: const Text(
                  'Choose from gallery',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Get.back();
                  pickAndSendImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.white,
                ),
                title: const Text(
                  'Take a photo',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Get.back();
                  pickAndSendImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Future<void> pickAndSendImage(ImageSource source) async {
    if (isSendingImage.value) return;
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) await sendImage(image);
    } catch (e) {
      print('[SEND CHAT IMAGE API] Image picker error: $e');
      _showSendError('Could not select image: $e');
    }
  }

  Future<void> sendImage(XFile image) async {
    if (isSendingImage.value) return;

    final chatId = int.tryParse(creator['chat_id'] ?? '') ?? 0;
    if (chatId <= 0) {
      _showSendError(
        'Chat ID is not available. Reopen the chat and try again.',
      );
      return;
    }

    isSendingImage.value = true;
    try {
      var senderId = await SessionService.getUserId();
      if (senderId <= 0) senderId = SessionService.cachedUserId;
      if (senderId <= 0) {
        _showSendError('Please log in to send images.');
        return;
      }

      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        _showSendError('The selected image is empty.');
        return;
      }
      final filename = image.name.isNotEmpty ? image.name : 'chat_image.jpg';
      final contentType = image.mimeType ?? _imageContentType(filename);
      final url = ApiEndpoints.sendChatImageUrl(chatId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final formData = FormData({
        'sender_id': senderId.toString(),
        'image': MultipartFile(
          bytes,
          filename: filename,
          contentType: contentType,
        ),
      });

      print('[SEND CHAT IMAGE API] Request Method: POST');
      print('[SEND CHAT IMAGE API] Endpoint: $url');
      print('[SEND CHAT IMAGE API] Form Field: sender_id=$senderId');
      print(
        '[SEND CHAT IMAGE API] Upload: $filename (${bytes.length} bytes, $contentType)',
      );
      final response = await _connect.post(url, formData, headers: headers);
      print('[SEND CHAT IMAGE API] Response Code: ${response.statusCode}');
      print('[SEND CHAT IMAGE API] Response Body: ${response.body}');

      if (!response.isOk) {
        _showSendError(
          'Could not send image (${response.statusCode ?? 'no response'}).',
        );
        return;
      }

      messages.add({
        'message_id': _extractMessageId(response.body) ?? '',
        'sender': 'user',
        'text': '',
        'image_url': '',
        'image_bytes': bytes,
      });
      _scrollToBottom();
      await fetchMessages();
    } catch (e) {
      print('[SEND CHAT IMAGE API] Error: $e');
      _showSendError('Could not send image: $e');
    } finally {
      isSendingImage.value = false;
    }
  }

  String _imageContentType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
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
