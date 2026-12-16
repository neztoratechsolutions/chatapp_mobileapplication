import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/api_response_logger.dart';
import '../../../core/services/session_service.dart';
import '../favorites/favorites_controller.dart';

class CreatorDetailsView extends StatefulWidget {
  final Map<String, String>? creator;
  final dynamic userId;

  const CreatorDetailsView({super.key, this.creator, this.userId});

  @override
  State<CreatorDetailsView> createState() => _CreatorDetailsViewState();
}

class _CreatorDetailsViewState extends State<CreatorDetailsView> {
  final GetConnect _connect = GetConnect();

  bool isLoading = false;
  String? errorMessage;

  // Creator profile details (all dynamic from API)
  int id = 0;
  String name = '';
  String phone = '';
  String bio = '';
  String stateName = '';
  String gender = '';
  String status = '';
  String language = '';
  String createdAt = '';
  String profilePhoto = '';
  bool isOnline = false;
  bool isOnlineKnown = false;
  bool isVerified = false;
  bool isChatLoading = false;
  bool isVoiceCallLoading = false;
  bool isVideoCallLoading = false;
  int followersCount = 0;
  int followingCount = 0;
  bool isFollowing = false;
  bool isFollowLoading = false;
  double averageRating = 0;
  int totalReviews = 0;
  String referralCode = '';

  // Pricing (dynamic from API)
  double? chatAmount;
  double? voiceCallAmount;
  double? videoCallAmount;

  // Gallery images
  List<String> galleryImages = [];

  @override
  void initState() {
    super.initState();
    _connect.timeout = const Duration(seconds: 15);
    _populateInitialData();
    _fetchFullUserDetails();
    _fetchFollowStatus();

    final targetUserId = id > 0
        ? id
        : (widget.userId != null
              ? int.tryParse(widget.userId.toString()) ?? 0
              : 0);
    if (targetUserId > 0) {
      _fetchPricingDetails(targetUserId);
      _fetchGallery(targetUserId);
    }
  }

  Future<void> _refreshAll() async {
    final targetUserId = id > 0
        ? id
        : (widget.userId != null
              ? int.tryParse(widget.userId.toString()) ?? 0
              : 0);
    await Future.wait([
      _fetchFullUserDetails(),
      _fetchFollowStatus(),
      if (targetUserId > 0) _fetchPricingDetails(targetUserId),
      if (targetUserId > 0) _fetchGallery(targetUserId),
    ]);
  }

