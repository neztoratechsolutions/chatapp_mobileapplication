import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class GiftBreakdownItem {
  const GiftBreakdownItem({
    required this.giftName,
    required this.imageUrl,
    required this.coins,
    required this.heightFraction,
  });

  final String giftName;
  final String imageUrl;
  final int coins;
  final double heightFraction;
}

class GiftsReceivedController extends GetxController {
  final selectedTab = 'Gifts'.obs;
  final isLoading = false.obs;
  final hasLoaded = false.obs;
  final errorMessage = ''.obs;
  final totalGifts = 0.obs;
  final giftCoins = 0.obs;
  final yourEarnings = ''.obs;
  final sharePercentage = ''.obs;
  final topSupporter = '—'.obs;
  final breakdownItems = <GiftBreakdownItem>[].obs;
  final showTooltipIndex = (-1).obs;

  final GetConnect _connect = GetConnect(timeout: const Duration(seconds: 30));

  @override
  void onInit() {
    super.onInit();
    fetchGiftSummary();
  }

  Future<void> fetchGiftSummary() async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = '';

    try {
      var userId = await SessionService.getUserId();
      if (userId <= 0) userId = SessionService.cachedUserId;
      if (userId <= 0) {
        errorMessage.value = 'Please log in to view gift earnings.';
        return;
      }

      final earningsUrl = ApiEndpoints.giftEarningsUrl(userId);
      final summaryUrl = ApiEndpoints.giftReceivedSummaryUrl(userId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      debugPrint('[GIFT EARNINGS API] Request Method: GET');
      debugPrint('[GIFT EARNINGS API] Endpoint: $earningsUrl');
      debugPrint('[GIFT RECEIVED SUMMARY API] Request Method: GET');
      debugPrint('[GIFT RECEIVED SUMMARY API] Endpoint: $summaryUrl');

      final responses = await Future.wait([
        _connect.get(earningsUrl, headers: headers),
        _connect.get(summaryUrl, headers: headers),
      ]);
      final earningsResponse = responses[0];
      final summaryResponse = responses[1];

      debugPrint(
        '[GIFT EARNINGS API] Response Code: ${earningsResponse.statusCode}',
      );
      debugPrint('[GIFT EARNINGS API] Response Body: ${earningsResponse.body}');
      debugPrint(
        '[GIFT RECEIVED SUMMARY API] Response Code: ${summaryResponse.statusCode}',
      );
      debugPrint(
        '[GIFT RECEIVED SUMMARY API] Response Body: ${summaryResponse.body}',
      );

      if (!earningsResponse.isOk || !summaryResponse.isOk) {
        final failedEndpoint = !earningsResponse.isOk
            ? 'Gift earnings'
            : 'Gift received summary';
        final statusCode = !earningsResponse.isOk
            ? earningsResponse.statusCode
            : summaryResponse.statusCode;
        errorMessage.value =
            '$failedEndpoint API failed (${statusCode ?? 'no response'}).';
        return;
      }

      final earningsData = _readObject(earningsResponse.body, 'earnings');
      final summaryData = _readObject(summaryResponse.body, 'summary');
      final loadedBreakdown = _buildBreakdown(earningsData['gift_details']);

      totalGifts.value = _readInt(summaryData['total_gifts'], 'total_gifts');
      giftCoins.value = _readInt(
        summaryData['total_gift_coins'],
        'total_gift_coins',
      );
      yourEarnings.value = _readAmount(
        earningsData['total_earnings'],
        'total_earnings',
      );
      sharePercentage.value = _readAmount(
        summaryData['share_percentage'],
        'share_percentage',
      );
      topSupporter.value = _readTopSupporter(summaryData['top_supporter']);
      breakdownItems.assignAll(loadedBreakdown);
      showTooltipIndex.value = -1;
      hasLoaded.value = true;
    } on FormatException catch (error) {
      errorMessage.value = 'The gift APIs returned invalid data.';
      debugPrint('[GIFT SUMMARY] Invalid response: $error');
    } catch (error) {
      errorMessage.value = 'Unable to load gift earnings. Please try again.';
      debugPrint('[GIFT SUMMARY] Request failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  List<GiftBreakdownItem> _buildBreakdown(Object? value) {
    if (value is! List) {
      throw const FormatException('gift_details must be a list');
    }

    final grouped = <String, _GiftTotal>{};
    for (final entry in value) {
      final detail = _readObject(entry, 'gift detail');
      final gift = _readObject(detail['gift'], 'gift');
      final giftName = gift['name']?.toString().trim() ?? '';
      if (giftName.isEmpty) {
        throw const FormatException('Gift detail has no gift name');
      }

      final imageUrl = gift['image']?.toString().trim() ?? '';
      final coins = _readInt(gift['coins'], 'gift.coins');
      final rawId = gift['id']?.toString().trim() ?? '';
      final key = rawId.isNotEmpty ? rawId : '$giftName|$imageUrl';
      final current = grouped[key];
      if (current == null) {
        grouped[key] = _GiftTotal(giftName, imageUrl, coins);
      } else {
        current.coins += coins;
      }
    }

    final sorted = grouped.values.toList()
      ..sort((a, b) => b.coins.compareTo(a.coins));
    final visibleGifts = sorted.take(7).toList();
    final maxCoins = visibleGifts.isEmpty ? 0 : visibleGifts.first.coins;

    return visibleGifts
        .map(
          (gift) => GiftBreakdownItem(
            giftName: gift.name,
            imageUrl: gift.imageUrl,
            coins: gift.coins,
            heightFraction: maxCoins == 0
                ? 0
                : (gift.coins / maxCoins * 0.82).clamp(0.0, 0.82),
          ),
        )
        .toList();
  }

  Map<String, dynamic> _readObject(Object? value, String field) {
    if (value is! Map) {
      throw FormatException('$field must be an object');
    }
    return Map<String, dynamic>.from(value);
  }

  int _readInt(Object? value, String field) {
    if (value is int) return value;
    final parsed = value is num ? value : num.tryParse(value?.toString() ?? '');
    if (parsed == null ||
        !parsed.isFinite ||
        parsed != parsed.roundToDouble()) {
      throw FormatException('$field must be an integer');
    }
    return parsed.toInt();
  }

  String _readAmount(Object? value, String field) {
    if (value is num) return value.toString();
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw FormatException('$field must be a number');
  }

  String _readTopSupporter(Object? value) {
    if (value == null) return '—';
    if (value is String) return value.trim().isEmpty ? '—' : value.trim();
    if (value is Map) {
      final supporter =
          value['display_name'] ?? value['username'] ?? value['name'];
      final name = supporter?.toString().trim() ?? '';
      return name.isEmpty ? '—' : name;
    }
    throw const FormatException('top_supporter has an invalid value');
  }

  void selectBar(int index) {
    if (index < 0 || index >= breakdownItems.length) return;
    showTooltipIndex.value = breakdownItems[index].coins > 0 ? index : -1;
  }

  void changeTab(String tabName) {
    if (tabName == 'Dashboard') {
      Get.offNamed('/creator-dashboard');
    } else if (tabName == 'Profile Setup') {
      Get.offNamed('/profile-setup');
    } else if (tabName == 'KYC') {
      Get.offNamed('/kyc-verify');
    } else if (tabName == 'Gallery') {
      Get.offNamed('/creator-gallery');
    } else if (tabName == 'Pricing') {
      Get.offNamed('/creator-pricing');
    } else if (tabName == 'Earnings') {
      Get.offNamed('/creator-earnings');
    } else if (tabName == 'Inbox') {
      Get.offNamed('/inbox');
    } else {
      selectedTab.value = tabName;
    }
  }
}

class _GiftTotal {
  _GiftTotal(this.name, this.imageUrl, this.coins);

  final String name;
  final String imageUrl;
  int coins;
}
