import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/api_response_logger.dart';
import '../../../core/services/session_service.dart';

class CallController extends GetxController {
  final GetConnect _connect = GetConnect();
  final creator = <String, String>{}.obs;
  final callDetails = <String, dynamic>{}.obs;
  final callType = 'voice'.obs;
  final callRole = 'caller'.obs;

  final isConnected = false.obs;
  final isMuted = false.obs;
  final isEndingCall = false.obs;
  final allowCallScreenPop = false.obs;
  final callStatus = ''.obs;
  final rtcError = ''.obs;
  final duration = 0.obs;
  final remoteUserUid = RxnInt();
  final isCameraOff = false.obs;
  final isSpeakerOn = true.obs;
  final isBackCamera = false.obs;
  final showControls = true.obs;
  final isRtcInitializing = false.obs;
  Timer? _callTimer;
  Timer? _statusPollTimer;
  Timer? _ringbackTimer;
  RtcEngine? _rtcEngine;
  bool _isFetchingStatus = false;
  bool _isFinishingCall = false;
  bool _isJoiningAgora = false;
  bool _hasJoinedAgora = false;
  bool _hasRemoteUser = false;
  bool _hasReportedMissingRtcCredentials = false;
  String _attemptedRtcConfig = '';
  String _lastLoggedCallResponseFields = '';
  Map<String, dynamic> _latestBilling = <String, dynamic>{};

  static const String _configuredAgoraAppId = String.fromEnvironment(
    'AGORA_APP_ID',
  );
  static const List<String> _appIdKeys = [
    'agora_app_id',
    'agora_appid',
    'agoraAppId',
    'rtc_app_id',
    'rtcAppId',
    'app_id',
    'appId',
  ];
  static const List<String> _tokenKeys = [
    'agora_token',
    'agoraToken',
    'rtc_token',
    'rtcToken',
    'agora_access_token',
    'agoraAccessToken',
    'rtc_access_token',
    'rtcAccessToken',
    'token',
  ];
  static const List<String> _channelKeys = [
    'agora_channel_name',
    'agoraChannelName',
    'channel_name',
    'channelName',
    'rtc_channel_name',
    'rtcChannelName',
    'agora_channel',
    'agoraChannel',
    'channel_id',
    'channelId',
    'channel',
    'rtc_channel',
    'rtcChannel',
    'room_name',
    'roomName',
    'agora_room_id',
    'agoraRoomId',
    'rtc_room_id',
    'rtcRoomId',
    'room_id',
    'roomId',
    'room',
  ];

  String get callId =>
      (callDetails['call_id'] ??
              callDetails['video_call_id'] ??
              callDetails['id'])
          ?.toString() ??
      '';
  bool get isVideoCall => callType.value == 'video';
  RtcEngine? get rtcEngine => _rtcEngine;
  String get rtcChannelId {
    final channel = _credentialValue(_channelKeys);
    return channel.isNotEmpty ? channel : callId;
  }

  String get peerName {
    final name = (creator['name'] ?? '').trim();
    return name.isNotEmpty ? name : (creator['display_name'] ?? '').trim();
  }

  String get peerPhoto => (creator['image'] ?? '').trim();

  bool get isFreeCall {
    final raw = callDetails['is_free_call'];
    return raw == true || raw?.toString().toLowerCase() == 'true';
  }

  String get pricingLabel {
    if (isFreeCall) return 'Free Call';
    final amount = _parseAmount(
      callDetails['video_call_amount'] ?? creator['video'],
    );
    if (amount > 0) {
      final priceType = (callDetails['price_type'] ?? 'per_minute').toString();
      final suffix = priceType == 'per_minute' ? '/min' : '';
      final formatted = amount == amount.roundToDouble()
          ? amount.toInt().toString()
          : amount.toString();
      return '$formatted coins$suffix';
    }
    return '';
  }

  void toggleControlsVisibility() {
    showControls.value = !showControls.value;
  }

