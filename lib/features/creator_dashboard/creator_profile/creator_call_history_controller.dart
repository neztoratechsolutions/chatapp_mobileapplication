import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/api_response_logger.dart';
import '../../../core/services/session_service.dart';
import '../inbox/inbox_controller.dart';

class CreatorCallHistoryItem {
  const CreatorCallHistoryItem({
    required this.callId,
    required this.customerId,
    required this.customerName,
    required this.customerPhoto,
    required this.isVideoCall,
    required this.status,
    required this.durationSeconds,
    required this.createdAt,
    this.startTime,
    this.endTime,
    this.coins,
    this.revenue,
    this.raw = const <String, dynamic>{},
  });

  final String callId;
  final int customerId;
  final String customerName;
  final String customerPhoto;
  final bool isVideoCall;
  final String status;
  final int durationSeconds;
  final DateTime? createdAt;
  final DateTime? startTime;
  final DateTime? endTime;
  final num? coins;
  final num? revenue;
  final Map<String, dynamic> raw;

  bool get isMissed => const {
    'missed',
    'rejected',
    'declined',
    'no_answer',
    'not_answered',
    'cancelled',
    'canceled',
  }.contains(status);

  String get statusLabel {
    if (status.isEmpty) return isVideoCall ? 'Video call' : 'Voice call';
    switch (status) {
      case 'missed':
      case 'no_answer':
      case 'not_answered':
        return 'Missed';
      case 'rejected':
      case 'declined':
        return 'Rejected';
      case 'cancelled':
      case 'canceled':
        return 'Cancelled';
      case 'ended':
      case 'completed':
        return 'Completed';
      case 'accepted':
      case 'ongoing':
      case 'active':
      case 'connected':
        return 'Connected';
      case 'ringing':
      case 'initiated':
      case 'calling':
      case 'outgoing':
        return 'Incoming';
      default:
        return '${status[0].toUpperCase()}${status.substring(1)}';
    }
  }

  String get subtitle {
    final kind = isVideoCall ? 'Video call' : 'Voice call';
    final state = statusLabel;
    if (durationSeconds > 0) {
      return '$kind · $state · ${formatDuration(durationSeconds)}';
    }
    if (state.toLowerCase() == kind.toLowerCase()) {
      return kind;
    }
    return '$kind · $state';
  }

  CreatorCallHistoryItem copyWith({
    String? customerName,
    String? customerPhoto,
    String? status,
    int? durationSeconds,
    DateTime? createdAt,
    DateTime? startTime,
    DateTime? endTime,
    num? coins,
    num? revenue,
    Map<String, dynamic>? raw,
  }) {
    return CreatorCallHistoryItem(
      callId: callId,
      customerId: customerId,
      customerName: customerName ?? this.customerName,
      customerPhoto: customerPhoto ?? this.customerPhoto,
      isVideoCall: isVideoCall,
      status: status ?? this.status,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAt: createdAt ?? this.createdAt,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      coins: coins ?? this.coins,
      revenue: revenue ?? this.revenue,
      raw: raw ?? this.raw,
    );
  }

