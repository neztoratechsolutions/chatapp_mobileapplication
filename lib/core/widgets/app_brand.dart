import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/app_settings_controller.dart';

class AppBrand extends GetView<AppSettingsController> {
  const AppBrand({
    super.key,
    this.logoSize = 34,
    this.maxNameWidth = 160,
    this.nameStyle,
  });

  final double logoSize;
  final double maxNameWidth;
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final settings = controller.settings.value;

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLogo(settings?.logoUrl ?? ''),
          if (settings?.appName.isNotEmpty ?? false) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxNameWidth),
              child: Text(
                settings!.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    nameStyle ??
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
              ),
            ),
          ],
        ],
      );
    });
  }

  Widget _buildLogo(String logoUrl) {
    final fallback = Container(
      width: logoSize,
      height: logoSize,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        Icons.flash_on_rounded,
        color: Colors.white,
        size: logoSize * 0.55,
      ),
    );

    if (logoUrl.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        logoUrl,
        width: logoSize,
        height: logoSize,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}
