import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';
import 'game_controller.dart';

class ScratchController extends GetxController {
  final isLoading = false.obs;
  final isRevealed = false.obs;
  final gamePlayId = 0.obs;
  final coinsWon = 0.obs;
  final error = ''.obs;

  final GetConnect _connect = GetConnect();
  int _userId = 0;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
  }

  Future<void> play() async {
    if (isLoading.value) return;
    error.value = '';
    if (isRevealed.value) {
      isRevealed.value = false;
      gamePlayId.value = 0;
      coinsWon.value = 0;
    }
    isLoading.value = true;

    try {
      _userId = await SessionService.getUserId();
      if (_userId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      if (gamePlayId.value == 0) {
        final startResponse = await _connect.post(
          ApiEndpoints.scratchStartUrl,
          {'user_id': _userId},
          headers: await _headers(),
        );
        _logResponse(ApiEndpoints.scratchStartUrl, startResponse);
        final startBody = _requireSuccess(
          startResponse.statusCode,
          startResponse.body,
        );
        final startData = _unwrap(startBody);
        final id = _readInt(
          startData['game_play_id'] ?? startData['id'],
        );
        if (id == null) {
          throw const FormatException(
            'Scratch start response has no game_play_id',
          );
        }
        gamePlayId.value = id;
      }

      final revealResponse = await _connect.post(
        ApiEndpoints.scratchRevealUrl,
        {'user_id': _userId, 'game_play_id': gamePlayId.value},
        headers: await _headers(),
      );
      _logResponse(ApiEndpoints.scratchRevealUrl, revealResponse);
      final revealBody = _requireSuccess(
        revealResponse.statusCode,
        revealResponse.body,
      );
      final revealData = _unwrap(revealBody);
      final wonAmount = _readInt(
        revealData['coins_won'] ??
            revealData['won_coins'] ??
            revealData['reward_coins'] ??
            revealData['win_amount'] ??
            revealData['amount'] ??
            revealData['coins'],
      );
      if (wonAmount == null) {
        throw const FormatException(
          'Scratch reveal response has no reward amount',
        );
      }
      coinsWon.value = wonAmount;
      isRevealed.value = true;
      if (Get.isRegistered<GameController>()) {
        await Get.find<GameController>().fetchDailyLimits(showAlert: false);
      }
    } on Exception catch (exception) {
      error.value = 'Unable to reveal the scratch card. Please try again.';
      print('[SCRATCH_GAME] Error: $exception');
    } finally {
      isLoading.value = false;
    }
  }

  Future<Map<String, String>> _headers() async {
    final token = await SessionService.getToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Object _requireSuccess(int? statusCode, Object? body) {
    if ((statusCode != 200 && statusCode != 201) || body == null) {
      throw Exception('Scratch API returned status $statusCode');
    }
    return body;
  }

  Map<String, Object?> _unwrap(Object? value) {
    if (value is! Map) {
      throw const FormatException('Unexpected Scratch API response');
    }
    final json = Map<String, Object?>.from(value);
    final data = json['data'];
    return data is Map ? Map<String, Object?>.from(data) : json;
  }

  int? _readInt(Object? value) {
    if (value is int) return value;
    return value == null ? null : int.tryParse(value.toString());
  }

  void _logResponse(String endpoint, dynamic response) {
    print('[SCRATCH_GAME] Endpoint: $endpoint');
    print('[SCRATCH_GAME] Status code: ${response.statusCode}');
    print('[SCRATCH_GAME] Response body: ${response.body}');
  }
}
