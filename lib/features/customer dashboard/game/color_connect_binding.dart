import 'package:get/get.dart';
import 'color_connect_controller.dart';

class ColorConnectBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ColorConnectController>(() => ColorConnectController());
  }
}
