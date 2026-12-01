import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';
import '../wallet/wallet_controller.dart';

class RewardAchievement {
  const RewardAchievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.unlocked,
  });

  final int id;
  final String name;
  final String description;
  final String icon;
  final bool unlocked;

  factory RewardAchievement.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Reward achievement is not an object');
    }

    final json = Map<String, Object?>.from(value);
    final idValue = json['id'];
    final id = idValue is int ? idValue : int.tryParse('$idValue');
    final name = json['name'];
    final description = json['description'];
    final icon = json['icon'];
    final unlocked = json['unlocked'];

    if (id == null ||
        name is! String ||
        description is! String ||
        icon is! String ||
        unlocked is! bool) {
      throw const FormatException('Reward achievement has invalid fields');
    }

    return RewardAchievement(
      id: id,
      name: name,
      description: description,
      icon: icon,
      unlocked: unlocked,
    );
  }

  IconData get iconData {
    switch (icon.toLowerCase()) {
      case 'diamond':
        return Icons.diamond_outlined;
      case 'spark':
        return Icons.auto_awesome;
      case 'trophy':
        return Icons.emoji_events_outlined;
      case 'users':
        return Icons.people_outline;
      case 'heart':
        return Icons.favorite_border;
      case 'star':
        return Icons.star_border;
      case 'fire':
        return Icons.local_fire_department_outlined;
      case 'chat':
        return Icons.chat_bubble_outline;
      default:
        return Icons.emoji_events_outlined;
    }
  }
}

class _ReferralDetails {
  const _ReferralDetails({
    required this.code,
    required this.link,
    required this.friendsJoined,
    required this.coinsEarned,
  });

  final String code;
  final String link;
  final int friendsJoined;
  final int coinsEarned;

  factory _ReferralDetails.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Referral details are not an object');
    }

    final json = Map<String, Object?>.from(value);
    final code = json['referral_code'];
    final link = json['referral_link'];
    final friendsJoined = _readInt(json['friends_joined'], 'friends_joined');
    final coinsEarned = _readInt(json['coins_earned'], 'coins_earned');
    if (code is! String || link is! String) {
      throw const FormatException('Referral details have invalid fields');
    }

    return _ReferralDetails(
      code: code,
      link: link,
      friendsJoined: friendsJoined,
      coinsEarned: coinsEarned,
    );
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    final parsed = int.tryParse('$value');
    if (parsed == null) {
      throw FormatException('Referral details have invalid $field');
    }
    return parsed;
  }
}

class _RewardsResponse {
  const _RewardsResponse({
    required this.badges,
    required this.referral,
  });

  final List<RewardAchievement> badges;
  final _ReferralDetails? referral;
}

class RewardsController extends GetxController {
  final balance = RxnInt();

  // Claim states for 7 days.
  // Day 1-3 are already claimed (true), Day 4 is current claimable (false), Days 5-7 are locked (false)
  final claimedDays = <int, bool>{
    1: true,
    2: true,
    3: true,
    4: false,
    5: false,
    6: false,
    7: false,
  }.obs;

  final checkInRewards = const <int, int>{
    1: 10,
    2: 20,
    3: 30,
    4: 50,
    5: 75,
    6: 100,
    7: 200,
  };

  final isTodayClaimed = false.obs;

  final referralCode = ''.obs;
  final referralLink = ''.obs;
  final friendsJoined = 0.obs;
  final coinsEarned = 0.obs;

  final achievements = <RewardAchievement>[].obs;
  final isLoadingRewards = false.obs;
  final rewardsError = ''.obs;
  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchRewards();

