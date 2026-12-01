import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'bottom_nav_controller.dart';

class AppBottomNavigationBar extends GetView<BottomNavController> {
  const AppBottomNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: ''),
      BottomNavigationBarItem(icon: Icon(Icons.people_alt_outlined), label: ''),
      BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), label: ''),
      BottomNavigationBarItem(
        icon: Icon(Icons.videogame_asset_outlined),
        label: '',
      ),
      BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: ''),
    ];

    return Obx(
      () => BottomNavigationBar(
        backgroundColor: const Color(0xFF0F0B21),
        currentIndex: controller.index.value,
        onTap: (index) {
          controller.changeTab(index);
          if (Get.currentRoute != '/home') Get.back();
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFFF58D6),
        unselectedItemColor: Colors.white70,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: items,
      ),
    );
  }
}
