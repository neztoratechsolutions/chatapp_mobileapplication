import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class CallController extends GetxController {
  final GetConnect _connect = GetConnect();
  final creator = <String, String>{}.obs;
  final callDetails = <String, dynamic>{}.obs;
  final callType = 'voice'.obs;

  final isConnected = false.obs;
  final isEndingCall = false.obs;
  final allowCallScreenPop = false.obs;
  final callStatus = ''.obs;
  final duration = 0.obs;
  Timer? _callTimer;
  Timer? _statusPollTimer;
  Timer? _ringbackTimer;
  bool _isFetchingStatus = false;
  bool _isFinishingCall = false;

  String get callId => callDetails['call_id']?.toString() ?? '';
  String get peerName {
    final name = (creator['name'] ?? '').trim();
    return name.isNotEmpty ? name : (creator['display_name'] ?? '').trim();
  }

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
    _connect.timeout = const Duration(seconds: 15);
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
    if (peerName.isEmpty && callId.isNotEmpty) {
      unawaited(_loadPeerProfile());
    }
    _applyCallStatus(callDetails);
    duration.value = _parseDuration(callDetails['duration']);
    if (callId.isNotEmpty) {
      unawaited(_refreshCallStatus());
      _statusPollTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => unawaited(_refreshCallStatus()),
      );
    }
  }

  @override
  void onClose() {
    _callTimer?.cancel();
    _statusPollTimer?.cancel();
    _stopRingingSound();
    super.onClose();
  }

  bool _isActiveStatus(String status) => const {
    'accepted',
    'connected',
    'answered',
    'in_progress',
    'ongoing',
    'active',
  }.contains(status.toLowerCase());

  bool _isTerminalStatus(String status) => const {
    'ended',
    'completed',
    'rejected',
    'declined',
    'cancelled',
    'canceled',
    'disconnected',
    'failed',
  }.contains(status.toLowerCase());

  void _applyCallStatus(Map<String, dynamic> details) {
    final status = (details['status'] ?? callStatus.value).toString();
    callStatus.value = status;
    if (status.toLowerCase() == 'ringing') {
      _startRingingSound();
    } else {
      _stopRingingSound();
    }
    if (_isActiveStatus(status)) {
      isConnected.value = true;
      _startCallTimer();
    } else {
      isConnected.value = false;
      _callTimer?.cancel();
      _callTimer = null;
    }
  }

  Future<void> _loadPeerProfile() async {
    final customerId = int.tryParse(
      callDetails['customer_id']?.toString() ?? '',
    );
    final creatorId = int.tryParse(callDetails['creator_id']?.toString() ?? '');
    var currentUserId = await SessionService.getUserId();
    if (currentUserId <= 0) currentUserId = SessionService.cachedUserId;
    final peerId = currentUserId == customerId
        ? creatorId
        : currentUserId == creatorId
        ? customerId
        : int.tryParse(
            creator['user_id']?.toString() ?? creator['id']?.toString() ?? '',
          );
    if (peerId == null || peerId <= 0) return;

    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = ApiEndpoints.userProfileUrl(peerId);
      print('[VOICE CALL USER PROFILE API] Request Method: GET');
      print('[VOICE CALL USER PROFILE API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[VOICE CALL USER PROFILE API] Response Code: ${response.statusCode}',
      );
      print(
        '[VOICE CALL USER PROFILE API] Response Body: '
        '${jsonEncode(response.body)}',
      );
      if (!response.isOk || response.body is! Map) return;

      final body = response.body as Map;
      final profile = body['data'] is Map ? body['data'] as Map : body;
      final name = (profile['display_name'] ?? profile['name'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) creator['name'] = name;

      final image =
          (profile['profile_photo'] ??
                  profile['profile_image'] ??
                  profile['avatar'] ??
                  '')
              .toString()
              .trim();
      if (image.isNotEmpty) {
        final base = BaseUrl.baseUrl.replaceFirst(RegExp(r'/+$'), '');
        creator['image'] =
            image.startsWith('http://') || image.startsWith('https://')
            ? image
            : '$base/${image.replaceFirst(RegExp(r'^/+'), '')}';
      }
    } catch (e) {
      print('[VOICE CALL USER PROFILE API] Error: $e');
    }
  }

  Future<void> _refreshCallStatus() async {
    if (_isFetchingStatus || callId.isEmpty || _isFinishingCall) return;
    _isFetchingStatus = true;
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = ApiEndpoints.voiceCallDetailsUrl(callId);
      print('[VOICE CALL STATUS API] Request Method: GET');
      print('[VOICE CALL STATUS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print('[VOICE CALL STATUS API] Response Code: ${response.statusCode}');
      print(
        '[VOICE CALL STATUS API] Response Body: '
        '${jsonEncode(response.body)}',
      );
      if (!response.isOk) return;

      final details = _extractCallDetails(response.body);
      if (details == null) return;
      callDetails.addAll(details);
      _applyCallStatus(details);

      final serverDuration = _parseDuration(details['duration']);
      if (serverDuration > duration.value) {
        duration.value = serverDuration;
      }

      if (_isTerminalStatus(callStatus.value)) {
        _finishCallLocally();
      }
    } catch (e) {
      print('[VOICE CALL STATUS API] Error: $e');
    } finally {
      _isFetchingStatus = false;
    }
  }

  Map<String, dynamic>? _extractCallDetails(dynamic body) {
    if (body is! Map) return null;
    final nested = body['data'] ?? body['call'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    if (body.containsKey('call_id') || body.containsKey('status')) {
      return Map<String, dynamic>.from(body);
    }
    return null;
  }

  int _parseDuration(dynamic value) {
    if (value is num) return value.toInt();
    return double.tryParse(value?.toString() ?? '')?.floor() ?? 0;
  }

  num _parseAmount(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  void _startCallTimer() {
    if (_callTimer != null) return;
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      duration.value++;
    });
  }

  void _startRingingSound() {
    if (_ringbackTimer != null) return;
    _playRingingSound();
    _ringbackTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _playRingingSound(),
    );
  }

  void _playRingingSound() {
    SystemSound.play(SystemSoundType.alert).catchError((Object error) {
      print('[VOICE CALL RINGBACK] Sound error: $error');
    });
  }

  void _stopRingingSound() {
    _ringbackTimer?.cancel();
    _ringbackTimer = null;
  }

  Future<void> endCall() async {
    if (isEndingCall.value || _isFinishingCall) return;
    if (callId.isEmpty) {
      Get.snackbar(
        'Call unavailable',
        'The call ID is missing, so the call cannot be ended for both users.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isEndingCall.value = true;
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final endUrl = ApiEndpoints.voiceCallEndUrl(callId);
      print('[END VOICE CALL API] Request Method: POST');
      print('[END VOICE CALL API] Endpoint: $endUrl');
      final endResponse = await _connect.post(endUrl, null, headers: headers);
      print('[END VOICE CALL API] Response Code: ${endResponse.statusCode}');
      print(
        '[END VOICE CALL API] Response Body: '
        '${jsonEncode(endResponse.body)}',
      );
      if (!endResponse.isOk) {
        final responseBody = endResponse.body;
        final message = responseBody is Map
            ? (responseBody['detail'] ??
                      responseBody['message'] ??
                      'Could not end the call.')
                  .toString()
            : 'Could not end the call.';
        Get.snackbar(
          'Call could not be ended',
          message,
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final detailsUrl = ApiEndpoints.voiceCallDetailsUrl(callId);
      print('[VOICE CALL DETAILS API] Request Method: GET');
      print('[VOICE CALL DETAILS API] Endpoint: $detailsUrl');
      try {
        final detailsResponse = await _connect.get(
          detailsUrl,
          headers: headers,
        );
        print(
          '[VOICE CALL DETAILS API] Response Code: '
          '${detailsResponse.statusCode}',
        );
        print(
          '[VOICE CALL DETAILS API] Response Body: '
          '${jsonEncode(detailsResponse.body)}',
        );
        if (detailsResponse.isOk) {
          final latestDetails = _extractCallDetails(detailsResponse.body);
          if (latestDetails != null) callDetails.addAll(latestDetails);
        }
      } catch (e) {
        print('[VOICE CALL DETAILS API] Error: $e');
      }

      final endTime = DateTime.now().toUtc().toIso8601String();
      final serverDuration = _parseDuration(callDetails['duration']);
      final body = {
        'start_time': callDetails['start_time'] ?? endTime,
        'end_time': endTime,
        'duration': duration.value > serverDuration
            ? duration.value
            : serverDuration,
        'coins': _parseAmount(callDetails['coins']),
        'revenue': _parseAmount(callDetails['revenue']),
        'status': 'completed',
      };
      final updateUrl = ApiEndpoints.voiceCallUpdateUrl(callId);
      final requestHeaders = {...headers, 'Content-Type': 'application/json'};
      print('[UPDATE VOICE CALL API] Request Method: PUT');
      print('[UPDATE VOICE CALL API] Endpoint: $updateUrl');
      print('[UPDATE VOICE CALL API] Request Body: $body');
      try {
        final updateResponse = await _connect.put(
          updateUrl,
          body,
          headers: requestHeaders,
        );
        print(
          '[UPDATE VOICE CALL API] Response Code: ${updateResponse.statusCode}',
        );
        print(
          '[UPDATE VOICE CALL API] Response Body: '
          '${jsonEncode(updateResponse.body)}',
        );
        if (!updateResponse.isOk) {
          final responseBody = updateResponse.body;
          final message = responseBody is Map
              ? (responseBody['detail'] ??
                        responseBody['message'] ??
                        'The call ended, but its final details were not saved.')
                    .toString()
              : 'The call ended, but its final details were not saved.';
          Get.snackbar(
            'Call ended',
            message,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      } catch (e) {
        print('[UPDATE VOICE CALL API] Error: $e');
        Get.snackbar(
          'Call ended',
          'Final call details could not be saved: $e',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      _finishCallLocally();
    } catch (e) {
      print('[END VOICE CALL API] Error: $e');
      Get.snackbar(
        'Call could not be ended',
        'Please try again: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isEndingCall.value = false;
    }
  }

  void _finishCallLocally() {
    if (_isFinishingCall) return;
    _isFinishingCall = true;
    _callTimer?.cancel();
    _callTimer = null;
    _statusPollTimer?.cancel();
    _stopRingingSound();
    isConnected.value = false;
    allowCallScreenPop.value = true;
    unawaited(_popCallScreen());
  }

  Future<void> _popCallScreen() async {
    await WidgetsBinding.instance.endOfFrame;
    if (Get.currentRoute == '/call') Get.back();
  }

  void closeCallScreen() {
    unawaited(endCall());
  }
}
