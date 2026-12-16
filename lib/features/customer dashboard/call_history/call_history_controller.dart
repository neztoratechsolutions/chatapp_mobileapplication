import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/api_response_logger.dart';
import '../../../core/services/session_service.dart';
import '../chat/chat_controller.dart';

class CallHistoryEntry {
  const CallHistoryEntry({
    required this.callId,
    required this.peerId,
    required this.peerName,
    required this.peerPhoto,
    required this.isOutgoing,
    required this.isVideoCall,
    required this.status,
    required this.durationSeconds,
    required this.createdAt,
  });

  final String callId;
  final int peerId;
  final String peerName;
  final String peerPhoto;
  final bool isOutgoing;
  final bool isVideoCall;
  final String status;
  final int durationSeconds;
  final DateTime? createdAt;

  bool get isMissed =>
      !isOutgoing &&
      const {
        'missed',
        'rejected',
        'declined',
        'no_answer',
        'not_answered',
      }.contains(status);

  String get subtitle {
    if (isMissed) return 'Missed call';
    final callKind = isVideoCall ? ' video call' : ' call';
    final direction = '${isOutgoing ? 'Outgoing' : 'Incoming'}$callKind';
    if (durationSeconds > 0) {
      return '$direction · ${formatDuration(durationSeconds)}';
    }
    return direction;
  }

  static String formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  factory CallHistoryEntry.fromJson(
    Map value, {
    required int currentUserId,
    required Map<int, Map<String, dynamic>> profiles,
    required bool isVideoCall,
  }) {
    final call = Map<String, dynamic>.from(value);
    final callerId =
        _readId(call['caller_id']) ?? _readId(call['customer_id']);
    final receiverId =
        _readId(call['receiver_id']) ?? _readId(call['creator_id']);
    final customerId = _readId(call['customer_id']) ?? callerId;
    final creatorId = _readId(call['creator_id']) ?? receiverId;
    final participants = {
      customerId,
      creatorId,
      callerId,
      receiverId,
    }.whereType<int>().toSet();
    if (!participants.contains(currentUserId)) {
      throw const FormatException('Call does not include the signed-in user');
    }

    final peerId = callerId == currentUserId
        ? receiverId
        : receiverId == currentUserId
        ? callerId
        : customerId == currentUserId
        ? creatorId
        : creatorId == currentUserId
        ? customerId
        : null;
    if (peerId == null) {
      throw const FormatException('Call history record has no peer ID');
    }

    final isPeerCreator = peerId == creatorId;
    final nestedPeer = call[isPeerCreator ? 'creator' : 'customer'];
    final peerObject = nestedPeer is Map
        ? nestedPeer
        : const <String, dynamic>{};
    final profile = profiles[peerId] ?? const <String, dynamic>{};
    final name = _firstText([
      call[isPeerCreator ? 'creator_name' : 'customer_name'],
      call[isPeerCreator ? 'creator_display_name' : 'customer_display_name'],
      peerObject['display_name'],
      peerObject['name'],
      profile['display_name'],
      profile['name'],
    ]);
    final photo = _firstText([
      call[isPeerCreator ? 'creator_profile_photo' : 'customer_profile_photo'],
      call[isPeerCreator ? 'creator_image' : 'customer_image'],
      peerObject['profile_photo'],
      peerObject['profile_image'],
      peerObject['avatar'],
      profile['profile_photo'],
      profile['profile_image'],
      profile['avatar'],
    ]);

    final rawDuration = call['duration'];
    final durationSeconds = rawDuration is num
        ? rawDuration.floor()
        : double.tryParse(rawDuration?.toString() ?? '')?.floor() ?? 0;
    final rawDate =
        call['created_at'] ?? call['start_time'] ?? call['updated_at'];
    final callId = (call['call_id'] ?? call['id'] ?? '').toString().trim();

    return CallHistoryEntry(
      callId: callId,
      peerId: peerId,
      peerName: name.isEmpty ? 'User $peerId' : name,
      peerPhoto: _photoUrl(photo),
      isOutgoing: callerId == currentUserId,
      isVideoCall: isVideoCall,
      status: (call['status'] ?? '').toString().toLowerCase(),
      durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
      createdAt: DateTime.tryParse(rawDate?.toString() ?? ''),
    );
  }

  static int? _readId(Object? value) => int.tryParse(value?.toString() ?? '');

