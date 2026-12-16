import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'profile_resource_controller.dart';

class ProfileResourceView extends GetView<ProfileResourceController> {
  const ProfileResourceView({super.key});

  static const _accent = Color(0xFFFF58D6);
  static const _card = Color(0xFF17132F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0B21),
        elevation: 0,
        leading: IconButton(
          onPressed: Get.back,
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        ),
        title: Text(
          controller.resource.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Refresh',
              onPressed: controller.isLoading.value
                  ? null
                  : controller.loadItems,
              icon: const Icon(Icons.refresh_rounded, color: _accent),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          if (controller.errorMessage.value.isNotEmpty &&
              controller.items.isEmpty) {
            return _ErrorState(
              message: controller.errorMessage.value,
              onRetry: controller.loadItems,
            );
          }

          if (controller.items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  controller.resource.emptyMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, fontSize: 15),
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: _accent,
            backgroundColor: _card,
            onRefresh: controller.loadItems,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              itemCount: controller.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = controller.items[index];
                switch (controller.resource) {
                  case ProfileResource.faqs:
                    return _buildFaq(item);
                  case ProfileResource.tags:
                    return _buildTag(item);
                  case ProfileResource.termsAndConditions:
                  case ProfileResource.privacyPolicy:
                    return _buildDetails(item);
                }
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDetails(Map<String, dynamic> item) {
    final details = (item['details'] ?? '').toString().trim();
    if (details.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        details,
        style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.6),
      ),
    );
  }

  Widget _buildFaq(Map<String, dynamic> item) {
    final question = (item['question'] ?? '').toString().trim();
    final answer = (item['answer'] ?? '').toString().trim();
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: ExpansionTile(
        collapsedIconColor: Colors.white60,
        iconColor: _accent,
        title: Text(
          question.isEmpty ? 'Question' : question,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer.isEmpty ? 'No answer is available.' : answer,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(Map<String, dynamic> item) {
    final tag = (item['tag_name'] ?? '').toString().trim();
    if (tag.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sell_outlined, color: _accent, size: 18),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              tag,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
