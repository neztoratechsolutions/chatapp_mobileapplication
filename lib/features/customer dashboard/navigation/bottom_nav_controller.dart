import 'package:get/get.dart';
import '../profile/profile_controller.dart';

class BottomNavController extends GetxController {
  final index = 0.obs;

  void changeTab(int i) {
    index.value = i;
    if (i == 4 && Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().fetchUserProfile();
    }
  }
}
