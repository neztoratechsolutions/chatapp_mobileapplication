import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class CreatorDashboardController extends GetxController {
  // Selected tab: 'Dashboard'
  final selectedTab = 'Dashboard'.obs;

  // Status: Online / Offline
  final isOnline = true.obs;
  final isUpdatingStatus = false.obs;
  final userId = 0.obs;

  final GetConnect _connect = GetConnect();

  final creatorName = 'Creator'.obs;
  final profilePhoto = ''.obs;
  final incomingCall = Rxn<Map<String, dynamic>>();
  final respondingCallId = ''.obs;
  final respondingCallAction = ''.obs;
  final Set<String> _handledIncomingCallIds = {};
  final Set<String> _resolvedCustomerProfileIds = {};
  Timer? _incomingCallPollingTimer;
  Timer? _incomingRingtoneTimer;
  bool _isFetchingIncomingCalls = false;

  // Statistics data
  final todayEarnings = '₹1,840'.obs;
  final followersCount = '2,341'.obs;
  final callsCount = '23'.obs;
  final weeklyEarnings = '₹12,450'.obs;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 15);
    _loadUserSession();
  }

  Future<void> _loadUserSession() async {
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['user_id'] != null) {
        userId.value = int.tryParse(args['user_id'].toString()) ?? 0;
      } else if (args['id'] != null) {
        userId.value = int.tryParse(args['id'].toString()) ?? 0;
      }
      if (args['is_online'] != null) {
        isOnline.value = args['is_online'] == true;
      }
    }

    if (userId.value <= 0) {
      final savedId = await SessionService.getUserId();
      userId.value = savedId > 0 ? savedId : SessionService.cachedUserId;
    }
    if (userId.value > 0) {
      await _fetchCreatorProfile();
      await _fetchIncomingCalls();
      _incomingCallPollingTimer ??= Timer.periodic(
        const Duration(seconds: 5),
        (_) => unawaited(_fetchIncomingCalls()),
      );
    } else if (SessionService.cachedDisplayName.isNotEmpty) {
      creatorName.value = SessionService.cachedDisplayName;
    }
    print('Creator Dashboard loaded with User ID: ${userId.value}');
  }

  @override
  void onClose() {
    _incomingCallPollingTimer?.cancel();
    _stopIncomingRingtone();
    super.onClose();
  }

  Future<void> _fetchCreatorProfile() async {
    try {
      final url = ApiEndpoints.userProfileUrl(userId.value);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CREATOR DASHBOARD PROFILE API] Request Method: GET');
      print('[CREATOR DASHBOARD PROFILE API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[CREATOR DASHBOARD PROFILE API] Response Code: ${response.statusCode}',
      );
      print('[CREATOR DASHBOARD PROFILE API] Response Body: ${response.body}');

      if (!response.isOk) {
        print(
          '[CREATOR DASHBOARD PROFILE API] Could not load profile '
          '(${response.statusCode ?? 'no response'}).',
        );
        return;
      }

      if (response.body is! Map) {
        print('[CREATOR DASHBOARD PROFILE API] Unexpected response format.');
        return;
      }

      final responseBody = response.body as Map;
      final profile = responseBody['data'] is Map
          ? responseBody['data'] as Map
          : responseBody;
      final name = (profile['display_name'] ?? profile['name'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) creatorName.value = name;

      final photo =
          (profile['profile_photo'] ??
                  profile['profile_image'] ??
                  profile['avatar'] ??
                  '')
              .toString()
              .trim();
      if (photo.isNotEmpty) profilePhoto.value = _buildProfilePhotoUrl(photo);

      final online = profile['is_online'];
      if (online != null) {
        isOnline.value =
            online == true ||
            online.toString().toLowerCase() == 'true' ||
            online.toString() == '1';
      }
    } catch (e) {
      print('[CREATOR DASHBOARD PROFILE API] Error: $e');
    }
  }

  Future<void> _fetchIncomingCalls() async {
    if (_isFetchingIncomingCalls || userId.value <= 0) return;
    _isFetchingIncomingCalls = true;

    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = ApiEndpoints.voiceCallsUrl;
      print('[INCOMING VOICE CALLS API] Request Method: GET');
      print('[INCOMING VOICE CALLS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[INCOMING VOICE CALLS API] Response Code: ${response.statusCode}',
      );
      print(
        '[INCOMING VOICE CALLS API] Response Body: '
        '${jsonEncode(response.body)}',
      );

      if (!response.isOk) {
        print(
          '[INCOMING VOICE CALLS API] Request failed '
          '(${response.statusCode ?? 'no response'}).',
        );
        return;
      }

      final calls = _extractVoiceCalls(response.body);
      if (calls == null) {
        print('[INCOMING VOICE CALLS API] Unexpected response format.');
        return;
      }

      Map<String, dynamic>? pendingCall;
      for (final item in calls) {
        if (item is! Map) continue;
        final call = Map<String, dynamic>.from(item);
        final callId = call['call_id']?.toString() ?? '';
        final status = call['status']?.toString().toLowerCase();
        final receiverId = int.tryParse(
          (call['receiver_id'] ?? call['creator_id'] ?? '').toString(),
        );
        if (callId.isEmpty ||
            receiverId != userId.value ||
            status != 'ringing' ||
            _handledIncomingCallIds.contains(callId)) {
          continue;
        }
        pendingCall = call;
        break;
      }
      if (pendingCall != null) {
        await _loadIncomingCustomerProfile(pendingCall);
        _startIncomingRingtone();
      } else {
        _stopIncomingRingtone();
      }
      incomingCall.value = pendingCall;
    } catch (e) {
      print('[INCOMING VOICE CALLS API] Error: $e');
    } finally {
      _isFetchingIncomingCalls = false;
    }
  }

  List? _extractVoiceCalls(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;

    if (body.containsKey('call_id')) return [body];
    for (final key in ['calls', 'data', 'results', 'items']) {
      final value = body[key];
      if (value is List) return value;
      final nestedCalls = _extractVoiceCalls(value);
      if (nestedCalls != null) return nestedCalls;
    }
    return null;
  }

  String incomingCallCustomerName(Map<String, dynamic> call) {
    final customer = call['customer'];
    final customerMap = customer is Map ? customer : null;
    final name =
        call['customer_name'] ??
        call['customer_display_name'] ??
        customerMap?['display_name'] ??
        customerMap?['name'];
    if (name != null && name.toString().trim().isNotEmpty) {
      return name.toString().trim();
    }
    return '';
  }

  Future<void> _loadIncomingCustomerProfile(
    Map<String, dynamic> call,
  ) async {
    final customerId = call['customer_id']?.toString() ?? '';
    if (customerId.isEmpty || _resolvedCustomerProfileIds.contains(customerId)) {
      return;
    }

    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = ApiEndpoints.userProfileUrl(customerId);
      print('[INCOMING CALLER PROFILE API] Request Method: GET');
      print('[INCOMING CALLER PROFILE API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[INCOMING CALLER PROFILE API] Response Code: ${response.statusCode}',
      );
      print(
        '[INCOMING CALLER PROFILE API] Response Body: '
        '${jsonEncode(response.body)}',
      );
      if (!response.isOk || response.body is! Map) return;
      _resolvedCustomerProfileIds.add(customerId);

      final body = response.body as Map;
      final profile = body['data'] is Map ? body['data'] as Map : body;
      final name = (profile['display_name'] ?? profile['name'] ?? '')
          .toString()
          .trim();
      final image =
          (profile['profile_photo'] ??
                  profile['profile_image'] ??
                  profile['avatar'] ??
                  '')
              .toString()
              .trim();
      if (name.isNotEmpty) call['customer_name'] = name;
      if (image.isNotEmpty) {
        call['customer_profile_photo'] = _buildProfilePhotoUrl(image);
      }
    } catch (e) {
      print('[INCOMING CALLER PROFILE API] Error: $e');
    }
  }

  void _startIncomingRingtone() {
    if (_incomingRingtoneTimer != null) return;
    _playIncomingRingtone();
    _incomingRingtoneTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _playIncomingRingtone(),
    );
  }

  void _playIncomingRingtone() {
    SystemSound.play(SystemSoundType.alert).catchError((Object error) {
      print('[INCOMING VOICE CALL RINGTONE] Sound error: $error');
    });
  }

  void _stopIncomingRingtone() {
    _incomingRingtoneTimer?.cancel();
    _incomingRingtoneTimer = null;
  }

  Future<void> acceptIncomingCall() => _respondToIncomingCall(accept: true);

  Future<void> rejectIncomingCall() => _respondToIncomingCall(accept: false);

  Future<void> _respondToIncomingCall({required bool accept}) async {
    final call = incomingCall.value;
    if (call == null || respondingCallId.value.isNotEmpty) return;

    final callId = call['call_id']?.toString().trim() ?? '';
    if (callId.isEmpty) {
      Get.snackbar(
        'Call unavailable',
        'The incoming call ID is missing.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    respondingCallId.value = callId;
    respondingCallAction.value = accept ? 'accept' : 'reject';
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = accept
          ? ApiEndpoints.voiceCallAcceptUrl(callId)
          : ApiEndpoints.voiceCallRejectUrl(callId);
      final action = accept ? 'ACCEPT' : 'REJECT';

      print('[$action VOICE CALL API] Request Method: POST');
      print('[$action VOICE CALL API] Endpoint: $url');
      final response = await _connect.post(url, null, headers: headers);
      print('[$action VOICE CALL API] Response Code: ${response.statusCode}');
      print(
        '[$action VOICE CALL API] Response Body: '
        '${jsonEncode(response.body)}',
      );

      if (!response.isOk) {
        final responseBody = response.body;
        final message = responseBody is Map
            ? (responseBody['detail'] ??
                      responseBody['message'] ??
                      responseBody['error'] ??
                      'Could not ${accept ? 'accept' : 'reject'} the call.')
                  .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                  ? responseBody.toString()
                  : 'Could not ${accept ? 'accept' : 'reject'} the call.');
        Get.snackbar(
          'Call ${accept ? 'acceptance' : 'rejection'} failed '
          '(${response.statusCode ?? 'no response'})',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        return;
      }

      _handledIncomingCallIds.add(callId);
      incomingCall.value = null;
      _stopIncomingRingtone();
      if (accept) {
        final callDetails = Map<String, dynamic>.from(call);
        if (response.body is Map) {
          callDetails.addAll(Map<String, dynamic>.from(response.body));
        }
        if (callDetails['status']?.toString().toLowerCase() == 'ringing') {
          callDetails['status'] = 'accepted';
        }
        final customer = call['customer'];
        final customerMap = customer is Map ? customer : null;
        final customerImage =
            call['customer_profile_photo'] ??
            call['customer_image'] ??
            customerMap?['profile_photo'] ??
            customerMap?['avatar'] ??
            '';
        Get.toNamed(
          '/call',
          arguments: {
            'creator': {
              'name': incomingCallCustomerName(call),
              'image': customerImage.toString(),
              'voice': '',
            },
            'callType': 'voice',
            'callDetails': callDetails,
          },
        );
      } else {
        Get.snackbar(
          'Call rejected',
          'The incoming call was rejected.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print(
        '[${accept ? 'ACCEPT' : 'REJECT'} VOICE CALL API] Error: $e',
      );
      Get.snackbar(
        'Call action failed',
        'Could not ${accept ? 'accept' : 'reject'} the call: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      respondingCallId.value = '';
      respondingCallAction.value = '';
    }
  }

  String _buildProfilePhotoUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.encodeFull(path);
    }
    final cleanBase = BaseUrl.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = path.replaceAll(RegExp(r'^/+'), '').replaceAll(r'\', '/');
    return Uri.encodeFull('$cleanBase/$cleanPath');
  }

  Future<void> toggleOnlineStatus() async {
    if (isUpdatingStatus.value) return;
    isUpdatingStatus.value = true;

    if (userId.value <= 0) {
      userId.value = await SessionService.getUserId();
    }
    if (userId.value <= 0) {
      userId.value = SessionService.cachedUserId;
    }
    if (userId.value <= 0) {
      isUpdatingStatus.value = false;
      Get.snackbar(
        'Login Required',
        'Please log in to update your online status.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    final targetStatus = !isOnline.value;

    try {
      final body = {
        'user_id': userId.value,
        'is_online': targetStatus,
      };

      final token = await SessionService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('User Status API Endpoint: ${ApiEndpoints.userStatusUrl}');
      print('User Status API Request Body: $body');

      Response response = await _connect.post(
        ApiEndpoints.userStatusUrl,
        body,
        headers: headers,
      );
      print('User Status API Response Status Code: ${response.statusCode}');
      print('User Status API Response Body: ${response.body}');

      // Fallback: without trailing slash if 404, 301, or 307
      if (response.statusCode == 404 ||
          response.statusCode == 301 ||
          response.statusCode == 307) {
        final noSlashUrl = ApiEndpoints.userStatusUrl.endsWith('/')
            ? ApiEndpoints.userStatusUrl.substring(0, ApiEndpoints.userStatusUrl.length - 1)
            : ApiEndpoints.userStatusUrl;
        print('Retrying user status without trailing slash: $noSlashUrl...');
        final retryResponse = await _connect.post(noSlashUrl, body, headers: headers);
        if (retryResponse.statusCode == 200 || retryResponse.statusCode == 201) {
          response = retryResponse;
        }
      }

      print('========================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body != null && response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['is_online'] != null) {
            isOnline.value = resMap['is_online'] == true;
          } else {
            isOnline.value = targetStatus;
          }
          if (resMap['user_id'] != null) {
            userId.value = int.tryParse(resMap['user_id'].toString()) ?? userId.value;
          }
        } else {
          isOnline.value = targetStatus;
        }

        Get.snackbar(
          'Status Updated',
          isOnline.value
              ? 'You are now Online and available for calls'
              : 'You are now Offline',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor:
              isOnline.value ? const Color(0xFF0F3223) : const Color(0xFF221F35),
          colorText: Colors.white,
          icon: Icon(
            Icons.power_settings_new_rounded,
            color: isOnline.value ? const Color(0xFF00C853) : Colors.white54,
          ),
          duration: const Duration(seconds: 2),
        );
      } else {
        String msg = 'Failed to update status. Please try again.';
        if (response.body is Map && response.body['detail'] != null) {
          msg = response.body['detail'].toString();
        } else if (response.body is Map && response.body['message'] != null) {
          msg = response.body['message'].toString();
        }
        Get.snackbar(
          'Error',
          msg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('User Status Exception: $e');
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  void changeTab(String tabName) {
    if (tabName == 'Dashboard') {
      selectedTab.value = 'Dashboard';
    } else if (tabName == 'Inbox') {
      Get.toNamed('/inbox');
    } else if (tabName == 'Profile Setup') {
      Get.toNamed('/profile-setup');
    } else if (tabName == 'KYC') {
      Get.toNamed('/kyc-verify');
    } else if (tabName == 'Gallery' || tabName == 'My Gallery') {
      Get.toNamed('/creator-gallery');
    } else if (tabName == 'Pricing') {
      Get.toNamed('/creator-pricing');
    } else if (tabName == 'Earnings') {
      Get.toNamed('/creator-earnings');
    } else if (tabName == 'Gifts') {
      Get.toNamed('/gifts-received');
    } else if (tabName == 'Logout') {
      confirmLogout();
    } else {
      selectedTab.value = tabName;
    }
  }

  void navigateToTool(String routeName) {
    Get.toNamed(routeName);
  }

  void confirmLogout() {
    Get.defaultDialog(
      title: 'Logout',
      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      middleText: 'Are you sure you want to logout?',
      middleTextStyle: const TextStyle(color: Colors.white70),
      backgroundColor: const Color(0xFF17132F),
      textConfirm: 'Yes',
      textCancel: 'No',
      confirmTextColor: Colors.white,
      cancelTextColor: Colors.white70,
      buttonColor: const Color(0xFFFF58D6),
      onConfirm: () {
        Get.back();
        logout();
      },
    );
  }

  Future<void> logout() async {
    try {
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      await _connect.post(ApiEndpoints.logoutUrl, {}, headers: headers);
    } catch (_) {}
    await SessionService.clearSession();
    Get.offAllNamed('/login');
  }
}
