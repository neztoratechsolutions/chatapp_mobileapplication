import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';
import '../navigation/bottom_nav_controller.dart';

class DailyGameLimit {
  const DailyGameLimit({
    required this.gameId,
    required this.gameName,
    required this.dailyPlayLimit,
    required this.playsUsed,
    required this.playsRemaining,
    required this.enabled,
  });

  final int gameId;
  final String gameName;
  final int dailyPlayLimit;
  final int playsUsed;
  final int playsRemaining;
  final bool enabled;

  factory DailyGameLimit.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Daily game limit is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final gameName = json['game_name'];
    final enabled = json['enabled'];
    if (gameName is! String || enabled is! bool) {
      throw const FormatException('Daily game limit has invalid fields');
    }

    return DailyGameLimit(
      gameId: _readInt(json['game_id'], 'game_id'),
      gameName: gameName,
      dailyPlayLimit: _readInt(json['daily_play_limit'], 'daily_play_limit'),
      playsUsed: _readInt(json['plays_used'], 'plays_used'),
      playsRemaining: _readInt(json['plays_remaining'], 'plays_remaining'),
      enabled: enabled,
    );
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw FormatException('Daily game limit has invalid $field');
    }
    return parsed;
  }
}

class GameController extends GetxController {
  final dailyLimits = <DailyGameLimit>[].obs;
  final isLoadingDailyLimits = false.obs;
  final dailyLimitError = ''.obs;

  final GetConnect _connect = GetConnect();
  bool _hasShownDailyLimitAlert = false;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchDailyLimits();
  }

  Future<void> fetchDailyLimits({bool showAlert = true}) async {
    if (isLoadingDailyLimits.value) return;
    isLoadingDailyLimits.value = true;
    dailyLimitError.value = '';

    try {
      final userId = await SessionService.getUserId();
      if (userId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final token = await SessionService.getToken();
      final url = ApiEndpoints.gameDailyLimitUrl(userId);
      final response = await _connect.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      _logResponse(url, response);

      if (response.statusCode != 200 || response.body == null) {
        throw Exception('Daily limit API returned status ${response.statusCode}');
      }

      final limits = _parseDailyLimits(response.body);
      dailyLimits.assignAll(limits);
      if (showAlert &&
          !_hasShownDailyLimitAlert &&
          Get.isRegistered<BottomNavController>() &&
          Get.find<BottomNavController>().index.value == 3) {
        _hasShownDailyLimitAlert = true;
        showDailyLimits();
      }
    } on Exception catch (exception) {
      dailyLimitError.value = 'Unable to load daily game limits.';
      print('[GAME_DAILY_LIMIT] Error: $exception');
    } finally {
      isLoadingDailyLimits.value = false;
    }
  }

  List<DailyGameLimit> _parseDailyLimits(Object? responseBody) {
    Object? payload = responseBody;
    if (payload is Map && payload['data'] != null) {
      payload = payload['data'];
    }

    final rawGames = payload is List
        ? payload
        : payload is Map
        ? payload['games']
        : null;
    if (rawGames is! List) {
      throw const FormatException('Daily limit response has no games list');
    }
    return rawGames.map(DailyGameLimit.fromJson).toList();
  }

  DailyGameLimit? limitForGame(String title) {
    final keyword = title.toLowerCase().contains('scratch')
        ? 'scratch'
        : 'connect';
    for (final limit in dailyLimits) {
      if (limit.gameName.toLowerCase().contains(keyword)) return limit;
    }
    return null;
  }

  List<DailyGameLimit> get supportedGames => dailyLimits
      .where((limit) {
        final name = limit.gameName.toLowerCase();
        return name.contains('scratch') || name.contains('connect');
      })
      .toList();

  void openGame(DailyGameLimit limit) {
    if (!limit.enabled || limit.playsRemaining <= 0) {
      showDailyLimits();
      return;
    }

    final route = limit.gameName.toLowerCase().contains('scratch')
        ? '/scratch-win'
        : '/color-connect';
    Get.toNamed(route)?.then((_) => fetchDailyLimits(showAlert: false));
  }

  void showDailyLimits() {
    Get.dialog<void>(
      AlertDialog(
        backgroundColor: const Color(0xFF17132F),
        title: const Text(
          "Today's game limits",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: dailyLimits.isEmpty
            ? Text(
                dailyLimitError.value.isEmpty
                    ? 'No daily game limits were returned.'
                    : dailyLimitError.value,
                style: const TextStyle(color: Colors.white70),
              )
            : SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: dailyLimits
                        .map(
                          (limit) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  limit.enabled
                                      ? Icons.sports_esports_outlined
                                      : Icons.block,
                                  color: limit.enabled
                                      ? const Color(0xFFFF58D6)
                                      : Colors.redAccent,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        limit.gameName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        limit.enabled
                                            ? '${limit.playsUsed}/${limit.dailyPlayLimit} used · ${limit.playsRemaining} remaining'
                                            : 'Currently unavailable',
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFFFF58D6)),
            ),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  void _logResponse(String endpoint, dynamic response) {
    print('[GAME_DAILY_LIMIT] Endpoint: $endpoint');
    print('[GAME_DAILY_LIMIT] Status code: ${response.statusCode}');
    print('[GAME_DAILY_LIMIT] Response body: ${response.body}');
  }
}
