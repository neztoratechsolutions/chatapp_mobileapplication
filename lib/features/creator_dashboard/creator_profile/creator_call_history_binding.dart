import 'package:get/get.dart';
import 'creator_call_history_controller.dart';

class CreatorCallHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CreatorCallHistoryController>(
      () => CreatorCallHistoryController(),
    );
  }
}
