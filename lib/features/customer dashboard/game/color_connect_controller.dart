import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class ColorConnectDot {
  const ColorConnectDot({
    required this.id,
    required this.colorName,
    required this.color,
  });

  final String id;
  final String colorName;
  final Color color;

  factory ColorConnectDot.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Color Connect dot is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final id = json['dot_id'] ?? json['id'];
    final rawColor =
        json['color'] ?? json['color_name'] ?? json['colour'];
    if (id == null || rawColor == null) {
      throw const FormatException('Color Connect dot has no ID or color');
    }

    final colorName = rawColor.toString().trim().toLowerCase();
    final color = _readColor(colorName);
    if (color == null) {
      throw FormatException('Unsupported Color Connect dot color: $rawColor');
    }

    return ColorConnectDot(
      id: id.toString(),
      colorName: colorName,
      color: color,
    );
  }

  static Color? _readColor(String value) {
    const namedColors = {
      'red': Color(0xFFFF2020),
      'green': Color(0xFF00A000),
      'blue': Color(0xFF1717FF),
      'yellow': Color(0xFFFFFF00),
      'orange': Color(0xFFFFA500),
      'purple': Color(0xFF920092),
      'pink': Color(0xFFFF58D6),
      'cyan': Color(0xFF00BCD4),
    };
    final named = namedColors[value];
    if (named != null) return named;

    final hex = value.startsWith('#') ? value.substring(1) : value;
    if (!RegExp(r'^(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').hasMatch(hex)) {
      return null;
    }
    final parsed = int.parse(hex, radix: 16);
    return Color(hex.length == 6 ? 0xFF000000 | parsed : parsed);
  }
}

class ColorConnectController extends GetxController {
  final dots = <ColorConnectDot>[].obs;
  final selectedDotIds = <String>[].obs;
  final matches = 0.obs;
  final gamePlayId = 0.obs;
  final walletBalance = RxnInt();
  final isLoading = false.obs;
  final isMatching = false.obs;
  final isComplete = false.obs;
  final error = ''.obs;

  final GetConnect _connect = GetConnect();
  int _userId = 0;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
  }

  Future<void> startGame() async {
    if (isLoading.value || isMatching.value) return;
    isLoading.value = true;
    error.value = '';
    _clearGame();

    try {
      _userId = await SessionService.getUserId();
      if (_userId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final response = await _connect.post(
        ApiEndpoints.colorConnectStartUrl,
        {'user_id': _userId},
        headers: await _headers(),
      );
      _logResponse(ApiEndpoints.colorConnectStartUrl, response);
      final body = _requireSuccess(response.statusCode, response.body);
      final payload = _unwrap(body);
      final playId = _readInt(payload['game_play_id'] ?? payload['id']);
      final rawDots =
          payload['dots'] ?? payload['dot_list'] ?? payload['board'];
      if (playId == null || rawDots is! List) {
        throw const FormatException(
          'Start response must include game_play_id and dots',
        );
      }
      final startedDots = rawDots.map(ColorConnectDot.fromJson).toList();
      if (startedDots.length < 3 ||
          startedDots.length % 3 != 0 ||
          startedDots.map((dot) => dot.id).toSet().length !=
              startedDots.length) {
        throw const FormatException('Start response contains invalid dots');
      }

      gamePlayId.value = playId;
      dots.assignAll(startedDots);
      _updateBalance(payload);
    } on Exception catch (exception) {
      error.value = 'Unable to start the game. Please try again.';
      print('[COLOR_CONNECT] Start failed: $exception');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> selectDot(ColorConnectDot dot) async {
    if (isLoading.value ||
        isMatching.value ||
        isComplete.value ||
        selectedDotIds.contains(dot.id) ||
        !dots.any((item) => item.id == dot.id)) {
      return;
    }

    if (selectedDotIds.isNotEmpty) {
      final selectedColor = dots
          .firstWhere((item) => item.id == selectedDotIds.first)
          .colorName;
      if (selectedColor != dot.colorName) {
        selectedDotIds
          ..clear()
          ..add(dot.id);
        return;
      }
    }

    selectedDotIds.add(dot.id);
    if (selectedDotIds.length == 3) {
      await _submitMatch();
    }
  }

  Future<void> _submitMatch() async {
    isMatching.value = true;
    error.value = '';
    final matchedIds = List<String>.from(selectedDotIds);
    try {
      final response = await _connect.post(
        ApiEndpoints.colorConnectMatchUrl,
        {
          'user_id': _userId,
          'game_play_id': gamePlayId.value,
          'dot_ids': matchedIds,
        },
        headers: await _headers(),
      );
      _logResponse(ApiEndpoints.colorConnectMatchUrl, response);
      final body = _requireSuccess(response.statusCode, response.body);
      final payload = body is Map ? _unwrap(body) : <String, Object?>{};
      _updateBalance(payload);
      dots.removeWhere((dot) => matchedIds.contains(dot.id));
      matches.value++;
      if (dots.isEmpty) {
        await _completeGame();
      }
    } on Exception catch (exception) {
      error.value = 'Match failed. Please try again.';
      print('[COLOR_CONNECT] Match failed: $exception');
    } finally {
      selectedDotIds.clear();
      isMatching.value = false;
    }
  }

  Future<void> _completeGame() async {
    isLoading.value = true;
    try {
      final response = await _connect.post(
        ApiEndpoints.colorConnectCompleteUrl,
        {'user_id': _userId, 'game_play_id': gamePlayId.value},
        headers: await _headers(),
      );
      _logResponse(ApiEndpoints.colorConnectCompleteUrl, response);
      final body = _requireSuccess(response.statusCode, response.body);
      if (body is Map) _updateBalance(_unwrap(body));
      isComplete.value = true;
    } on Exception catch (exception) {
      error.value = 'All matches are done, but the game could not complete.';
      print('[COLOR_CONNECT] Complete failed: $exception');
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
      throw Exception('API returned status $statusCode');
    }
    return body;
  }

  Map<String, Object?> _unwrap(Object? value) {
    if (value is! Map) {
      throw const FormatException('Unexpected Color Connect API response');
    }
    final json = Map<String, Object?>.from(value);
    final data = json['data'];
    return data is Map ? Map<String, Object?>.from(data) : json;
  }

  int? _readInt(Object? value) {
    if (value is int) return value;
    return value == null ? null : int.tryParse(value.toString());
  }

  void _updateBalance(Map<String, Object?> payload) {
    walletBalance.value = _readInt(
      payload['wallet_balance'] ?? payload['balance'] ?? payload['coins'],
    ) ?? walletBalance.value;
  }

  void _logResponse(String endpoint, dynamic response) {
    print('[COLOR_CONNECT] Endpoint: $endpoint');
    print('[COLOR_CONNECT] Status code: ${response.statusCode}');
    print('[COLOR_CONNECT] Response body: ${response.body}');
  }

  void _clearGame() {
    dots.clear();
    selectedDotIds.clear();
    matches.value = 0;
    gamePlayId.value = 0;
    isComplete.value = false;
  }

  void playAgain() {
    startGame();
  }

  Future<void> retryComplete() => _completeGame();
}