  static String formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$remainder';
    }
    return '$minutes:$remainder';
  }

  static CreatorCallHistoryItem? tryFromJson(
    Map value, {
    required int creatorId,
    required Map<int, Map<String, dynamic>> cachedProfiles,
    required bool isVideoCall,
  }) {
    final call = _flattenCallMap(value);
    final callerId = _readId(call['caller_id']);
    final receiverId = _readId(call['receiver_id']);
    final explicitCustomerId = _readId(call['customer_id']);
    final explicitCreatorId = _readId(call['creator_id']);

    final participants = {
      explicitCustomerId,
      explicitCreatorId,
      callerId,
      receiverId,
    }.whereType<int>().toSet();

    // If the API returned participant IDs, ensure this call belongs to the creator.
    if (participants.isNotEmpty && !participants.contains(creatorId)) {
      return null;
    }

    int? customerId;
    if (explicitCustomerId != null && explicitCustomerId != creatorId) {
      customerId = explicitCustomerId;
    } else if (callerId != null && callerId != creatorId) {
      customerId = callerId;
    } else if (receiverId != null && receiverId != creatorId) {
      customerId = receiverId;
    } else {
      customerId = explicitCustomerId ?? callerId ?? 0;
    }

    final nestedCustomer = call['customer'] is Map
        ? call['customer'] as Map
        : call['caller'] is Map
        ? call['caller'] as Map
        : const <String, dynamic>{};
    final cachedProfile =
        cachedProfiles[customerId] ?? const <String, dynamic>{};

    final name = _firstText([
      call['customer_name'],
      call['customer_display_name'],
      call['caller_name'],
      call['caller_display_name'],
      nestedCustomer['display_name'],
      nestedCustomer['name'],
      nestedCustomer['full_name'],
      cachedProfile['display_name'],
      cachedProfile['name'],
    ]);

    final photo = _firstText([
      call['customer_profile_photo'],
      call['customer_image'],
      call['caller_profile_photo'],
      call['caller_image'],
      nestedCustomer['profile_photo'],
      nestedCustomer['profile_picture'],
      nestedCustomer['profile_image'],
      nestedCustomer['avatar'],
      nestedCustomer['image'],
      cachedProfile['profile_photo'],
      cachedProfile['avatar'],
    ]);

    final rawDuration =
        call['duration_seconds'] ?? call['duration'];
    final durationSeconds = rawDuration is num
        ? rawDuration.floor()
        : double.tryParse(rawDuration?.toString() ?? '')?.floor() ?? 0;

    final startTime = _parseDate(call['start_time']);
    final endTime = _parseDate(call['end_time']);
    final createdAt =
        _parseDate(call['created_at']) ??
        startTime ??
        _parseDate(call['updated_at']);

    final callId =
        (call['call_id'] ?? call['video_call_id'] ?? call['id'] ?? '')
            .toString()
            .trim();

    return CreatorCallHistoryItem(
      callId: callId,
      customerId: customerId,
      customerName: name.isEmpty
          ? (customerId > 0 ? 'Customer #$customerId' : 'Customer')
          : name,
      customerPhoto: buildPhotoUrl(photo),
      isVideoCall: isVideoCall,
      status: (call['status'] ?? '').toString().trim().toLowerCase(),
      durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
      createdAt: createdAt,
      startTime: startTime,
      endTime: endTime,
      coins: _readNum(call['coins_deducted'] ?? call['coins']),
      revenue: _readNum(
        call['creator_earning'] ?? call['creator_revenue'] ?? call['revenue'],
      ),
      raw: call,
    );
  }

  static Map<String, dynamic> _flattenCallMap(Map value) {
    final result = <String, dynamic>{};
    for (final key in ['data', 'call', 'billing', 'pricing']) {
      final nested = value[key];
      if (nested is Map) {
        result.addAll(_flattenCallMap(nested));
      }
    }
    for (final entry in value.entries) {
      result[entry.key.toString()] = entry.value;
    }
    return result;
  }

  static int? _readId(Object? value) => int.tryParse(value?.toString() ?? '');

  static num? _readNum(Object? value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '');
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().trim());
  }

  static String _firstText(List<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String buildPhotoUrl(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.encodeFull(trimmed);
    }
    final cleanBase = BaseUrl.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = trimmed
        .replaceAll(RegExp(r'^/+'), '')
        .replaceAll(r'\', '/');
    return Uri.encodeFull('$cleanBase/$cleanPath');
  }
}

class CreatorCallHistoryController extends GetxController {
  final entries = <CreatorCallHistoryItem>[].obs;
  final selectedFilter = 'all'.obs; // 'all', 'video', 'voice'
  final isLoading = false.obs;
  final error = ''.obs;
  final creatorId = 0.obs;

  final isLoadingDetail = false.obs;
  final detailError = ''.obs;
  final selectedDetail = Rxn<CreatorCallHistoryItem>();

  final GetConnect _connect = GetConnect();
  final Map<int, Map<String, dynamic>> _customerProfiles = {};

  List<CreatorCallHistoryItem> get filteredEntries {
    switch (selectedFilter.value) {
      case 'video':
        return entries.where((e) => e.isVideoCall).toList();
      case 'voice':
        return entries.where((e) => !e.isVideoCall).toList();
      default:
        return entries;
    }
  }