    // Try to sync with WalletController if available
    try {
      if (Get.isRegistered<WalletController>()) {
        final walletController = Get.find<WalletController>();
        balance.value = walletController.balance.value;
      }
    } catch (_) {}
  }

  Future<void> fetchRewards() async {
    if (isLoadingRewards.value) return;
    isLoadingRewards.value = true;
    rewardsError.value = '';

    try {
      final userId = await SessionService.getUserId();
      if (userId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final token = await SessionService.getToken();
      final url = ApiEndpoints.rewardsUrl(userId);
      final response = await _connect.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('[CUSTOMER_REWARDS] URL: $url');
      print('[CUSTOMER_REWARDS] Status code: ${response.statusCode}');
      print('[CUSTOMER_REWARDS] Response body: ${response.body}');

      if (response.statusCode != 200 || response.body == null) {
        throw Exception('Rewards API returned status ${response.statusCode}');
      }

      final rewards = _parseRewardsResponse(response.body);
      achievements.assignAll(rewards.badges);
      final referral = rewards.referral;
      if (referral != null) {
        referralCode.value = referral.code;
        referralLink.value = referral.link;
        friendsJoined.value = referral.friendsJoined;
        coinsEarned.value = referral.coinsEarned;
      }
    } on Exception catch (error) {
      rewardsError.value = 'Unable to load rewards. Please try again.';
      print('[CUSTOMER_REWARDS] Error: $error');
    } finally {
      isLoadingRewards.value = false;
    }
  }

  _RewardsResponse _parseRewardsResponse(Object? responseBody) {
    Object? value = responseBody;
    if (value is Map && value['data'] != null) {
      value = value['data'];
    }

    if (value is List) {
      return _RewardsResponse(
        badges: value.map(RewardAchievement.fromJson).toList(),
        referral: null,
      );
    }

    if (value is! Map) {
      throw const FormatException('Unexpected rewards API response');
    }

    final rawBadges = value['badges'] ?? value['rewards'];
    final badges = rawBadges is List
        ? rawBadges.map(RewardAchievement.fromJson).toList()
        : rawBadges == null && value.containsKey('id')
        ? [RewardAchievement.fromJson(value)]
        : throw const FormatException('Rewards response has no badges list');
    final rawReferral = value['referral'];

    return _RewardsResponse(
      badges: badges,
      referral: rawReferral == null
          ? null
          : _ReferralDetails.fromJson(rawReferral),
    );
  }

  void claimToday() {
    if (isTodayClaimed.value) return;

    // Day 4 is current
    claimedDays[4] = true;
    isTodayClaimed.value = true;

    final rewardAmount = checkInRewards[4] ?? 50;
    final currentBalance = balance.value;
    if (currentBalance != null) {
      balance.value = currentBalance + rewardAmount;
    }

    // Also update WalletController if it exists
    try {
      if (Get.isRegistered<WalletController>()) {
        final walletController = Get.find<WalletController>();
        final walletBalance = walletController.balance.value;
        if (walletBalance != null) {
          walletController.balance.value = walletBalance + rewardAmount;
        }
      }
    } catch (_) {}

    Get.snackbar(
      'Claimed Successfully!',
      'You received $rewardAmount bonus coins!',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1B1632),
      colorText: Colors.white,
      borderColor: const Color(0xFFFF58D6),
      borderWidth: 1,
      borderRadius: 16,
      margin: const EdgeInsets.all(16),
      icon: const Icon(
        Icons.check_circle_outline,
        color: Colors.green,
        size: 28,
      ),
      duration: const Duration(seconds: 3),
    );
  }

  void copyReferral() {
    final link = referralLink.value;
    if (link.isEmpty) return;
    Clipboard.setData(ClipboardData(text: link));

    Get.snackbar(
      'Copied!',
      'Referral link copied to clipboard.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1B1632),
      colorText: Colors.white,
      borderColor: const Color(0xFFFF58D6),
      borderWidth: 1,
      borderRadius: 16,
      margin: const EdgeInsets.all(16),
      icon: const Icon(
        Icons.copy_all_outlined,
        color: Color(0xFFFF58D6),
        size: 24,
      ),
      duration: const Duration(seconds: 2),
    );
  }

  void showBadgeDetails(RewardAchievement badge) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        decoration: const BoxDecoration(
          color: Color(0xFF17132F),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border(top: BorderSide(color: Colors.white10)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: badge.unlocked
                      ? [const Color(0xFF9555FF), const Color(0xFFFF58D6)]
                      : [Colors.grey.shade800, Colors.grey.shade900],
                ),
              ),
              child: Icon(badge.iconData, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            Text(
              badge.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              badge.description,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: badge.unlocked
                    ? const Color(0x1F00E676)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    badge.unlocked ? Icons.check_circle : Icons.lock_outline,
                    color: badge.unlocked ? Colors.green : Colors.white54,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    badge.unlocked ? 'Badge Unlocked' : 'Locked',
                    style: TextStyle(
                      color: badge.unlocked ? Colors.green : Colors.white54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
