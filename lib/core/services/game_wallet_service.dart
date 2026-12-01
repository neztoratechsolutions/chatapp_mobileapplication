import 'package:get/get.dart';
import '../api_endpoints.dart';
import 'session_service.dart';

class GameWalletBalance {
  const GameWalletBalance({required this.coins, required this.currency});

  final int coins;
  final String currency;
}

class GameWalletService {
  static Future<GameWalletBalance> fetchBalance() async {
    final userId = await SessionService.getUserId();
    if (userId <= 0) {
      throw Exception('No signed-in customer ID is available');
    }

    final token = await SessionService.getToken();
    final url = ApiEndpoints.gameWalletUrl(userId);
    final connect = GetConnect()..timeout = const Duration(seconds: 20);
    final response = await connect.get(
      url,
      headers: {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    print('[GAME_WALLET] Endpoint: $url');
    print('[GAME_WALLET] Status code: ${response.statusCode}');
    print('[GAME_WALLET] Response body: ${response.body}');

    if (response.statusCode != 200 || response.body == null) {
      throw Exception(
        'Game wallet API returned status ${response.statusCode}',
      );
    }

    final body = response.body;
    final payload = body is Map && body['data'] is Map
        ? Map<String, Object?>.from(body['data'] as Map)
        : body is Map
        ? Map<String, Object?>.from(body)
        : throw const FormatException('Unexpected game wallet API response');
    final rawCoins = payload['coins'];
    final coins = rawCoins is int
        ? rawCoins
        : int.tryParse(rawCoins?.toString() ?? '');
    final currency = payload['currency'];
    if (coins == null || currency is! String || currency.trim().isEmpty) {
      throw const FormatException(
        'Game wallet response must include coins and currency',
      );
    }

    return GameWalletBalance(coins: coins, currency: currency);
  }
}