  int get videoCallCount => entries.where((e) => e.isVideoCall).length;
  int get voiceCallCount => entries.where((e) => !e.isVideoCall).length;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchHistory();
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
  }

  Future<int> _resolveCreatorId() async {
    int id = 0;
    if (Get.arguments is Map) {
      final args = Get.arguments as Map;
      id =
          int.tryParse(
            (args['user_id'] ?? args['creator_id'] ?? args['id'] ?? '')
                .toString(),
          ) ??
          0;
    }
    if (id <= 0) {
      id = await SessionService.getUserId();
    }
    if (id <= 0) {
      id = SessionService.cachedUserId;
    }
    return id;
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await SessionService.getToken();
    return {
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> fetchHistory() async {
    if (isLoading.value) return;
    isLoading.value = true;
    error.value = '';

    try {
      final id = await _resolveCreatorId();
      if (id <= 0) {
        throw Exception('No signed-in creator ID is available');
      }
      creatorId.value = id;
      _seedProfilesFromInbox();

      final headers = await _authHeaders();
      bool videoSucceeded = false;
      bool voiceSucceeded = false;
      final List<dynamic> videoRawCalls = [];
      final List<dynamic> voiceRawCalls = [];

      // 1. Video calls for this creator: GET /video-calls/creator/{creator_id}
      try {
        final videoUrl = ApiEndpoints.videoCallsForCreatorUrl(id);
        print('[CREATOR VIDEO CALL HISTORY API] Request Method: GET');
        print('[CREATOR VIDEO CALL HISTORY API] Endpoint: $videoUrl');
        final videoResponse = await _connect.get(videoUrl, headers: headers);
        logApiResponse(
          tag: 'CREATOR VIDEO CALL HISTORY API',
          statusCode: videoResponse.statusCode,
          body: videoResponse.body,
        );
        if (videoResponse.isOk) {
          videoSucceeded = true;
          videoRawCalls.addAll(_extractCalls(videoResponse.body));
        } else if (videoResponse.statusCode == 404) {
          videoSucceeded = true;
        }
      } catch (e) {
        print('[CREATOR VIDEO CALL HISTORY API] Error: $e');
      }

      // 2. Voice calls: GET /voice-calls/
      try {
        final voiceUrl = ApiEndpoints.voiceCallsUrl;
        print('[CREATOR VOICE CALL HISTORY API] Request Method: GET');
        print('[CREATOR VOICE CALL HISTORY API] Endpoint: $voiceUrl');
        final voiceResponse = await _connect.get(voiceUrl, headers: headers);
        logApiResponse(
          tag: 'CREATOR VOICE CALL HISTORY API',
          statusCode: voiceResponse.statusCode,
          body: voiceResponse.body,
        );
        if (voiceResponse.isOk) {
          voiceSucceeded = true;
          voiceRawCalls.addAll(_extractCalls(voiceResponse.body));
        } else if (voiceResponse.statusCode == 404) {
          voiceSucceeded = true;
        }
      } catch (e) {
        print('[CREATOR VOICE CALL HISTORY API] Error: $e');
      }

      if (!videoSucceeded && !voiceSucceeded) {
        throw Exception('Both video and voice call history requests failed.');
      }

      final parsed = <CreatorCallHistoryItem>[];
      for (final raw in videoRawCalls) {
        if (raw is! Map) continue;
        final item = CreatorCallHistoryItem.tryFromJson(
          raw,
          creatorId: id,
          cachedProfiles: _customerProfiles,
          isVideoCall: true,
        );
        if (item != null) parsed.add(item);
      }
      for (final raw in voiceRawCalls) {
        if (raw is! Map) continue;
        final item = CreatorCallHistoryItem.tryFromJson(
          raw,
          creatorId: id,
          cachedProfiles: _customerProfiles,
          isVideoCall: false,
        );
        if (item != null) parsed.add(item);
      }

      // Deduplicate in case the same call appears twice
      final seenKeys = <String>{};
      final unique = <CreatorCallHistoryItem>[];
      for (final item in parsed) {
        final key = item.callId.isNotEmpty
            ? '${item.isVideoCall ? 'video' : 'voice'}:${item.callId}'
            : '${item.isVideoCall}:${item.customerId}:${item.createdAt?.millisecondsSinceEpoch}';
        if (seenKeys.add(key)) {
          unique.add(item);
        }
      }

      unique.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      entries.assignAll(unique);

      // Resolve missing customer names/photos from /users/{customer_id}
      await _hydrateCustomerProfiles(headers);
    } on Exception catch (e) {
      error.value = 'Unable to load call history. Please try again.';
      print('[CREATOR CALL HISTORY API] Error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _seedProfilesFromInbox() {
    if (!Get.isRegistered<InboxController>()) return;
    for (final conv in Get.find<InboxController>().conversations) {
      final customerId = int.tryParse(conv['customer_id']?.toString() ?? '');
      if (customerId != null && customerId > 0) {
        _customerProfiles[customerId] = {
          'display_name': conv['name'] ?? '',
          'profile_photo': conv['avatar'] ?? '',
        };
      }
    }
  }

  Future<void> _hydrateCustomerProfiles(Map<String, String> headers) async {
    final missingCustomerIds = entries
        .where(
          (item) =>
              item.customerId > 0 &&
              (item.customerName.startsWith('Customer #') ||
                  item.customerName == 'Customer' ||
                  item.customerPhoto.isEmpty) &&
              !_customerProfiles.containsKey(item.customerId),
        )
        .map((item) => item.customerId)
        .toSet()
        .take(25)
        .toList();

    if (missingCustomerIds.isEmpty) return;

    await Future.wait(
      missingCustomerIds.map((customerId) async {
        try {
          final url = ApiEndpoints.userProfileUrl(customerId);
          final response = await _connect.get(url, headers: headers);
          if (!response.isOk || response.body is! Map) return;
          final body = response.body as Map;
          final profile = body['data'] is Map ? body['data'] as Map : body;
          final name = (profile['display_name'] ?? profile['name'] ?? '')
              .toString()
              .trim();
          final photo =
              (profile['profile_photo'] ??
                      profile['profile_image'] ??
                      profile['avatar'] ??
                      '')
                  .toString()
                  .trim();
          _customerProfiles[customerId] = {
            'display_name': name,
            'profile_photo': photo,
          };
        } catch (e) {
          print('[CREATOR CALL HISTORY PROFILE API] Error for $customerId: $e');
        }
      }),
    );

    final updated = entries.map((item) {
      final profile = _customerProfiles[item.customerId];
      if (profile == null) return item;
      final fetchedName = (profile['display_name'] ?? '').toString().trim();
      final fetchedPhoto = CreatorCallHistoryItem.buildPhotoUrl(
        (profile['profile_photo'] ?? '').toString(),
      );
      return item.copyWith(
        customerName:
            fetchedName.isNotEmpty &&
                (item.customerName.startsWith('Customer #') ||
                    item.customerName == 'Customer')
            ? fetchedName
            : item.customerName,
        customerPhoto: item.customerPhoto.isEmpty && fetchedPhoto.isNotEmpty
            ? fetchedPhoto
            : item.customerPhoto,
      );
    }).toList();
    entries.assignAll(updated);
  }

  /// Fetches detailed info for a specific call using
  /// GET /video-calls/{call_id} (for video calls) or GET /voice-calls/{call_id}.
  Future<void> loadCallDetail(CreatorCallHistoryItem item) async {
    selectedDetail.value = item;
    detailError.value = '';
    if (item.callId.isEmpty) return;

    isLoadingDetail.value = true;
    try {
      final headers = await _authHeaders();
      final url = item.isVideoCall
          ? ApiEndpoints.videoCallDetailsUrl(item.callId)
          : ApiEndpoints.voiceCallDetailsUrl(item.callId);
      final tag = item.isVideoCall
          ? 'VIDEO CALL DETAILS API'
          : 'VOICE CALL DETAILS API';
      print('[$tag] Request Method: GET');
      print('[$tag] Endpoint: $url');

      final response = await _connect.get(url, headers: headers);
      logApiResponse(
        tag: tag,
        statusCode: response.statusCode,
        body: response.body,
      );

      if (!response.isOk || response.body is! Map) {
        detailError.value =
            'Could not refresh details (${response.statusCode ?? 'no response'}).';
        return;
      }

      final id = creatorId.value > 0
          ? creatorId.value
          : await _resolveCreatorId();
      final detailed = CreatorCallHistoryItem.tryFromJson(
        response.body as Map,
        creatorId: id,
        cachedProfiles: _customerProfiles,
        isVideoCall: item.isVideoCall,
      );
      if (detailed != null) {
        final merged = detailed.copyWith(
          customerName:
              (detailed.customerName.startsWith('Customer') &&
                  !item.customerName.startsWith('Customer'))
              ? item.customerName
              : detailed.customerName,
          customerPhoto: detailed.customerPhoto.isEmpty
              ? item.customerPhoto
              : detailed.customerPhoto,
        );
        selectedDetail.value = merged;
        final idx = entries.indexWhere(
          (e) =>
              e.callId == item.callId && e.isVideoCall == item.isVideoCall,
        );
        if (idx != -1) {
          entries[idx] = merged;
        }
      }
    } catch (e) {
      detailError.value = 'Unable to load latest call details.';
      print('[CALL DETAIL API] Error: $e');
    } finally {
      isLoadingDetail.value = false;
    }
  }

  List _extractCalls(Object? body) {
    if (body is List) return body;
    if (body is! Map) return const [];
    if (body.containsKey('call_id') ||
        (body.containsKey('id') && body.containsKey('status'))) {
      return [body];
    }
    for (final key in ['calls', 'data', 'results', 'items']) {
      final value = body[key];
      if (value is List) return value;
      if (value is Map) return _extractCalls(value);
    }
    return const [];
  }
}
