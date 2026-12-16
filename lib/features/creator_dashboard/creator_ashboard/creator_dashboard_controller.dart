import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/api_response_logger.dart';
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
  final incomingCallType = ''.obs;
  final respondingCallId = ''.obs;
  final respondingCallAction = ''.obs;
  final Set<String> _handledIncomingCallIds = {};
  final Set<String> _resolvedCustomerProfileIds = {};
  Timer? _incomingCallPollingTimer;
  Timer? _incomingRingtoneTimer;
  static const MethodChannel _incomingRingtoneChannel = MethodChannel(
    'com.example.midnight_anbe/incoming_ringtone',
  );
  bool _isIncomingRingtonePlaying = false;
  bool _isNativeRingtonePlaying = false;
  bool _isFetchingIncomingCalls = false;

  final totalEarnings = '—'.obs;
  final availablePayout = '—'.obs;
  final followersCount = '—'.obs;
  final callsCount = '—'.obs;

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
      await Future.wait([
        _fetchCreatorProfile(),
        _fetchEarningsSummary(),
        _fetchFollowerCount(),
        _fetchDashboardCallCount(),
      ]);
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

  Future<void> _fetchEarningsSummary() async {
    try {
      final url = ApiEndpoints.creatorEarningsUrl(userId.value);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CREATOR DASHBOARD EARNINGS API] Request Method: GET');
      print('[CREATOR DASHBOARD EARNINGS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[CREATOR DASHBOARD EARNINGS API] Response Code: ${response.statusCode}',
      );
      print('[CREATOR DASHBOARD EARNINGS API] Response Body: ${response.body}');

      if (!response.isOk) {
        throw Exception(
          'Earnings API failed (${response.statusCode ?? 'no response'}).',
        );
      }

      final responseData = _readDashboardObject(
        response.body,
        'earnings response',
      );
      final earnings = _readDashboardObject(
        responseData['data'] ?? responseData,
        'earnings data',
      );
      totalEarnings.value = _formatDashboardCurrency(
        _readDashboardAmount(earnings['total_earned'], 'total_earned'),
      );
      availablePayout.value = _formatDashboardCurrency(
        _readDashboardAmount(earnings['available_payout'], 'available_payout'),
      );
    } on FormatException catch (error) {
      print('[CREATOR DASHBOARD EARNINGS API] Invalid response: $error');
    } catch (error) {
      print('[CREATOR DASHBOARD EARNINGS API] Request failed: $error');
    }
  }

  Future<void> _fetchFollowerCount() async {
    try {
      final url = ApiEndpoints.userFollowDetailsUrl(userId.value);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CREATOR DASHBOARD FOLLOWERS API] Request Method: GET');
      print('[CREATOR DASHBOARD FOLLOWERS API] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      print(
        '[CREATOR DASHBOARD FOLLOWERS API] Response Code: ${response.statusCode}',
      );
      print(
        '[CREATOR DASHBOARD FOLLOWERS API] Response Body: ${response.body}',
      );

      if (!response.isOk) {
        throw Exception(
          'Followers API failed (${response.statusCode ?? 'no response'}).',
        );
      }

      final responseData = _readDashboardObject(
        response.body,
        'followers response',
      );
      final followData = _readDashboardObject(
        responseData['data'] ?? responseData,
        'followers data',
      );
      followersCount.value = _readDashboardCount(
        followData['followers_count'],
        'followers_count',
      );
    } on FormatException catch (error) {
      print('[CREATOR DASHBOARD FOLLOWERS API] Invalid response: $error');
    } catch (error) {
      print('[CREATOR DASHBOARD FOLLOWERS API] Request failed: $error');
    }
  }

  Future<void> _fetchDashboardCallCount() async {
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final voiceUrl = ApiEndpoints.voiceCallsUrl;
      final videoUrl = ApiEndpoints.videoCallsForCreatorUrl(userId.value);

      print('[CREATOR DASHBOARD VOICE CALLS API] Request Method: GET');
      print('[CREATOR DASHBOARD VOICE CALLS API] Endpoint: $voiceUrl');
      print('[CREATOR DASHBOARD VIDEO CALLS API] Request Method: GET');
      print('[CREATOR DASHBOARD VIDEO CALLS API] Endpoint: $videoUrl');

      final responses = await Future.wait([
        _connect.get(voiceUrl, headers: headers),
        _connect.get(videoUrl, headers: headers),
      ]);
      final voiceResponse = responses[0];
      final videoResponse = responses[1];
      print(
        '[CREATOR DASHBOARD VOICE CALLS API] Response Code: '
        '${voiceResponse.statusCode}',
      );
      print(
        '[CREATOR DASHBOARD VOICE CALLS API] Response Body: '
        '${voiceResponse.body}',
      );
      print(
        '[CREATOR DASHBOARD VIDEO CALLS API] Response Code: '
        '${videoResponse.statusCode}',
      );
      print(
        '[CREATOR DASHBOARD VIDEO CALLS API] Response Body: '
        '${videoResponse.body}',
      );

      final voiceCalls = _readDashboardCalls(
        voiceResponse,
        'CREATOR DASHBOARD VOICE CALLS API',
      );
      final videoCalls = _readDashboardCalls(
        videoResponse,
        'CREATOR DASHBOARD VIDEO CALLS API',
      );
      final callIds = <String>{};

      for (final entry in voiceCalls) {
        if (entry is! Map) continue;
        final call = Map<String, dynamic>.from(entry);
        if (!_callBelongsToCreator(call)) continue;
        final callId = _dashboardCallId(call);
        if (callId.isNotEmpty) callIds.add('voice:$callId');
      }

      for (final entry in videoCalls) {
        if (entry is! Map) continue;
        final call = Map<String, dynamic>.from(entry);
        final participantIds = _callParticipantIds(call);
        if (participantIds.isNotEmpty &&
            !participantIds.contains(userId.value)) {
          continue;
        }
        final callId = _dashboardCallId(call);
        if (callId.isNotEmpty) callIds.add('video:$callId');
      }

      callsCount.value = callIds.length.toString();
    } on FormatException catch (error) {
      print('[CREATOR DASHBOARD CALLS API] Invalid response: $error');
    } catch (error) {
      print('[CREATOR DASHBOARD CALLS API] Request failed: $error');
    }
  }

  List _readDashboardCalls(Response response, String tag) {
    if (response.statusCode == 404) return const [];
    if (!response.isOk) {
      throw Exception('$tag failed (${response.statusCode ?? 'no response'}).');
    }
    final calls = _extractCalls(response.body);
    if (calls == null) {
      throw FormatException('$tag response must contain a calls list');
    }
    return calls;
  }

  bool _callBelongsToCreator(Map<String, dynamic> call) =>
      _callParticipantIds(call).contains(userId.value);

  Set<int> _callParticipantIds(Map<String, dynamic> call) {
    final ids = <int>{};
    for (final key in [
      'creator_id',
      'customer_id',
      'caller_id',
      'receiver_id',
    ]) {
      final id = int.tryParse(call[key]?.toString() ?? '');
      if (id != null) ids.add(id);
    }
    for (final key in ['creator', 'customer', 'caller', 'receiver']) {
      final participant = call[key];
      if (participant is Map) {
        final id = int.tryParse(participant['id']?.toString() ?? '');
        if (id != null) ids.add(id);
      }
    }
    return ids;
  }

  String _dashboardCallId(Map<String, dynamic> call) =>
      (call['call_id'] ?? call['video_call_id'] ?? call['id'] ?? '')
          .toString()
          .trim();

  Map<String, dynamic> _readDashboardObject(Object? value, String field) {
    if (value is! Map) {
      throw FormatException('$field must be an object');
    }
    return Map<String, dynamic>.from(value);
  }

  double _readDashboardAmount(Object? value, String field) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (amount == null || !amount.isFinite) {
      throw FormatException('$field must be a finite number');
    }
    return amount;
  }

  String _readDashboardCount(Object? value, String field) {
    final count = value is int ? value : num.tryParse(value?.toString() ?? '');
    if (count == null ||
        !count.isFinite ||
        count < 0 ||
        count != count.roundToDouble()) {
      throw FormatException('$field must be a non-negative integer');
    }
    return count.toInt().toString();
  }

  String _formatDashboardCurrency(num amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '₹$whole.${parts[1]}';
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
      Map<String, dynamic>? pendingCall;
      var pendingCallType = '';

      try {
        final url = ApiEndpoints.voiceCallsUrl;
        print('[INCOMING VOICE CALLS API] Request Method: GET');
        print('[INCOMING VOICE CALLS API] Endpoint: $url');
        final response = await _connect.get(url, headers: headers);
        logApiResponse(
          tag: 'INCOMING VOICE CALLS API',
          statusCode: response.statusCode,
          body: response.body,
        );
        if (response.isOk) {
          pendingCall = _findPendingIncomingCall(
            response.body,
            callType: 'voice',
          );
          if (pendingCall != null) pendingCallType = 'voice';
        }
      } catch (e) {
        print('[INCOMING VOICE CALLS API] Error: $e');
      }

      if (pendingCall == null) {
        try {
          final url = ApiEndpoints.videoCallsForCreatorUrl(userId.value);
          print('[INCOMING VIDEO CALLS API] Request Method: GET');
          print('[INCOMING VIDEO CALLS API] Endpoint: $url');
          final response = await _connect.get(url, headers: headers);
          logApiResponse(
            tag: 'INCOMING VIDEO CALLS API',
            statusCode: response.statusCode,
            body: response.body,
          );
          if (response.isOk) {
            pendingCall = _findPendingIncomingCall(
              response.body,
              callType: 'video',
            );
            if (pendingCall != null) pendingCallType = 'video';
          }
        } catch (e) {
          print('[INCOMING VIDEO CALLS API] Error: $e');
        }
      }

      if (pendingCall != null) {
        pendingCall['call_type'] = pendingCallType;
        await _loadIncomingCustomerProfile(pendingCall);
        _startIncomingRingtone();
      } else {
        _stopIncomingRingtone();
      }
      incomingCall.value = pendingCall;
      incomingCallType.value = pendingCallType;
    } catch (e) {
      print('[INCOMING VOICE CALLS API] Error: $e');
    } finally {
      _isFetchingIncomingCalls = false;
    }
  }

  Map<String, dynamic>? _findPendingIncomingCall(
    dynamic responseBody, {
    required String callType,
  }) {
    final calls = _extractCalls(responseBody);
    if (calls == null) {
      print(
        '[INCOMING ${callType.toUpperCase()} CALLS API] '
        'Unexpected response format.',
      );
      return null;
    }

    for (final item in calls) {
      if (item is! Map) continue;
      final call = Map<String, dynamic>.from(item);
      final callId =
          (call['call_id'] ?? call['video_call_id'] ?? call['id'] ?? '')
              .toString();
      final status = call['status']?.toString().toLowerCase();
      final receiverId = int.tryParse(
        (call['receiver_id'] ?? call['creator_id'] ?? '').toString(),
      );
      if (callId.isEmpty ||
          receiverId != userId.value ||
          !const {
            'ringing',
            'outgoing',
            'calling',
            'initiated',
          }.contains(status) ||
          _handledIncomingCallIds.contains('$callType:$callId')) {
        continue;
      }
      call['call_id'] ??= callId;
      return call;
    }
    return null;
  }

  List? _extractCalls(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;

    if (body.containsKey('call_id') ||
        (body.containsKey('id') && body.containsKey('status'))) {
      return [body];
    }
    for (final key in ['calls', 'data', 'results', 'items']) {
      final value = body[key];
      if (value is List) return value;
      final nestedCalls = _extractCalls(value);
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

  Future<void> _loadIncomingCustomerProfile(Map<String, dynamic> call) async {
    final customerId =
        (call['customer_id'] ?? call['caller_id'])?.toString() ?? '';
    if (customerId.isEmpty ||
        _resolvedCustomerProfileIds.contains(customerId)) {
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
      logApiResponse(
        tag: 'INCOMING CALLER PROFILE API',
        statusCode: response.statusCode,
        body: response.body,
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
    if (_isIncomingRingtonePlaying || respondingCallAction.value.isNotEmpty) {
      return;
    }
    _isIncomingRingtonePlaying = true;
    unawaited(_startIncomingRingtonePlayback());
  }

  Future<void> _startIncomingRingtonePlayback() async {
    try {
      await _incomingRingtoneChannel.invokeMethod<void>('start');
      if (!_isIncomingRingtonePlaying) {
        await _incomingRingtoneChannel.invokeMethod<void>('stop');
        return;
      }
      _isNativeRingtonePlaying = true;
      return;
    } on PlatformException catch (error) {
      print('[INCOMING VOICE CALL RINGTONE] Native ringtone error: $error');
    } on MissingPluginException {
      print(
        '[INCOMING VOICE CALL RINGTONE] Native ringtone is unavailable; '
        'using the system alert sound.',
      );
    }

    if (!_isIncomingRingtonePlaying) return;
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
    _isIncomingRingtonePlaying = false;
    _incomingRingtoneTimer?.cancel();
    _incomingRingtoneTimer = null;
    if (!_isNativeRingtonePlaying) return;
    _isNativeRingtonePlaying = false;
    unawaited(
      _incomingRingtoneChannel.invokeMethod<void>('stop').catchError((
        Object error,
      ) {
        print('[INCOMING VOICE CALL RINGTONE] Stop error: $error');
      }),
    );
  }

  Future<void> acceptIncomingCall() => _respondToIncomingCall(accept: true);

  Future<void> rejectIncomingCall() => _respondToIncomingCall(accept: false);

  Future<void> _respondToIncomingCall({required bool accept}) async {
    final call = incomingCall.value;
    if (call == null || respondingCallId.value.isNotEmpty) return;

    final callId = (call['call_id'] ?? call['id'])?.toString().trim() ?? '';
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
    final isVideoCall =
        incomingCallType.value == 'video' ||
        call['call_type']?.toString().toLowerCase() == 'video';
    _stopIncomingRingtone();
    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final url = accept
          ? isVideoCall
                ? ApiEndpoints.videoCallAcceptUrl(callId)
                : ApiEndpoints.voiceCallAcceptUrl(callId)
          : isVideoCall
          ? ApiEndpoints.videoCallRejectUrl(callId)
          : ApiEndpoints.voiceCallRejectUrl(callId);
      final action = accept ? 'ACCEPT' : 'REJECT';
      final callLabel = isVideoCall ? 'VIDEO' : 'VOICE';

      print('[$action $callLabel CALL API] Request Method: POST');
      print('[$action $callLabel CALL API] Endpoint: $url');
      final response = await _connect.post(url, null, headers: headers);
      logApiResponse(
        tag: '$action $callLabel CALL API',
        statusCode: response.statusCode,
        body: response.body,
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

      _handledIncomingCallIds.add('${isVideoCall ? 'video' : 'voice'}:$callId');
      incomingCall.value = null;
      incomingCallType.value = '';
      _stopIncomingRingtone();
      if (accept) {
        final callDetails = Map<String, dynamic>.from(call);
        final responseDetails = response.body is Map
            ? _flattenCallPayload(response.body as Map<dynamic, dynamic>)
            : <String, dynamic>{};
        final responseFields = responseDetails.keys.toList()..sort();
        print(
          '[ACCEPT $callLabel CALL API] Response fields (values hidden): '
          '$responseFields',
        );
        if (response.body is Map) {
          callDetails.addAll(responseDetails);
        }
        if (callDetails['status']?.toString().toLowerCase() == 'ringing') {
          callDetails['status'] = 'accepted';
        }
        callDetails['customer_id'] ??= call['caller_id'];
        callDetails['creator_id'] ??= call['receiver_id'];
        final customer = call['customer'];
        final customerMap = customer is Map ? customer : null;
        final customerImage =
            call['customer_profile_photo'] ??
            call['customer_image'] ??
            customerMap?['profile_photo'] ??
            customerMap?['avatar'] ??
            '';
        Get.toNamed(
          isVideoCall ? '/creator-video-call' : '/creator-voice-call',
          arguments: {
            'creator': {
              'name': incomingCallCustomerName(call),
              'image': customerImage.toString(),
              'voice': '',
            },
            'callType': isVideoCall ? 'video' : 'voice',
            'callRole': 'callee',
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
        '[${accept ? 'ACCEPT' : 'REJECT'} '
        '${isVideoCall ? 'VIDEO' : 'VOICE'} CALL API] Error: $e',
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
      if (incomingCall.value?['call_id']?.toString() == callId) {
        _startIncomingRingtone();
      }
    }
  }

  Map<String, dynamic> _flattenCallPayload(Map<dynamic, dynamic> body) {
    final details = <String, dynamic>{};
    for (final key in [
      'data',
      'call',
      'pricing',
      'billing',
      'agora',
      'rtc',
      'credentials',
      'agora_credentials',
      'rtc_credentials',
    ]) {
      final nested = body[key];
      if (nested is Map) {
        details.addAll(_flattenCallPayload(nested));
      }
    }
    details.addAll(Map<String, dynamic>.from(body));
    return details;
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
      final body = {'user_id': userId.value, 'is_online': targetStatus};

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
            ? ApiEndpoints.userStatusUrl.substring(
                0,
                ApiEndpoints.userStatusUrl.length - 1,
              )
            : ApiEndpoints.userStatusUrl;
        print('Retrying user status without trailing slash: $noSlashUrl...');
        final retryResponse = await _connect.post(
          noSlashUrl,
          body,
          headers: headers,
        );
        if (retryResponse.statusCode == 200 ||
            retryResponse.statusCode == 201) {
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
            userId.value =
                int.tryParse(resMap['user_id'].toString()) ?? userId.value;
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
          backgroundColor: isOnline.value
              ? const Color(0xFF0F3223)
              : const Color(0xFF221F35),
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
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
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