  static String _firstText(List<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _photoUrl(String path) {
    if (path.isEmpty ||
        path.startsWith('http://') ||
        path.startsWith('https://')) {
      return path;
    }
    final base = BaseUrl.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$base/${path.replaceFirst(RegExp(r'^/+'), '')}';
  }
}

class CallHistoryController extends GetxController {
  final entries = <CallHistoryEntry>[].obs;
  final isLoading = false.obs;
  final error = ''.obs;

  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchHistory();
  }

  Future<void> fetchHistory() async {
    if (isLoading.value) return;
    isLoading.value = true;
    error.value = '';

    try {
      var userId = await SessionService.getUserId();
      if (userId <= 0) userId = SessionService.cachedUserId;
      if (userId <= 0) {
        throw Exception('No signed-in user ID is available');
      }

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final voiceUrl = ApiEndpoints.voiceCallsUrl;
      print('[VOICE CALL HISTORY API] Request Method: GET');
      print('[VOICE CALL HISTORY API] Endpoint: $voiceUrl');
      final voiceResponse = await _connect.get(voiceUrl, headers: headers);
      logApiResponse(
        tag: 'VOICE CALL HISTORY API',
        statusCode: voiceResponse.statusCode,
        body: voiceResponse.body,
      );

      if (!voiceResponse.isOk) {
        throw Exception(
          'Voice call history request failed '
          '(${voiceResponse.statusCode ?? 'no response'}): '
          '${_responseMessage(voiceResponse.body)}',
        );
      }

      final videoUrl = ApiEndpoints.videoCallsForCustomerUrl(userId);
      print('[VIDEO CALL HISTORY API] Request Method: GET');
      print('[VIDEO CALL HISTORY API] Endpoint: $videoUrl');
      final videoResponse = await _connect.get(videoUrl, headers: headers);
      logApiResponse(
        tag: 'VIDEO CALL HISTORY API',
        statusCode: videoResponse.statusCode,
        body: videoResponse.body,
      );
      if (!videoResponse.isOk) {
        throw Exception(
          'Video call history request failed '
          '(${videoResponse.statusCode ?? 'no response'}): '
          '${_responseMessage(videoResponse.body)}',
        );
      }

      final profiles = _loadChatProfiles();
      final history = <CallHistoryEntry>[];
      void addCalls(List calls, {required bool isVideoCall}) {
        for (final item in calls) {
          if (item is! Map) {
            throw const FormatException(
              'Call history contains an invalid entry',
            );
          }
          final call = Map<String, dynamic>.from(item);
          final participants =
              [
                    call['customer_id'],
                    call['creator_id'],
                    call['caller_id'],
                    call['receiver_id'],
                  ]
                  .map((value) => int.tryParse(value?.toString() ?? ''))
                  .whereType<int>();
          if (!participants.contains(userId)) continue;
          history.add(
            CallHistoryEntry.fromJson(
              call,
              currentUserId: userId,
              profiles: profiles,
              isVideoCall: isVideoCall,
            ),
          );
        }
      }
      addCalls(_extractCalls(voiceResponse.body), isVideoCall: false);
      addCalls(_extractCalls(videoResponse.body), isVideoCall: true);
      history.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      entries.assignAll(history);
    } on Exception catch (exception) {
      error.value = 'Unable to load call history. Please try again.';
      print('[CALL HISTORY API] Error: $exception');
    } finally {
      isLoading.value = false;
    }
  }

  Map<int, Map<String, dynamic>> _loadChatProfiles() {
    if (!Get.isRegistered<ChatController>()) return {};
    final profiles = <int, Map<String, dynamic>>{};
    for (final user in Get.find<ChatController>().conversations) {
      final id = int.tryParse(user['id']?.toString() ?? '');
      if (id != null) profiles[id] = user;
    }
    return profiles;
  }

  List _extractCalls(Object? body) {
    if (body is List) return body;
    if (body is! Map) {
      throw const FormatException('Unexpected call history response');
    }
    if (body.containsKey('call_id')) return [body];
    for (final key in ['calls', 'data', 'results', 'items']) {
      final value = body[key];
      if (value is List) return value;
      if (value is Map) return _extractCalls(value);
    }
    throw const FormatException('Call history list was not found in response');
  }

  String _responseMessage(Object? body) {
    if (body is Map) {
      return (body['detail'] ?? body['message'] ?? body['error'] ?? body)
          .toString();
    }
    final message = body?.toString().trim() ?? '';
    return message.isEmpty ? 'Empty response body' : message;
  }
}
