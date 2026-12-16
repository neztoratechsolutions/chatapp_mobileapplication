import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'chat_detail_controller.dart';

class ChatDetailView extends GetView<ChatDetailController> {
  const ChatDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final accentColor = const Color(0xFFFF58D6);
    final primaryColor = const Color(0xFF8D32F0);

    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 10.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Obx(() {
                      final selectedMessage = controller.selectedMessage;
                      if (selectedMessage != null) {
                        final isDeleting =
                            controller.deletingMessageId.value ==
                            controller.selectedMessageId.value;
                        return Row(
                          children: [
                            IconButton(
                              onPressed: controller.clearMessageSelection,
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                '1 selected',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete message',
                              onPressed: isDeleting
                                  ? null
                                  : () => controller.confirmDeleteMessage(
                                      selectedMessage,
                                    ),
                              icon: isDeleting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white70,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.delete_outline,
                                      color: Colors.white,
                                    ),
                            ),
                          ],
                        );
                      }

                      final avatarUrl = controller.creator['image'] ?? '';
                      return Row(
                        children: [
                          IconButton(
                            onPressed: () => Get.back(),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 4),
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.grey.shade900,
                            backgroundImage: avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                            child: avatarUrl.isEmpty
                                ? const Icon(Icons.person, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              controller.creator['name'] ?? 'Creator',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 1),

            // Message List Area
            Expanded(
              child: Obx(() {
                if (controller.messages.isEmpty) {
                  if (controller.isLoadingMessages.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white70),
                    );
                  }
                  return Center(
                    child: Text(
                      controller.messageLoadError.value.isNotEmpty
                          ? controller.messageLoadError.value
                          : 'No messages yet',
                      style: const TextStyle(color: Colors.white54),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return ListView.builder(
                  controller: controller.scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  itemCount: controller.messages.length,
                  itemBuilder: (context, index) {
                    final msg = controller.messages[index];
                    final isUser = msg['sender'] == 'user';
                    final messageId = msg['message_id']?.toString() ?? '';
                    final canDelete = isUser && messageId.isNotEmpty;
                    final isSelected =
                        controller.selectedMessageId.value == messageId;
                    final imageUrl = msg['image_url']?.toString() ?? '';
                    final imageBytes = msg['image_bytes'];
                    final text = msg['text']?.toString() ?? '';

                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: GestureDetector(
                        onLongPress: canDelete
                            ? () => controller.selectMessage(msg)
                            : null,
                        onTap:
                            canDelete &&
                                controller.selectedMessageId.value.isNotEmpty
                            ? () => controller.selectMessage(msg)
                            : null,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 12.0,
                          ),
                          decoration: BoxDecoration(
                            gradient: isUser
                                ? LinearGradient(
                                    colors: [primaryColor, accentColor],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  )
                                : null,
                            color: isUser ? null : const Color(0xFF1B1632),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20),
                            ),
                            border: isSelected
                                ? Border.all(color: Colors.white, width: 2)
                                : isUser
                                ? null
                                : Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (imageBytes is Uint8List)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(
                                    imageBytes,
                                    width:
                                        MediaQuery.of(context).size.width *
                                        0.55,
                                    height: 190,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (imageUrl.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    imageUrl,
                                    width:
                                        MediaQuery.of(context).size.width *
                                        0.55,
                                    height: 190,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const SizedBox(
                                        width: 190,
                                        height: 120,
                                        child: Center(
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            color: Colors.white54,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              if (text.isNotEmpty) ...[
                                if (imageBytes is Uint8List ||
                                    imageUrl.isNotEmpty)
                                  const SizedBox(height: 8),
                                Text(
                                  text,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),

            // Bottom Input Panel
            Container(
              padding: const EdgeInsets.only(
                left: 8.0,
                right: 8.0,
                top: 10.0,
                bottom: 8.0,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF0F0B21),
                border: Border(
                  top: BorderSide(color: Colors.white10, width: 0.5),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(() {
                    if (!controller.isGiftPickerOpen.value) {
                      return const SizedBox.shrink();
                    }
                    final isSendingGift = controller.isSendingGift.value;

                    if (controller.isLoadingGifts.value &&
                        controller.gifts.isEmpty) {
                      return const SizedBox(
                        height: 120,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF58D6),
                          ),
                        ),
                      );
                    }

                    if (controller.giftLoadError.value.isNotEmpty &&
                        controller.gifts.isEmpty) {
                      return SizedBox(
                        height: 120,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.giftLoadError.value,
                                style: const TextStyle(color: Colors.white70),
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: controller.fetchGifts,
                                child: const Text(
                                  'Retry',
                                  style: TextStyle(color: Color(0xFFFF58D6)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (controller.gifts.isEmpty) {
                      return const SizedBox(
                        height: 120,
                        child: Center(
                          child: Text(
                            'No gifts available.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      );
                    }

                    return SizedBox(
                      height: 176,
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                        itemCount: controller.gifts.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemBuilder: (context, index) {
                          final gift = controller.gifts[index];
                          return InkWell(
                            onTap: isSendingGift
                                ? null
                                : () => controller.sendGift(gift),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1B1632),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Image.network(
                                gift.iconUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.card_giftcard_rounded,
                                      color: Colors.white38,
                                      size: 32,
                                    ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Show gifts',
                        onPressed: controller.toggleGiftPicker,
                        icon: const Icon(
                          Icons.card_giftcard_rounded,
                          color: Colors.white70,
                        ),
                      ),
                      Obx(
                        () => IconButton(
                          tooltip: 'Send image',
                          onPressed: controller.isSendingImage.value
                              ? null
                              : controller.showImageSourcePicker,
                          icon: controller.isSendingImage.value
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white70,
                                  ),
                                )
                              : const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: Colors.white70,
                                ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B1632),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: TextField(
                            controller: controller.messageController,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message',
                              hintStyle: const TextStyle(
                                color: Colors.white30,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (_) => controller.sendMessage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Obx(
                        () => GestureDetector(
                          onTap: controller.isSending.value
                              ? null
                              : controller.sendMessage,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [primaryColor, accentColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: controller.isSending.value
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