  String get formattedDuration {
    final minutes = (duration.value ~/ 60).toString().padLeft(2, '0');
    final seconds = (duration.value % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get callStatusLabel {
    if (rtcError.value.isNotEmpty) {
      return isVideoCall ? 'Video unavailable' : 'Audio unavailable';
    }
    if (isConnected.value) return 'Connected';

    final status = callStatus.value.trim();
    if (status.isEmpty && callType.value == 'video') {
      return 'Video service unavailable';
    }
    if (status.isEmpty) return 'Status unavailable';
    if (_isActiveStatus(status)) {
      return isVideoCall ? 'Connecting video' : 'Connecting audio';
    }
    if (_isRingingStatus(status)) {
      return callRole.value == 'caller' ? 'Ringing creator' : 'Incoming call';
    }
    return '${status[0].toUpperCase()}${status.substring(1)}';
  }

  String get callProgressLabel {
    if (rtcError.value.isNotEmpty) return rtcError.value;
    if (isConnected.value) return formattedDuration;
    if (_isActiveStatus(callStatus.value)) {
      return isVideoCall ? 'Accepted · connecting video' : 'Accepted · connecting audio';
    }
    if (_isRingingStatus(callStatus.value)) {
      return callRole.value == 'caller'
          ? 'Calling creator…'
          : 'Connecting to customer…';
    }
    return callRole.value == 'caller'
        ? 'Calling creator…'
        : 'Connecting to customer…';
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
      if (args['callRole'] != null) {
        callRole.value = args['callRole'].toString();
      }
      if (args['callDetails'] is Map) {
        callDetails.addAll(Map<String, dynamic>.from(args['callDetails']));
      }
    }
    if (peerName.isEmpty && callId.isNotEmpty) {
      unawaited(_loadPeerProfile());
    }
    duration.value = _parseDuration(callDetails['duration']);
    _applyCallStatus(callDetails);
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
    unawaited(_disposeAgoraEngine(leaveChannel: true));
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

  bool _isRingingStatus(String status) => const {
    'ringing',
    'outgoing',
    'calling',
    'initiated',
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
    if (_isRingingStatus(status) && callRole.value == 'caller') {
      _startRingingSound();
    } else {
      _stopRingingSound();
    }
    if (_isActiveStatus(status)) {
      _syncDurationFromStartTime(details['start_time']);
      unawaited(_ensureAgoraCall());
    } else {
      if (!_hasRemoteUser) {
        isConnected.value = false;
        _callTimer?.cancel();
        _callTimer = null;
      }
    }
  }

  void _syncDurationFromStartTime(dynamic rawStartTime) {
    if (duration.value > 0 || rawStartTime == null) return;
    final start = DateTime.tryParse(rawStartTime.toString().trim());
    if (start == null) return;
    final elapsed = DateTime.now().difference(start.toLocal()).inSeconds;
    if (elapsed > 0) {
      duration.value = elapsed;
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
      logApiResponse(
        tag: 'VOICE CALL USER PROFILE API',
        statusCode: response.statusCode,
        body: response.body,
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
      final url = isVideoCall
          ? ApiEndpoints.videoCallDetailsUrl(callId)
          : ApiEndpoints.voiceCallDetailsUrl(callId);
      final tag = isVideoCall ? 'VIDEO CALL STATUS API' : 'VOICE CALL STATUS API';
      print('[$tag] Request Method: GET');
      print('[$tag] Endpoint: $url');
      final response = await _connect.get(url, headers: headers);
      logApiResponse(
        tag: tag,
        statusCode: response.statusCode,
        body: response.body,
      );
      if (!response.isOk) return;

      if (response.body is Map) {
        final responseFields = _callDetailFieldPaths(
          _flattenCallPayload(Map<dynamic, dynamic>.from(response.body as Map)),
        )..sort();
        final responseFieldSignature = responseFields.join('|');
        if (responseFieldSignature != _lastLoggedCallResponseFields) {
          _lastLoggedCallResponseFields = responseFieldSignature;
          print('[$tag] Response fields (values hidden): $responseFields');
        }
      }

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
      print('[${isVideoCall ? 'VIDEO' : 'VOICE'} CALL STATUS API] Error: $e');
    } finally {
      _isFetchingStatus = false;
    }
  }

  Map<String, dynamic>? _extractCallDetails(dynamic body) {
    if (body is! Map) return null;
    final details = _flattenCallPayload(body);
    if (details.containsKey('call_id') ||
        details.containsKey('video_call_id') ||
        details.containsKey('status') ||
        _appIdKeys.any(details.containsKey) ||
        _tokenKeys.any(details.containsKey) ||
        _channelKeys.any(details.containsKey)) {
      return details;
    }
    return null;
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
      'agora_config',
      'rtc_config',
      'agoraConfig',
      'rtcConfig',
      'payload',
      'result',
      'call_details',
      'callDetails',
    ]) {
      final nested = body[key];
      if (nested is Map) {
        details.addAll(_flattenCallPayload(nested));
      }
    }
    details.addAll(Map<String, dynamic>.from(body));
    return details;
  }

  String _credentialValue(List<String> keys) {
    String? findValue(Map<dynamic, dynamic> values, String key) {
      final value = values[key];
      if (value != null && value is! Map && value is! List) {
        final text = value.toString().trim();
        if (text.isNotEmpty && text != 'null') return text;
      }
      for (final nested in values.values) {
        if (nested is Map) {
          final found = findValue(Map<dynamic, dynamic>.from(nested), key);
          if (found != null) return found;
        }
      }
      return null;
    }

    for (final key in keys) {
      final value = findValue(callDetails, key);
      if (value != null) return value;
    }
    return '';
  }

  List<String> _callDetailFieldPaths(
    Map<dynamic, dynamic> value, [
    String prefix = '',
  ]) {
    final paths = <String>[];
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final path = prefix.isEmpty ? key : '$prefix.$key';
      if (entry.value is Map) {
        paths.addAll(
          _callDetailFieldPaths(
            Map<dynamic, dynamic>.from(entry.value as Map),
            path,
          ),
        );
      } else {
        paths.add(path);
      }
    }
    return paths;
  }

