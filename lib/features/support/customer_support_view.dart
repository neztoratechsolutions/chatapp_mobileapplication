import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/app_settings_controller.dart';
import '../../core/widgets/app_brand.dart';

class CustomerSupportView extends GetView<AppSettingsController> {
  const CustomerSupportView({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0F0B21);
    const card = Color(0xFF1B1632);
    const accent = Color(0xFFFF58D6);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const AppBrand(maxNameWidth: 220),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value &&
                    controller.settings.value == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: accent),
                  );
                }

                final settings = controller.settings.value;
                if (settings == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            controller.errorMessage.value,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: controller.fetchSettings,
                            child: const Text(
                              'Try again',
                              style: TextStyle(color: accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    const Text(
                      'Customer support',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Application details and ways to reach our team.',
                      style: TextStyle(color: Colors.white60, fontSize: 14),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF30205A), card],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Image.network(
                              settings.logoUrl,
                              width: 104,
                              height: 104,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox(
                                    width: 104,
                                    height: 104,
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: Colors.white54,
                                      size: 38,
                                    ),
                                  ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            settings.appName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'App settings ID: ${settings.id}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildDetail(
                      icon: Icons.email_outlined,
                      title: 'Support email',
                      value: settings.supportEmail,
                      cardColor: card,
                    ),
                    const SizedBox(height: 12),
                    _buildDetail(
                      icon: Icons.phone_outlined,
                      title: 'Support number',
                      value: settings.supportNumber,
                      cardColor: card,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'App assets',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _buildAssetPreview('Logo', settings.logoUrl),
                              const SizedBox(width: 20),
                              _buildAssetPreview(
                                'Favicon',
                                settings.faviconUrl,
                                size: 42,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDetail(
                      icon: Icons.calendar_today_outlined,
                      title: 'Created',
                      value: _formatDate(settings.createdAt),
                      cardColor: card,
                    ),
                    const SizedBox(height: 12),
                    _buildDetail(
                      icon: Icons.update_outlined,
                      title: 'Last updated',
                      value: _formatDate(settings.updatedAt),
                      cardColor: card,
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetail({
    required IconData icon,
    required String title,
    required String value,
    required Color cardColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFF8AE1), size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetPreview(String title, String url, {double size = 56}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: size,
              height: size,
              color: Colors.white10,
              child: const Icon(
                Icons.image_not_supported_outlined,
                color: Colors.white38,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    return date?.toLocal().toString() ?? value;
  }
}
