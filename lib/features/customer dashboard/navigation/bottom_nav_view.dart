import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'bottom_nav_controller.dart';
import 'app_bottom_navigation_bar.dart';
import '../home/home_view.dart';
import '../creators/creators_view.dart';
import '../chat/chat_view.dart';
import '../game/game_view.dart';
import '../profile/profile_view.dart';

class BottomNavView extends GetView<BottomNavController> {
  const BottomNavView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        switch (controller.index.value) {
          case 0:
            return const HomeView();
          case 1:
            return const CreatorsView();
          case 2:
            return const ChatView();
          case 3:
            return const GameView();
          case 4:
            return const ProfileView();
          default:
            return const HomeView();
        }
      }),
      bottomNavigationBar: const AppBottomNavigationBar(),
    );
  }
}