  Future<void> _ensureAgoraCall() async {
    if (_isJoiningAgora || _rtcEngine != null || _isFinishingCall) return;

    final apiAppId = _credentialValue(_appIdKeys);
    final appId = apiAppId.isNotEmpty ? apiAppId : _configuredAgoraAppId;
    final token = _credentialValue(_tokenKeys);
    final serverChannel = _credentialValue(_channelKeys);
    final channelId = serverChannel.isNotEmpty ? serverChannel : callId;

    // Backend signaling (/video-calls/initiate, /accept, /end) transitions
    // status to "ongoing" without Agora credentials when AGORA_APP_ID is unset.
    // Connect the call timer cleanly instead of blocking the screen with an error.
    if (appId.isEmpty || (apiAppId.isEmpty && token.isEmpty && serverChannel.isEmpty && _configuredAgoraAppId.isEmpty)) {
      if (!_hasReportedMissingRtcCredentials) {
        _hasReportedMissingRtcCredentials = true;
        print(
          '[CALL SIGNALING] Running in API-connected mode '
          '(no Agora App ID/credentials provided). Call fields: '
          '${_callDetailFieldPaths(callDetails)}',
        );
      }
      rtcError.value = '';
      isConnected.value = true;
      _startCallTimer();
      return;
    }

    if (channelId.isEmpty) {
      rtcError.value = 'Call channel ID is missing.';
      return;
    }
    _hasReportedMissingRtcCredentials = false;

    final configKey = '$appId|$channelId|$token';
    if (_attemptedRtcConfig == configKey) return;
    _attemptedRtcConfig = configKey;
    _isJoiningAgora = true;
    isRtcInitializing.value = true;
    rtcError.value = '';

    try {
      final microphonePermission = await Permission.microphone.request();
      if (!microphonePermission.isGranted) {
        rtcError.value = microphonePermission.isPermanentlyDenied
            ? 'Microphone access is blocked in device settings.'
            : 'Allow microphone access to start the call.';
        return;
      }
      if (isVideoCall) {
        final cameraPermission = await Permission.camera.request();
        if (!cameraPermission.isGranted) {
          rtcError.value = cameraPermission.isPermanentlyDenied
              ? 'Camera access is blocked in device settings.'
              : 'Allow camera access to start the video call.';
          return;
        }
      }

      final videoCall = isVideoCall;
      if (videoCall) {
        remoteUserUid.value = null;
        isCameraOff.value = false;
      }

      var uid = int.tryParse(
        _credentialValue([
          'agora_uid',
          'agoraUid',
          'rtc_uid',
          'rtcUid',
          'uid',
          callRole.value == 'caller' ? 'customer_uid' : 'creator_uid',
          callRole.value == 'caller' ? 'customerUid' : 'creatorUid',
        ]),
      );
      if (uid == null || uid <= 0) {
        uid = await SessionService.getUserId();
        if (uid <= 0) uid = SessionService.cachedUserId;
      }

      final engine = createAgoraRtcEngine();
      _rtcEngine = engine;
      await engine.initialize(
        RtcEngineContext(
          appId: appId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
      if (GetPlatform.isAndroid || GetPlatform.isIOS) {
        await engine.setDefaultAudioRouteToSpeakerphone(true);
      }
      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            print(
              '[AGORA VOICE CALL] Local user joined successfully: '
              'uid=${connection.localUid}, elapsed=${elapsed}ms.',
            );
          },
          onUserJoined: (connection, remoteUid, elapsed) {
            print('[AGORA CALL] Remote user joined: uid=$remoteUid.');
            _hasRemoteUser = true;
            if (isVideoCall) remoteUserUid.value = remoteUid;
            isConnected.value = true;
            _startCallTimer();
          },
          onRemoteAudioStateChanged:
              (connection, remoteUid, state, reason, elapsed) {
                print(
                  '[AGORA VOICE CALL] Remote audio: uid=$remoteUid, '
                  'state=$state, reason=$reason, elapsed=${elapsed}ms.',
                );
              },
          onUserOffline: (connection, remoteUid, reason) {
            print(
              '[AGORA VOICE CALL] Remote user left: uid=$remoteUid, '
              'reason=$reason.',
            );
            _hasRemoteUser = false;
            remoteUserUid.value = null;
            isConnected.value = false;
            _callTimer?.cancel();
            _callTimer = null;
          },
          onError: (error, message) {
            rtcError.value = isVideoCall
                ? 'Video connection failed. Please retry.'
                : 'Audio connection failed. Please retry.';
            _hasRemoteUser = false;
            isConnected.value = false;
            _callTimer?.cancel();
            _callTimer = null;
            print('[AGORA VOICE CALL] Error $error: $message');
          },
        ),
      );
      await engine.enableAudio();
      if (videoCall) {
        await engine.enableVideo();
        await engine.startPreview();
      }
      await engine.joinChannel(
        token: token,
        channelId: channelId,
        uid: uid > 0 ? uid : 0,
        options: ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishMicrophoneTrack: true,
          publishCameraTrack: videoCall,
          autoSubscribeAudio: true,
          autoSubscribeVideo: videoCall,
        ),
      );
      _hasJoinedAgora = true;
      print('[AGORA CALL] Join request sent; waiting for Agora events.');
    } catch (e) {
      rtcError.value = isVideoCall
          ? 'Could not connect video. Please retry.'
          : 'Could not connect audio. Please retry.';
      print('[AGORA CALL] Join failed: $e');
      await _disposeAgoraEngine();
    } finally {
      _isJoiningAgora = false;
      isRtcInitializing.value = false;
    }
  }

  Future<void> retryAudioConnection() async {
    await _disposeAgoraEngine(leaveChannel: true);
    rtcError.value = '';
    _attemptedRtcConfig = '';
    await _ensureAgoraCall();
  }

  Future<void> retryVideoConnection() async {
    await _disposeAgoraEngine(leaveChannel: true);
    rtcError.value = '';
    _attemptedRtcConfig = '';
    await _ensureAgoraCall();
  }

  Future<void> toggleCamera() async {
    final cameraOff = !isCameraOff.value;
    final engine = _rtcEngine;
    if (engine == null) {
      isCameraOff.value = cameraOff;
      return;
    }
    try {
      await engine.muteLocalVideoStream(cameraOff);
      isCameraOff.value = cameraOff;
    } catch (e) {
      print('[AGORA VIDEO CALL] Could not change camera state: $e');
      Get.snackbar(
        'Camera unavailable',
        'Could not ${cameraOff ? 'turn off' : 'turn on'} the camera: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> switchCamera() async {
    final engine = _rtcEngine;
    if (engine == null) {
      isBackCamera.value = !isBackCamera.value;
      return;
    }
    try {
      await engine.switchCamera();
      isBackCamera.value = !isBackCamera.value;
    } catch (e) {
      print('[AGORA VIDEO CALL] Could not switch camera: $e');
      Get.snackbar(
        'Camera unavailable',
        'Could not switch cameras: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> toggleMute() async {
    final mute = !isMuted.value;
    final engine = _rtcEngine;
    if (engine == null) {
      if (isConnected.value || _isActiveStatus(callStatus.value)) {
        isMuted.value = mute;
      }
      return;
    }
    if (!isConnected.value) return;

    try {
      await engine.muteLocalAudioStream(mute);
      isMuted.value = mute;
    } catch (e) {
      print('[AGORA VOICE CALL] Could not change microphone state: $e');
      Get.snackbar(
        'Microphone unavailable',
        'Could not ${mute ? 'mute' : 'unmute'} the microphone: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> toggleSpeaker() async {
    final speakerOn = !isSpeakerOn.value;
    final engine = _rtcEngine;
    if (engine == null) {
      isSpeakerOn.value = speakerOn;
      return;
    }
    try {
      await engine.setEnableSpeakerphone(speakerOn);
      isSpeakerOn.value = speakerOn;
    } catch (e) {
      print('[AGORA CALL] Could not change speaker state: $e');
    }
  }

  Future<void> _disposeAgoraEngine({bool leaveChannel = false}) async {
    final engine = _rtcEngine;
    _rtcEngine = null;
    if (engine == null) return;

    if (leaveChannel && _hasJoinedAgora) {
      try {
        await engine.leaveChannel();
      } catch (e) {
        print('[AGORA VOICE CALL] Leave failed: $e');
      }
    }
    _hasJoinedAgora = false;
    _hasRemoteUser = false;
    remoteUserUid.value = null;
    isConnected.value = false;
    try {
      await engine.release();
    } catch (e) {
      print('[AGORA VOICE CALL] Release failed: $e');
    }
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
      final endUrl = isVideoCall
          ? ApiEndpoints.videoCallEndUrl(callId)
          : ApiEndpoints.voiceCallEndUrl(callId);
      final callLabel = isVideoCall ? 'VIDEO' : 'VOICE';
      print('[END $callLabel CALL API] Request Method: POST');
      print('[END $callLabel CALL API] Endpoint: $endUrl');
      final endResponse = await _connect.post(endUrl, null, headers: headers);
      logApiResponse(
        tag: 'END $callLabel CALL API',
        statusCode: endResponse.statusCode,
        body: endResponse.body,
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

      if (endResponse.body is Map) {
        final endBody = Map<String, dynamic>.from(endResponse.body as Map);
        if (endBody['billing'] is Map) {
          _latestBilling = Map<String, dynamic>.from(endBody['billing'] as Map);
        }
        final flattenedEnd = _extractCallDetails(endBody);
        if (flattenedEnd != null) {
          callDetails.addAll(flattenedEnd);
        }
        final billedSeconds = _parseDuration(
          _latestBilling['duration_seconds'] ?? callDetails['duration'],
        );
        if (billedSeconds > duration.value) {
          duration.value = billedSeconds;
        }
      }

      final detailsUrl = isVideoCall
          ? ApiEndpoints.videoCallDetailsUrl(callId)
          : ApiEndpoints.voiceCallDetailsUrl(callId);
      print('[$callLabel CALL DETAILS API] Request Method: GET');
      print('[$callLabel CALL DETAILS API] Endpoint: $detailsUrl');
      try {
        final detailsResponse = await _connect.get(
          detailsUrl,
          headers: headers,
        );
        logApiResponse(
          tag: '$callLabel CALL DETAILS API',
          statusCode: detailsResponse.statusCode,
          body: detailsResponse.body,
        );
        if (detailsResponse.isOk) {
          final latestDetails = _extractCallDetails(detailsResponse.body);
          if (latestDetails != null) callDetails.addAll(latestDetails);
        }
      } catch (e) {
        print('[$callLabel CALL DETAILS API] Error: $e');
      }

      if (!isVideoCall) {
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
          logApiResponse(
            tag: 'UPDATE VOICE CALL API',
            statusCode: updateResponse.statusCode,
            body: updateResponse.body,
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
      }
      _finishCallLocally();
      _showCallEndedSummary();
    } catch (e) {
      print('[END ${isVideoCall ? 'VIDEO' : 'VOICE'} CALL API] Error: $e');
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
    unawaited(_disposeAgoraEngine(leaveChannel: true));
    isConnected.value = false;
    allowCallScreenPop.value = true;
    unawaited(_popCallScreen());
  }

  void _showCallEndedSummary() {
    if (!isVideoCall) return;
    final billedSeconds = _parseDuration(
      _latestBilling['duration_seconds'] ?? duration.value,
    );
    final mins = (billedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (billedSeconds % 60).toString().padLeft(2, '0');
    final free = _latestBilling['is_free_call'] == true || isFreeCall;
    final coinsDeducted = _parseAmount(_latestBilling['coins_deducted']);
    final summary = free
        ? 'Duration $mins:$secs · Free call'
        : coinsDeducted > 0
        ? 'Duration $mins:$secs · $coinsDeducted coins'
        : 'Duration $mins:$secs';
    Get.snackbar(
      'Video call ended',
      summary,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F2C34),
      colorText: const Color(0xFFFFFFFF),
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _popCallScreen() async {
    await WidgetsBinding.instance.endOfFrame;
    if (const {
      '/call',
      '/video-call',
      '/creator-voice-call',
      '/creator-video-call',
    }.contains(Get.currentRoute)) {
      Get.back();
    }
  }

  void closeCallScreen() {
    unawaited(endCall());
  }
}
