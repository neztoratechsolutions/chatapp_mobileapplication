import 'package:get/get.dart';
import 'profile_resource_controller.dart';

class ProfileResourceBinding extends Bindings {
  ProfileResourceBinding(this.resource);

  final ProfileResource resource;

  @override
  void dependencies() {
    Get.lazyPut<ProfileResourceController>(
      () => ProfileResourceController(resource),
    );
  }
}
