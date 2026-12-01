import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class GameHistoryEntry {
  const GameHistoryEntry({
    required this.gamePlayId,
    required this.gameId,
    required this.gameName,
    required this.entryFee,
    required this.rewardAmount,
    required this.prizeCoins,
    required this.status,
    required this.matchesCompleted,
    required this.startedAt,
    required this.completedAt,
  });

  final int gamePlayId;
  final int gameId;
  final String gameName;
  final int entryFee;
  final int rewardAmount;
  final int prizeCoins;
  final String status;
  final int matchesCompleted;
  final DateTime? startedAt;
  final DateTime? completedAt;

  factory GameHistoryEntry.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Game history entry is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final gameName = json['game_name'];
    final status = json['status'];
    if (gameName is! String || status is! String) {
      throw const FormatException('Game history entry has invalid text fields');
    }

    return GameHistoryEntry(
      gamePlayId: _readInt(json['game_play_id'], 'game_play_id'),
      gameId: _readInt(json['game_id'], 'game_id'),
      gameName: gameName,
      entryFee: _readInt(json['entry_fee'], 'entry_fee'),
      rewardAmount: _readInt(json['reward_amount'], 'reward_amount'),
      prizeCoins: _readInt(json['prize_coins'], 'prize_coins'),
      status: status,
      matchesCompleted: _readInt(
        json['matches_completed'],
        'matches_completed',
      ),
      startedAt: _readDate(json['started_at']),
      completedAt: _readDate(json['completed_at']),
    );
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw FormatException('Game history entry has invalid $field');
    }
    return parsed;
  }

  static DateTime? _readDate(Object? value) {
    if (value == null || value.toString().isEmpty) return null;
    final date = DateTime.tryParse(value.toString());
    if (date == null) {
      throw FormatException('Game history entry has invalid date: $value');
    }
    return date;
  }
}

class GameHistoryController extends GetxController {
  final entries = <GameHistoryEntry>[].obs;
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
      final userId = await SessionService.getUserId();
      if (userId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final token = await SessionService.getToken();
      final url = ApiEndpoints.gameHistoryUrl(userId);
      final response = await _connect.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      _logResponse(url, response);

      if (response.statusCode != 200 || response.body == null) {
        throw Exception('Game history API returned status ${response.statusCode}');
      }

      entries.assignAll(_parseHistory(response.body));
    } on Exception catch (exception) {
      error.value = 'Unable to load game history. Please try again.';
      print('[GAME_HISTORY] Error: $exception');
    } finally {
      isLoading.value = false;
    }
  }

  List<GameHistoryEntry> _parseHistory(Object? responseBody) {
    Object? payload = responseBody;
    if (payload is Map && payload['data'] != null) {
      payload = payload['data'];
    }

    if (payload is List) {
      return payload.map(GameHistoryEntry.fromJson).toList();
    }
    if (payload is Map) {
      final json = Map<String, Object?>.from(payload);
      final rawEntries =
          json['history'] ?? json['games'] ?? json['results'];
      if (rawEntries is List) {
        return rawEntries.map(GameHistoryEntry.fromJson).toList();
      }
      if (json.containsKey('game_play_id')) {
        return [GameHistoryEntry.fromJson(json)];
      }
    }
    throw const FormatException('Unexpected game history API response');
  }

  void _logResponse(String endpoint, dynamic response) {
    print('[GAME_HISTORY] Endpoint: $endpoint');
    print('[GAME_HISTORY] Status code: ${response.statusCode}');
    print('[GAME_HISTORY] Response body: ${response.body}');
  }
}
