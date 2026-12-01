import 'package:get/get.dart';
import 'game_history_controller.dart';

class GameHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<GameHistoryController>(() => GameHistoryController());
  }
}
