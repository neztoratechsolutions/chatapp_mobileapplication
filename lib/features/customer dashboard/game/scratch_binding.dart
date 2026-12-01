import 'package:get/get.dart';
import 'scratch_controller.dart';

class ScratchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ScratchController>(() => ScratchController());
  }
}