  Future<void> _openChat() async {
    if (isChatLoading) return;

    final otherUserId = id > 0
        ? id
        : int.tryParse(widget.userId?.toString() ?? '') ?? 0;
    if (otherUserId <= 0) {
      Get.snackbar(
        'Unable to start chat',
        'Creator ID is not available.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    var currentUserId = await SessionService.getUserId();
    if (!mounted) return;
    if (currentUserId <= 0) {
      currentUserId = SessionService.cachedUserId;
    }
    if (currentUserId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please log in to start a chat.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isChatLoading = true);
    try {
      final url = ApiEndpoints.chatWithUrl(
        otherUserId: otherUserId,
        userId: currentUserId,
      );
      final token = await SessionService.getToken();
      if (!mounted) return;
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[CREATE CHAT API] Request Method: POST');
      print('[CREATE CHAT API] Request URL: $url');
      print('[CREATE CHAT API] Request Body: null');
      final response = await _connect.post(url, null, headers: headers);
      print('[CREATE CHAT API] Response Code: ${response.statusCode}');
      print('[CREATE CHAT API] Response Body: ${response.body}');

      if (response.isOk) {
        final chatId = _extractChatId(response.body);
        if (chatId == null) {
          Get.snackbar(
            'Unable to open chat',
            'The chat API succeeded but did not return a chat ID.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF1F1834),
            colorText: Colors.white,
          );
          return;
        }
        if (mounted) {
          Get.toNamed(
            '/chat-detail',
            arguments: {...currentCreatorMap, 'chat_id': chatId.toString()},
          );
        }
      } else {
        final responseBody = response.body;
        final message = responseBody is Map
            ? (responseBody['message'] ??
                      responseBody['detail'] ??
                      responseBody['error'] ??
                      'Could not start chat.')
                  .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                  ? responseBody.toString()
                  : 'Could not start chat.');
        Get.snackbar(
          'Chat failed (${response.statusCode ?? 'no response'})',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('[CREATE CHAT API] Error: $e');
      Get.snackbar(
        'Unable to start chat',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() => isChatLoading = false);
      }
    }
  }

  int? _extractChatId(dynamic body) {
    if (body is! Map) return null;

    final chat = body['chat'] is Map ? body['chat'] as Map : null;
    final data = body['data'] is Map ? body['data'] as Map : null;
    final value =
        body['chat_id'] ??
        body['id'] ??
        chat?['chat_id'] ??
        chat?['id'] ??
        data?['chat_id'] ??
        data?['id'];
    return int.tryParse(value?.toString() ?? '');
  }

  Future<void> _startVoiceCall() async {
    if (isVoiceCallLoading) return;

    final receiverId = id > 0
        ? id
        : int.tryParse(widget.userId?.toString() ?? '') ?? 0;
    if (receiverId <= 0) {
      Get.snackbar(
        'Unable to start call',
        'Creator ID is not available.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    var callerId = await SessionService.getUserId();
    if (!mounted) return;
    if (callerId <= 0) callerId = SessionService.cachedUserId;
    if (callerId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please log in to start a call.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isVoiceCallLoading = true);
    try {
      final body = {
        'customer_id': callerId,
        'creator_id': receiverId,
        'caller_id': callerId,
        'receiver_id': receiverId,
      };
      final token = await SessionService.getToken();
      if (!mounted) return;
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      final initiateUrl = ApiEndpoints.voiceCallInitiateUrl;
      print('[VOICE CALL INITIATE API] Request Method: POST');
      print('[VOICE CALL INITIATE API] Endpoint: $initiateUrl');
      print('[VOICE CALL INITIATE API] Request Body: $body');
      final initiateResponse = await _connect.post(
        initiateUrl,
        body,
        headers: headers,
      );
      logApiResponse(
        tag: 'VOICE CALL INITIATE API',
        statusCode: initiateResponse.statusCode,
        body: initiateResponse.body,
      );

      if (!initiateResponse.isOk) {
        final responseBody = initiateResponse.body;
        final detail = responseBody is Map
            ? (responseBody['detail'] ?? '').toString().toLowerCase()
            : '';
        if (detail.contains('active call already exists')) {
          final activeCall = await _fetchActiveVoiceCall(
            headers: headers,
            customerId: callerId,
            creatorId: receiverId,
          );
          if (activeCall != null) {
            _openVoiceCall(activeCall);
            return;
          }
        }
        final message = responseBody is Map
            ? (responseBody['message'] ??
                      responseBody['detail'] ??
                      responseBody['error'] ??
                      'Could not initiate call.')
                  .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                  ? responseBody.toString()
                  : 'Could not initiate call.');
        Get.snackbar(
          'Call initiation failed '
          '(${initiateResponse.statusCode ?? 'no response'})',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        return;
      }

      final initiatedCallDetails = _flattenCallPayload(initiateResponse.body);
      final createUrl = ApiEndpoints.voiceCallCreateUrl;
      print('[VOICE CALL CREATE API] Request Method: POST');
      print('[VOICE CALL CREATE API] Endpoint: $createUrl');
      print('[VOICE CALL CREATE API] Request Body: $body');
      final response = await _connect.post(createUrl, body, headers: headers);
      logApiResponse(
        tag: 'VOICE CALL CREATE API',
        statusCode: response.statusCode,
        body: response.body,
      );

      if (!response.isOk) {
        final responseBody = response.body;
        final detail = responseBody is Map
            ? (responseBody['detail'] ?? '').toString().toLowerCase()
            : '';
        if (detail.contains('active call already exists')) {
          final activeCall = await _fetchActiveVoiceCall(
            headers: headers,
            customerId: callerId,
            creatorId: receiverId,
          );
          if (activeCall != null) {
            _openVoiceCall(activeCall);
            return;
          }
        }
        final message = responseBody is Map
            ? (responseBody['message'] ??
                      responseBody['detail'] ??
                      responseBody['error'] ??
                      'Could not create call.')
                  .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                  ? responseBody.toString()
                  : 'Could not create call.');
        Get.snackbar(
          'Call creation failed (${response.statusCode ?? 'no response'})',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        return;
      }

      if (mounted) {
        final callDetails = <String, dynamic>{
          ...initiatedCallDetails,
          ..._flattenCallPayload(response.body),
        };
        final callId = callDetails['call_id']?.toString() ?? '';
        if (callId.isNotEmpty) {
          final listUrl = ApiEndpoints.voiceCallsUrl;
          print('[VOICE CALL LIST API] Request Method: GET');
          print('[VOICE CALL LIST API] Endpoint: $listUrl');
          final listResponse = await _connect.get(listUrl, headers: headers);
          logApiResponse(
            tag: 'VOICE CALL LIST API',
            statusCode: listResponse.statusCode,
            body: listResponse.body,
          );
          if (listResponse.isOk) {
            final latestCall = _findVoiceCall(listResponse.body, callId);
            if (latestCall != null) callDetails.addAll(latestCall);
          }
        }
        if (!mounted) return;
        _openVoiceCall(callDetails);
      }
    } catch (e) {
      print('[VOICE CALL API] Error: $e');
      Get.snackbar(
        'Unable to start call',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() => isVoiceCallLoading = false);
      }
    }
  }

  Map<String, dynamic>? _findVoiceCall(dynamic body, String callId) {
    if (body is List) {
      for (final item in body) {
        final match = _findVoiceCall(item, callId);
        if (match != null) return match;
      }
      return null;
    }
    if (body is! Map) return null;
    if (body['call_id']?.toString() == callId) {
      return _flattenCallPayload(body);
    }
    for (final key in ['calls', 'data', 'results', 'items']) {
      final match = _findVoiceCall(body[key], callId);
      if (match != null) return match;
    }
    return null;
  }

  Map<String, dynamic> _flattenCallPayload(Object? body) {
    if (body is! Map) return {};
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
      if (nested is Map) details.addAll(_flattenCallPayload(nested));
    }
    details.addAll(Map<String, dynamic>.from(body));
    return details;
  }

  Future<Map<String, dynamic>?> _fetchActiveVoiceCall({
    required Map<String, String> headers,
    required int customerId,
    required int creatorId,
  }) async {
    final url = ApiEndpoints.voiceCallsUrl;
    print('[ACTIVE VOICE CALL API] Request Method: GET');
    print('[ACTIVE VOICE CALL API] Endpoint: $url');
    final response = await _connect.get(url, headers: headers);
    logApiResponse(
      tag: 'ACTIVE VOICE CALL API',
      statusCode: response.statusCode,
      body: response.body,
    );
    if (!response.isOk) return null;

    final calls = _extractVoiceCalls(response.body);
    if (calls == null) return null;
    const activeStatuses = {
      'ringing',
      'accepted',
      'connected',
      'answered',
      'in_progress',
      'ongoing',
      'active',
    };
    for (final item in calls) {
      if (item is! Map) continue;
      final call = Map<String, dynamic>.from(item);
      final callCustomerId = int.tryParse(
        (call['customer_id'] ?? call['caller_id'] ?? '').toString(),
      );
      final callCreatorId = int.tryParse(
        (call['creator_id'] ?? call['receiver_id'] ?? '').toString(),
      );
      final status = call['status']?.toString().toLowerCase() ?? '';
      final callId = call['call_id']?.toString() ?? '';
      if (callCustomerId == customerId &&
          callCreatorId == creatorId &&
          activeStatuses.contains(status) &&
          callId.isNotEmpty) {
        return call;
      }
    }
    return null;
  }

  List? _extractVoiceCalls(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;
    if (body.containsKey('call_id')) return [body];

    for (final key in ['calls', 'data', 'results', 'items']) {
      final value = body[key];
      if (value is List) return value;
      final calls = _extractVoiceCalls(value);
      if (calls != null) return calls;
    }
    return null;
  }

  void _openVoiceCall(Map<String, dynamic> callDetails) {
    if (!mounted) return;
    Get.toNamed(
      '/call',
      arguments: {
        'creator': currentCreatorMap,
        'callType': 'voice',
        'callRole': 'caller',
        'callDetails': callDetails,
      },
    );
  }

  Future<void> _startVideoCall() async {
    if (isVideoCallLoading) return;

    final receiverId = id > 0
        ? id
        : int.tryParse(widget.userId?.toString() ?? '') ?? 0;
    if (receiverId <= 0) {
      Get.snackbar(
        'Unable to start video call',
        'Creator ID is not available.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    var callerId = await SessionService.getUserId();
    if (!mounted) return;
    if (callerId <= 0) callerId = SessionService.cachedUserId;
    if (callerId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please log in to start a video call.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isVideoCallLoading = true);
    try {
      final url = ApiEndpoints.videoCallInitiateUrl;
      final body = {'caller_id': callerId, 'receiver_id': receiverId};
      final token = await SessionService.getToken();
      if (!mounted) return;
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[VIDEO CALL INITIATE API] Request Method: POST');
      print('[VIDEO CALL INITIATE API] Endpoint: $url');
      print('[VIDEO CALL INITIATE API] Request Body: $body');
      final response = await _connect.post(url, body, headers: headers);
      logApiResponse(
        tag: 'VIDEO CALL INITIATE API',
        statusCode: response.statusCode,
        body: response.body,
      );

      if (!response.isOk) {
        final responseBody = response.body;
        final message = responseBody is Map
            ? (responseBody['message'] ??
                      responseBody['detail'] ??
                      responseBody['error'] ??
                      'Could not start video call.')
                  .toString()
            : (responseBody?.toString().trim().isNotEmpty == true
                  ? responseBody.toString()
                  : 'Could not start video call.');
        Get.snackbar(
          'Video call failed (${response.statusCode ?? 'no response'})',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        return;
      }

      if (mounted) {
        final callDetails = response.body is Map
            ? _flattenCallPayload(response.body)
            : <String, dynamic>{};
        Get.toNamed(
          '/video-call',
          arguments: {
            'creator': currentCreatorMap,
            'callType': 'video',
            'callRole': 'caller',
            'callDetails': callDetails,
          },
        );
      }
    } catch (e) {
      print('[VIDEO CALL INITIATE API] Error: $e');
      Get.snackbar(
        'Unable to start video call',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() => isVideoCallLoading = false);
      }
    }
  }

  /// Helper to convert relative image paths (e.g. "uploads/xyz.jpg") to full URLs
  String _buildFullImageUrl(String? path) {
    if (path == null) return '';
    final p = path.trim();
    if (p.isEmpty) return '';
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    final cleanBase = BaseUrl.baseUrl.endsWith('/')
        ? BaseUrl.baseUrl
        : '${BaseUrl.baseUrl}/';
    final cleanPath = p.startsWith('/') ? p.substring(1) : p;
    return '$cleanBase$cleanPath';
  }

  bool? _parseBoolean(dynamic value) {
    if (value is bool) return value;
    if (value is num) {
      if (value == 1) return true;
      if (value == 0) return false;
    }

    final normalized = value?.toString().toLowerCase().trim();
    if (normalized == 'true' || normalized == '1' || normalized == 'online') {
      return true;
    }
    if (normalized == 'false' || normalized == '0' || normalized == 'offline') {
      return false;
    }
    return null;
  }

  double? _parseRate(dynamic value) {
    if (value is num) return value.toDouble();

    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    if (raw.toLowerCase() == 'free') return 0;

    final normalized = raw
        .replaceAll(',', '')
        .replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(normalized);
  }

  String _formatRate(double? amount) {
    if (amount == null) return '';
    if (amount == 0) return 'Free';
    final formattedAmount = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toString();
    return '₹$formattedAmount/min';
  }

  /// Populate with data already available from arguments/card so screen has zero flicker
  void _populateInitialData() {
    if (widget.creator != null) {
      final c = widget.creator!;
      id = int.tryParse(c['id'] ?? c['user_id'] ?? '') ?? 0;
      name = (c['name'] ?? c['display_name'] ?? '').toString().trim();
      final rawPhoto = (c['profile_photo'] ?? c['image'] ?? '')
          .toString()
          .trim();
      profilePhoto = _buildFullImageUrl(rawPhoto);
      stateName = (c['state'] ?? '').toString().trim();
      gender = (c['gender'] ?? '').toString().trim();
      phone = (c['phone'] ?? '').toString().trim();
      status = (c['status'] ?? '').toString().trim();
      language = (c['language'] ?? '').toString().trim();
      createdAt = (c['created_at'] ?? '').toString().trim();
      bio = (c['bio'] ?? '').toString().trim();
      final initialOnline = _parseBoolean(c['online'] ?? c['is_online']);
      if (initialOnline != null) {
        isOnline = initialOnline;
        isOnlineKnown = true;
      }
      if (c['is_following'] == 'true' || c['is_following'] == '1') {
        isFollowing = true;
      }

      chatAmount = _parseRate(c['chat'] ?? c['chat_amount']);
      voiceCallAmount = _parseRate(c['voice'] ?? c['voice_call_amount']);
      videoCallAmount = _parseRate(c['video'] ?? c['video_call_amount']);

      averageRating = double.tryParse(c['rating'] ?? '') ?? 0;
    }

    if (widget.userId != null) {
      id = int.tryParse(widget.userId.toString()) ?? id;
    }
  }

  /// Fetch full user details from GET /users/{user_id}
  Future<void> _fetchFullUserDetails() async {
    final targetUserId = id > 0
        ? id
        : (widget.userId != null
              ? int.tryParse(widget.userId.toString()) ?? 0
              : 0);
    if (targetUserId <= 0) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final url = ApiEndpoints.userProfileUrl(targetUserId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      Response response = await _connect.get(url, headers: headers);

      // Retry with trailing slash if needed
      if (response.statusCode == 404 ||
          response.statusCode == 301 ||
          response.statusCode == 307) {
        final queryIndex = url.indexOf('?');
        final base = queryIndex != -1 ? url.substring(0, queryIndex) : url;
        final query = queryIndex != -1 ? url.substring(queryIndex) : '';
        final slashUrl = base.endsWith('/') ? url : '$base/$query';
        final retryRes = await _connect.get(slashUrl, headers: headers);
        if (retryRes.statusCode == 200) {
          response = retryRes;
        }
      }

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.body != null) {
        Map<String, dynamic> data = {};
        if (response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['data'] != null && resMap['data'] is Map) {
            data = Map<String, dynamic>.from(resMap['data']);
          } else {
            data = Map<String, dynamic>.from(resMap);
          }
        }

        if (mounted) {
          setState(() {
            id = int.tryParse(data['id']?.toString() ?? '') ?? targetUserId;
            name = (data['display_name'] ?? data['name'] ?? name)
                .toString()
                .trim();
            phone = (data['phone'] ?? phone).toString().trim();
            bio = (data['bio'] ?? bio).toString().trim();
            referralCode = (data['referral_code'] ?? referralCode)
                .toString()
                .trim();
            gender = (data['gender'] ?? gender).toString().trim();
            status = (data['status'] ?? status).toString().trim();
            language = (data['language'] ?? language).toString().trim();
            createdAt = (data['created_at'] ?? createdAt).toString().trim();
            final parsedOnline = _parseBoolean(data['is_online']);
            if (parsedOnline != null) {
              isOnline = parsedOnline;
              isOnlineKnown = true;
            }
            isVerified = data['is_verified'] == true;
            followersCount =
                int.tryParse(data['followers_count']?.toString() ?? '') ??
                followersCount;
            followingCount =
                int.tryParse(data['following_count']?.toString() ?? '') ??
                followingCount;
            if (data['is_following'] != null) {
              isFollowing =
                  data['is_following'] == true ||
                  data['is_following'] == 1 ||
                  data['is_following'].toString().toLowerCase() == 'true' ||
                  data['is_following'].toString().toLowerCase() == 'following';
            }

            // State resolution
            if (data['state'] != null) {
              if (data['state'] is Map) {
                stateName = (data['state']['name'] ?? stateName)
                    .toString()
                    .trim();
              } else {
                stateName = data['state'].toString().trim();
              }
            } else if (data['state_name'] != null) {
              stateName = data['state_name'].toString().trim();
            }

            // Profile photo
            final rawPhoto = (data['profile_photo'] ?? '').toString().trim();
            if (rawPhoto.isNotEmpty) {
              profilePhoto = _buildFullImageUrl(rawPhoto);
            }

            // Reviews
            if (data['reviews'] != null && data['reviews'] is Map) {
              final r = data['reviews'] as Map;
              averageRating =
                  double.tryParse(r['average_rating']?.toString() ?? '') ??
                  averageRating;
              totalReviews =
                  int.tryParse(r['total_reviews']?.toString() ?? '') ??
                  totalReviews;
            }

            // Pricing
            final pricing = data['pricing'] is Map
                ? data['pricing'] as Map
                : data;
            chatAmount =
                _parseRate(pricing['chat_amount'] ?? pricing['chat']) ??
                chatAmount;
            voiceCallAmount =
                _parseRate(pricing['voice_call_amount'] ?? pricing['voice']) ??
                voiceCallAmount;
            videoCallAmount =
                _parseRate(pricing['video_call_amount'] ?? pricing['video']) ??
                videoCallAmount;

            // Gallery
            if (data['gallery'] != null && data['gallery'] is List) {
              for (final g in data['gallery']) {
                if (g is Map && g['photo'] != null) {
                  final gPhoto = _buildFullImageUrl(g['photo'].toString());
                  if (gPhoto.isNotEmpty && !galleryImages.contains(gPhoto)) {
                    galleryImages.add(gPhoto);
                  }
                }
              }
            }

            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
            errorMessage = 'Could not load fresh details';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
  }

  /// Fetch pricing from GET /pricing-details/user/{userId}
  Future<void> _fetchPricingDetails(int targetUserId) async {
    try {
      final url = ApiEndpoints.userPricingUrl(targetUserId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await _connect.get(url, headers: headers);
      if (response.statusCode == 200 && response.body != null) {
        Map<String, dynamic>? dataMap;
        if (response.body is Map) {
          final map = response.body as Map;
          if (map['data'] != null && map['data'] is Map) {
            dataMap = Map<String, dynamic>.from(map['data']);
          } else if (map['data'] != null &&
              map['data'] is List &&
              (map['data'] as List).isNotEmpty) {
            dataMap = Map<String, dynamic>.from((map['data'] as List).first);
          } else {
            dataMap = Map<String, dynamic>.from(map);
          }
        } else if (response.body is List &&
            (response.body as List).isNotEmpty) {
          dataMap = Map<String, dynamic>.from((response.body as List).first);
        }

        final pricingData = dataMap;
        if (pricingData != null && mounted) {
          setState(() {
            chatAmount =
                _parseRate(pricingData['chat_amount'] ?? pricingData['chat']) ??
                chatAmount;
            voiceCallAmount =
                _parseRate(
                  pricingData['voice_call_amount'] ?? pricingData['voice'],
                ) ??
                voiceCallAmount;
            videoCallAmount =
                _parseRate(
                  pricingData['video_call_amount'] ?? pricingData['video'],
                ) ??
                videoCallAmount;
          });
        }
      }
    } catch (_) {}
  }

  /// Fetch gallery from GET /gallery/user/{userId}
  Future<void> _fetchGallery(int targetUserId) async {
    try {
      final url = ApiEndpoints.userGalleryUrl(targetUserId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await _connect.get(url, headers: headers);
      if (response.statusCode == 200 && response.body != null) {
        List rawList = [];
        if (response.body is List) {
          rawList = response.body;
        } else if (response.body is Map && response.body['data'] is List) {
          rawList = response.body['data'];
        }
        final List<String> loaded = [];
        for (final item in rawList) {
          if (item is Map) {
            final photo = (item['photo'] ?? item['image'] ?? item['file'] ?? '')
                .toString();
            final fullUrl = _buildFullImageUrl(photo);
            if (fullUrl.isNotEmpty && !loaded.contains(fullUrl)) {
              loaded.add(fullUrl);
            }
          }
        }
        if (loaded.isNotEmpty && mounted) {
          setState(() {
            for (final img in loaded) {
              if (!galleryImages.contains(img)) galleryImages.add(img);
            }
          });
        }
      }
    } catch (_) {}
  }

  /// Fetch follow status from GET /follow-details/status
  Future<void> _fetchFollowStatus() async {
    final targetFollowingId = id > 0
        ? id
        : (widget.userId != null
              ? int.tryParse(widget.userId.toString()) ?? 0
              : 0);
    if (targetFollowingId <= 0) return;

    int currentFollowerId = await SessionService.getUserId();
    if (currentFollowerId <= 0) {
      currentFollowerId = SessionService.cachedUserId;
    }
    if (currentFollowerId <= 0) return;

    try {
      final url = ApiEndpoints.followStatusUrl(
        followerId: currentFollowerId,
        followingId: targetFollowingId,
      );
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      Response response = await _connect.get(url, headers: headers);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.body != null) {
        bool following = false;
        final resBody = response.body;

        if (resBody is Map) {
          final statusStr =
              (resBody['follow_status'] ??
                      resBody['status'] ??
                      resBody['data']?['follow_status'] ??
                      resBody['data']?['status'] ??
                      '')
                  .toString()
                  .toLowerCase()
                  .trim();

          final isFollowingBool =
              resBody['is_following'] ??
              resBody['following'] ??
              resBody['data']?['is_following'];

          if (isFollowingBool == true ||
              statusStr == 'following' ||
              statusStr == 'followed' ||
              statusStr == 'active') {
            following = true;
          } else if (isFollowingBool == false ||
              statusStr == 'not_following' ||
              statusStr == 'unfollowed' ||
              statusStr == 'none') {
            following = false;
          }
        } else if (resBody is bool) {
          following = resBody;
        } else if (resBody is String) {
          final s = resBody.toLowerCase().trim();
          following = s == 'following' || s == 'true';
        }

        if (mounted) {
          setState(() {
            isFollowing = following;
          });
        }
      }
    } catch (_) {}
  }

  /// Follow creator via POST /follow-details/
  Future<void> _handleFollow() async {
    final targetFollowingId = id > 0
        ? id
        : (widget.userId != null
              ? int.tryParse(widget.userId.toString()) ?? 0
              : 0);

    if (targetFollowingId <= 0) {
      Get.snackbar(
        'Error',
        'Creator ID not found',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    int currentFollowerId = await SessionService.getUserId();
    if (currentFollowerId <= 0) {
      currentFollowerId = SessionService.cachedUserId;
    }

    if (currentFollowerId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please login to follow creators',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    if (currentFollowerId == targetFollowingId) {
      Get.snackbar(
        'Notice',
        'You cannot follow yourself',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isFollowLoading = true);

    try {
      final url = ApiEndpoints.followDetailsUrl;
      final body = {
        'following_id': targetFollowingId,
        'follower_id': currentFollowerId,
        'follow_status': 'following',
      };

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      Response response = await _connect.post(url, body, headers: headers);

      if (response.statusCode == 404 ||
          response.statusCode == 301 ||
          response.statusCode == 307) {
        final altUrl = url.endsWith('/')
            ? url.substring(0, url.length - 1)
            : '$url/';
        final retryRes = await _connect.post(altUrl, body, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          setState(() {
            isFollowing = true;
            followersCount += 1;
          });
        }
        Get.snackbar(
          'Success',
          'You are now following $name',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
        await _fetchFollowStatus();
      } else {
        String msg = 'Failed to follow $name';
        if (response.body is Map) {
          msg =
              response.body['message'] ??
              response.body['detail'] ??
              response.body['error'] ??
              msg;
        }
        Get.snackbar(
          'Notice',
          msg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() => isFollowLoading = false);
      }
    }
  }

  /// Map representation for navigating to chat and call
  Map<String, String> get currentCreatorMap => {
    'id': id.toString(),
    'user_id': id.toString(),
    'name': name,
    'display_name': name,
    'image': profilePhoto,
    'profile_photo': profilePhoto,
    'state': stateName,
    'gender': gender,
    'phone': phone,
    'bio': bio,
    'status': status,
    'language': language,
    'rating': averageRating > 0 ? averageRating.toStringAsFixed(1) : '',
    'followers': followersCount.toString(),
    'chat': _formatRate(chatAmount),
    'voice': _formatRate(voiceCallAmount),
    'video': _formatRate(videoCallAmount),
    'online': isOnlineKnown ? isOnline.toString() : '',
  };

  String _formatCreatedDate(String rawDate) {
    if (rawDate.isEmpty) return '';
    try {
      final dt = DateTime.parse(rawDate);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return rawDate.length > 10 ? rawDate.substring(0, 10) : rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF58D6);
    final favoritesController = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : Get.put(FavoritesController());

    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';
    final hasPhoto = profilePhoto.isNotEmpty && profilePhoto.startsWith('http');

    return Scaffold(
      backgroundColor: const Color(0xFF120B28),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF58D6),
          backgroundColor: const Color(0xFF1F1834),
          onRefresh: _refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Navigation Bar
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Spacer(),
                    if (isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFFF58D6),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Obx(() {
                      final isFav =
                          favoritesController.isFavorite(id.toString()) ||
                          favoritesController.isFavorite(name);
                      return IconButton(
                        onPressed: () => favoritesController.toggleFavorite(
                          currentCreatorMap,
                        ),
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.red : Colors.white70,
                        ),
                      );
                    }),
                    IconButton(
                      onPressed: () => Get.toNamed('/rewards'),
                      icon: const Icon(
                        Icons.card_giftcard,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Hero Avatar Profile Photo
                Center(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: hasPhoto
                                ? Image.network(
                                    profilePhoto,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _buildInitialAvatar(initial),
                                  )
                                : _buildInitialAvatar(initial),
                          ),
                          // Online / Offline Indicator Beacon
                          if (isOnlineKnown)
                            Positioned(
                              bottom: 12,
                              right: 12,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: isOnline
                                      ? const Color(0xFF00E676)
                                      : Colors.grey,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                  boxShadow: isOnline
                                      ? [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF00E676,
                                            ).withOpacity(0.6),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Name & Verified Badge
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF00E676),
                          size: 24,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // State & Gender Tagline (Dynamic)
                Center(
                  child: Text(
                    gender.isNotEmpty && stateName.isNotEmpty
                        ? '$stateName · $gender'
                        : (stateName.isNotEmpty ? stateName : gender),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Ratings & Reviews Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (averageRating > 0) ...[
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFD700),
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                    if (totalReviews > 0 || followersCount > 0) ...[
                      if (averageRating > 0) const SizedBox(width: 14),
                      Text(
                        totalReviews > 0
                            ? '$totalReviews reviews'
                            : '$followersCount followers',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                    if (status.isNotEmpty || isOnlineKnown) ...[
                      if (averageRating > 0 ||
                          totalReviews > 0 ||
                          followersCount > 0)
                        const SizedBox(width: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isOnline
                              ? const Color(0xFF00E676).withOpacity(0.18)
                              : Colors.white10,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          status.isNotEmpty
                              ? status
                              : (isOnline ? 'Online' : 'Offline'),
                          style: TextStyle(
                            color: isOnline
                                ? const Color(0xFF00E676)
                                : Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),

                // Bio Card (if bio is present)
                if (bio.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1834),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      bio,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.6,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Action Row (Follow & Quick Icons)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: isFollowLoading ? null : _handleFollow,
                        icon: isFollowLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                isFollowing
                                    ? Icons.check_circle_rounded
                                    : Icons.person_add_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                        label: Text(
                          isFollowing ? 'Following' : 'Follow',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFollowing
                              ? const Color(0xFF2E2450)
                              : accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Obx(() {
                      final isFav =
                          favoritesController.isFavorite(id.toString()) ||
                          favoritesController.isFavorite(name);
                      return GestureDetector(
                        onTap: () => favoritesController.toggleFavorite(
                          currentCreatorMap,
                        ),
                        child: _buildCircleAction(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.red : Colors.white70,
                        ),
                      );
                    }),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => Get.toNamed('/rewards'),
                      child: _buildCircleAction(Icons.card_giftcard),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Creator Information Card (Dynamic details from GET API)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1834),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'About Creator',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (stateName.isNotEmpty)
                        _buildInfoRow(
                          Icons.location_on_outlined,
                          'State',
                          stateName,
                        ),
                      if (gender.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildInfoRow(
                          gender.toLowerCase() == 'female'
                              ? Icons.female
                              : Icons.male,
                          'Gender',
                          gender,
                        ),
                      ],
                      if (status.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildInfoRow(
                          Icons.verified_user_outlined,
                          'Status',
                          status,
                        ),
                      ],
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildInfoRow(Icons.phone_outlined, 'Phone', phone),
                      ],
                      if (createdAt.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildInfoRow(
                          Icons.calendar_today_outlined,
                          'Member Since',
                          _formatCreatedDate(createdAt),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Services and prices are provided by the creator pricing API.
                const Text(
                  'Services & Rates',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _buildServiceCard(
                      Icons.chat_bubble_outline_rounded,
                      'Chat',
                      _formatRate(chatAmount),
                      onTap: isChatLoading ? null : _openChat,
                    ),
                    const SizedBox(width: 10),
                    _buildServiceCard(
                      Icons.call_rounded,
                      'Voice',
                      _formatRate(voiceCallAmount),
                      onTap: isVoiceCallLoading ? null : _startVoiceCall,
                    ),
                    const SizedBox(width: 10),
                    _buildServiceCard(
                      Icons.videocam_outlined,
                      'Video',
                      _formatRate(videoCallAmount),
                      onTap: isVideoCallLoading ? null : _startVideoCall,
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Gallery Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Gallery (${galleryImages.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (galleryImages.isNotEmpty)
                      const Text(
                        'Tap to expand',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                if (galleryImages.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: galleryImages.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, idx) {
                        final imgUrl = galleryImages[idx];
                        return GestureDetector(
                          onTap: () => _showImagePreview(context, imgUrl),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image.network(
                                imgUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFF1F1834),
                                  child: const Icon(
                                    Icons.broken_image,
                                    color: Colors.white24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1834),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          color: Colors.white38,
                          size: 32,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'No gallery photos uploaded yet',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFFF58D6), size: 16),
        const SizedBox(width: 10),
        Text(
          '$label:',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildInitialAvatar(String initial) {
    return Container(
      color: const Color(0xFF2E124D),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCircleAction(IconData icon, {Color color = Colors.white70}) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF221838),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildServiceCard(
    IconData icon,
    String title,
    String rateText, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1834),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF58D6).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFFFF58D6), size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              if (rateText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  rateText,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePreview(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(imageUrl, fit: BoxFit.contain),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
