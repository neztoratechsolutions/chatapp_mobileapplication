import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/game_wallet_service.dart';
import '../../../core/services/session_service.dart';

class QuickPack {
  const QuickPack({
    required this.id,
    required this.coins,
    required this.bonus,
    required this.mrp,
    required this.isActive,
    required this.displayOrder,
  });

  final int id;
  final int coins;
  final int bonus;
  final int mrp;
  final bool isActive;
  final int displayOrder;

  factory QuickPack.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Quick pack entry is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final isActive = json['is_active'];
    if (isActive is! bool) {
      throw const FormatException('Quick pack is missing is_active');
    }

    return QuickPack(
      id: _readInt(json['id'], 'id'),
      coins: _readInt(json['coins'], 'coins'),
      bonus: _readInt(json['bonus'], 'bonus'),
      mrp: _readInt(json['mrp'], 'mrp'),
      isActive: isActive,
      displayOrder: _readInt(json['display_order'], 'display_order'),
    );
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    throw FormatException('Quick pack $field must be an integer');
  }
}

class WalletController extends GetxController {
  final balance = RxnInt();
  final currency = ''.obs;
  final isLoadingBalance = false.obs;
  final balanceError = ''.obs;

  final coinPacks = <QuickPack>[].obs;
  final isLoadingPacks = false.obs;
  final packsError = ''.obs;

  final selectedPackIndex = (-1).obs;
  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchWalletBalance();
    fetchQuickPacks();
  }

  Future<void> fetchWalletBalance() async {
    if (isLoadingBalance.value) return;
    isLoadingBalance.value = true;
    balanceError.value = '';

    try {
      final wallet = await GameWalletService.fetchBalance();
      balance.value = wallet.coins;
      currency.value = wallet.currency;
    } on Exception catch (error) {
      balanceError.value = 'Unable to load wallet balance. Please try again.';
      print('[GAME_WALLET] Error: $error');
    } finally {
      isLoadingBalance.value = false;
    }
  }

  Future<void> fetchQuickPacks() async {
    isLoadingPacks.value = true;
    packsError.value = '';

    try {
      final token = await SessionService.getToken();
      final response = await _connect.get(
        ApiEndpoints.quickPacksUrl,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          response.body == null) {
        throw Exception(
          'Quick packs API returned status ${response.statusCode}',
        );
      }

      final packs = _parseQuickPacks(response.body);
      coinPacks.assignAll(packs);
      selectedPackIndex.value = packs.isEmpty ? -1 : 0;
    } on Exception catch (error) {
      packsError.value = 'Unable to load quick packs. Please try again.';
      print('[QUICK_PACKS] Error: $error');
    } finally {
      isLoadingPacks.value = false;
    }
  }

  List<QuickPack> _parseQuickPacks(Object? body) {
    if (body is! List) {
      throw const FormatException('Unexpected quick packs API response');
    }

    final packs =
        body.map(QuickPack.fromJson).where((pack) => pack.isActive).toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return packs;
  }

}
