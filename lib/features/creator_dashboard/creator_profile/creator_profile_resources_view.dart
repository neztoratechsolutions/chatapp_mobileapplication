import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../profile_resources/profile_resource_controller.dart';

class CreatorProfileResourcesView extends StatelessWidget {
  const CreatorProfileResourcesView({super.key});

  static const _resources = [
    ProfileResource.termsAndConditions,
    ProfileResource.faqs,
    ProfileResource.privacyPolicy,
    ProfileResource.tags,
  ];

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
        title: const Text(
          'Profile Information',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(18),
        itemCount: _resources.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final resource = _resources[index];
          return Container(
            decoration: BoxDecoration(
              color: const Color(0xFF17132F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 6,
              ),
              leading: Icon(resource.icon, color: const Color(0xFFFF58D6)),
              title: Text(
                resource.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white38,
                size: 16,
              ),
              onTap: () => Get.toNamed(resource.routeName),
            ),
          );
        },
      ),
    );
  }

}
