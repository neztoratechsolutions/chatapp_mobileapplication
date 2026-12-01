import 'dart:async';
import 'package:get/get.dart';

class CallController extends GetxController {
  final creator = <String, String>{}.obs;
  final callDetails = <String, dynamic>{}.obs;
  final callType = 'voice'.obs;

  final isConnected = false.obs;
  final callStatus = ''.obs;
  final duration = 0.obs;
  Timer? _callTimer;

  String get formattedDuration {
    final minutes = (duration.value ~/ 60).toString().padLeft(2, '0');
    final seconds = (duration.value % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get callStatusLabel {
    final status = callStatus.value.trim();
    if (status.isEmpty && callType.value == 'video') {
      return 'Video service unavailable';
    }
    if (status.isEmpty) return 'Status unavailable';
    return '${status[0].toUpperCase()}${status.substring(1)}';
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['creator'] != null) {
        creator.addAll(Map<String, String>.from(args['creator']));
      }
      if (args['callType'] != null) {
        callType.value = args['callType'].toString();
      }
      if (args['callDetails'] is Map) {
        callDetails.addAll(Map<String, dynamic>.from(args['callDetails']));
      }
    }
    callStatus.value = (callDetails['status'] ?? '').toString();
    isConnected.value = const {'connected', 'answered', 'in_progress'}
        .contains(callStatus.value.toLowerCase());
    duration.value =
        int.tryParse(callDetails['duration']?.toString() ?? '') ?? 0;
    if (isConnected.value) _startCallTimer();
  }

  @override
  void onClose() {
    _callTimer?.cancel();
    super.onClose();
  }

  void _startCallTimer() {
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      duration.value++;
    });
  }

  void closeCallScreen() {
    _callTimer?.cancel();
    Get.back();
  }
}
