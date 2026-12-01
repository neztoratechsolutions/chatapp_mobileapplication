import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/services/app_settings_controller.dart';
import '../../../core/widgets/app_brand.dart';
import 'rewards_controller.dart';

class RewardsView extends GetView<RewardsController> {
  const RewardsView({super.key});

  @override
  Widget build(BuildContext context) {
    const accentColor = Color(0xFFFF58D6);
    const darkBg = Color(0xFF0F0B21);
    const cardBg = Color(0xFF17132F);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showHeaderActions = screenWidth >= 460;

    return Scaffold(
      backgroundColor: darkBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF17102F), Color(0xFF0F0B21), Color(0xFF090815)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top App Bar (consistent with other views)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 10.0,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AppBrand(
                      logoSize: 32,
                      maxNameWidth: (screenWidth * 0.32)
                          .clamp(84.0, 150.0)
                          .toDouble(),
                    ),
                    const Spacer(),
                    if (showHeaderActions) ...[
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.search_outlined,
                          color: Colors.white70,
                          size: 22,
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.card_giftcard_outlined,
                          color: Colors.white70,
                          size: 22,
                        ),
                      ),
                    ],
                    Stack(
                      children: [
                        IconButton(
                          onPressed: () => Get.toNamed('/notifications'),
                          icon: const Icon(
                            Icons.notifications_none,
                            color: Colors.white70,
                            size: 22,
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 4),
                    // Coin Balance Pill
                    Obx(
                      () => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFB300), Color(0xFFFF6F00)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF6F00).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            _buildSingleCoin(size: 14),
                            const SizedBox(width: 6),
                            Text(
                              '${controller.balance.value ?? '—'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),

              // Main Scrollable Content
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  children: [
                    const SizedBox(height: 12),

                    // Daily streak
                    Obx(
                      () => Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF30205A), Color(0xFF17132F)],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xFFB36BFF).withOpacity(0.35),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF9555FF).withOpacity(0.12),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              right: -24,
                              top: -34,
                              child: Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFFFF58D6).withOpacity(0.22),
                                      const Color(0xFFFF58D6).withOpacity(0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF9555FF),
                                              Color(0xFFFF58D6),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.local_fire_department_rounded,
                                          color: Colors.white,
                                          size: 25,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Daily streak',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            SizedBox(height: 3),
                                            Text(
                                              'Check in every day for more coins',
                                              style: TextStyle(
                                                color: Colors.white60,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(
                                              0.1,
                                            ),
                                          ),
                                        ),
                                        child: const Text(
                                          'DAY 4 / 7',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 22),
                                  const Text(
                                    'Your rewards',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: List.generate(7, (index) {
                                        final dayNum = index + 1;
                                        return Padding(
                                          padding: EdgeInsets.only(
                                            right: dayNum == 7 ? 0 : 9,
                                          ),
                                          child: _buildDayPill(
                                            dayNum: dayNum,
                                            coins:
                                                controller
                                                    .checkInRewards[dayNum] ??
                                                10,
                                            isClaimed:
                                                controller
                                                    .claimedDays[dayNum] ??
                                                false,
                                            isCurrent: dayNum == 4,
                                            width: 62,
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  InkWell(
                                    onTap: controller.isTodayClaimed.value
                                        ? null
                                        : controller.claimToday,
                                    borderRadius: BorderRadius.circular(18),
                                    child: Container(
                                      height: 52,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors:
                                              controller.isTodayClaimed.value
                                              ? [
                                                  const Color(
                                                    0xFF9555FF,
                                                  ).withOpacity(0.55),
                                                  const Color(
                                                    0xFFFF58D6,
                                                  ).withOpacity(0.55),
                                                ]
                                              : const [
                                                  Color(0xFF9555FF),
                                                  Color(0xFFFF58D6),
                                                ],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        boxShadow:
                                            controller.isTodayClaimed.value
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: accentColor
                                                      .withOpacity(0.25),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            controller.isTodayClaimed.value
                                                ? Icons.check_circle_outline
                                                : Icons.bolt_rounded,
                                            color: Colors.white,
                                            size: 19,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            controller.isTodayClaimed.value
                                                ? 'Reward claimed'
                                                : "Claim today's reward",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 2. Referral Program Card
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF211A42), Color(0xFF17132F)],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFF9555FF).withOpacity(0.25),
                        ),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFFF58D6,
                                  ).withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: const Icon(
                                  Icons.group_add_rounded,
                                  color: Color(0xFFFF8AE1),
                                  size: 23,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Invite & earn',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Obx(() {
                                      final appName =
                                          Get.find<AppSettingsController>()
                                              .appName;
                                      return Text(
                                        appName.isEmpty
                                            ? 'Bring your friends to our community'
                                            : 'Bring your friends to $appName',
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 12,
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFFFB300,
                                  ).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.monetization_on_rounded,
                                      color: Color(0xFFFFC857),
                                      size: 15,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      '500',
                                      style: TextStyle(
                                        color: Color(0xFFFFD56F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Get 500 coins for each friend who joins.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F0B21).withOpacity(0.7),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Obx(
                                    () => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          controller.referralCode.value.isEmpty
                                              ? 'Referral code unavailable'
                                              : 'Code: ${controller.referralCode.value}',
                                          style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          controller.referralLink.value.isEmpty
                                              ? controller
                                                        .isLoadingRewards
                                                        .value
                                                    ? 'Loading referral details...'
                                                    : 'Referral link unavailable'
                                              : controller.referralLink.value,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13,
                                            letterSpacing: 0.3,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => controller.copyReferral(),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFEA4DFF),
                                          Color(0xFFFF58D6),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Text(
                                      'Copy',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Obx(
                            () => Row(
                              children: [
                                Expanded(
                                  child: _buildReferralStat(
                                    icon: Icons.people_alt_outlined,
                                    value: '${controller.friendsJoined.value}',
                                    label: 'Friends joined',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildReferralStat(
                                    icon: Icons.savings_outlined,
                                    value: '${controller.coinsEarned.value}',
                                    label: 'Coins earned',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Achievements',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Unlock badges as you explore',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    Obx(() {
                      if (controller.isLoadingRewards.value) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF58D6),
                          ),
                        );
                      }

                      if (controller.rewardsError.value.isNotEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.rewardsError.value,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              TextButton(
                                onPressed: controller.fetchRewards,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }

                      if (controller.achievements.isEmpty) {
                        return const Center(
                          child: Text(
                            'No achievements yet.',
                            style: TextStyle(color: Colors.white54),
                          ),
                        );
                      }

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: controller.achievements.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.15,
                            ),
                        itemBuilder: (context, index) {
                          final badge = controller.achievements[index];
                          final isUnlocked = badge.unlocked;

                          return InkWell(
                            onTap: () => controller.showBadgeDetails(badge),
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: isUnlocked
                                      ? [const Color(0xFF2C2052), cardBg]
                                      : [
                                          const Color(0xFF1B1928),
                                          const Color(0xFF13111E),
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: isUnlocked
                                      ? const Color(
                                          0xFF9555FF,
                                        ).withOpacity(0.32)
                                      : Colors.white.withOpacity(0.06),
                                ),
                                boxShadow: isUnlocked
                                    ? [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF9555FF,
                                          ).withOpacity(0.08),
                                          blurRadius: 18,
                                          offset: const Offset(0, 7),
                                        ),
                                      ]
                                    : null,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: isUnlocked
                                            ? [
                                                const Color(0xFF9555FF),
                                                const Color(0xFFFF58D6),
                                              ]
                                            : [
                                                Colors.grey.shade800,
                                                Colors.grey.shade900,
                                              ],
                                      ),
                                      boxShadow: isUnlocked
                                          ? [
                                              BoxShadow(
                                                color: const Color(
                                                  0xFFFF58D6,
                                                ).withOpacity(0.2),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Icon(
                                      badge.iconData,
                                      color: isUnlocked
                                          ? Colors.white
                                          : Colors.white24,
                                      size: 27,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    badge.name,
                                    style: TextStyle(
                                      color: isUnlocked
                                          ? Colors.white
                                          : Colors.white54,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    badge.description,
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReferralStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.045),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFF8AE1), size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build Day pill matching reference mock-up
  Widget _buildDayPill({
    required int dayNum,
    required int coins,
    required bool isClaimed,
    required bool isCurrent,
    required double width,
  }) {
    // Styling colors based on status
    final Color textColor = isCurrent
        ? Colors.white
        : (isClaimed ? const Color(0xFF00E676) : Colors.white70);

    final Color dayLabelColor = isCurrent
        ? Colors.white.withOpacity(0.8)
        : (isClaimed ? const Color(0x9900E676) : Colors.white30);

    return Container(
      width: width,
      height: 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: isCurrent
            ? const LinearGradient(
                colors: [Color(0xFF9555FF), Color(0xFFFF58D6)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : null,
        color: isCurrent
            ? null
            : (isClaimed
                  ? const Color(0x1F00E676) // transparent green
                  : const Color(0xFF1D1936).withOpacity(0.4)),
        border: Border.all(
          color: isCurrent
              ? Colors.transparent
              : (isClaimed
                    ? const Color(0x3300E676)
                    : Colors.white.withOpacity(0.08)),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Day\n$dayNum',
            style: TextStyle(
              color: dayLabelColor,
              fontSize: 10,
              height: 1.1,
              fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '$coins',
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          // Checked indicator or space
          if (isClaimed)
            const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF00E676),
              size: 12,
            )
          else if (isCurrent)
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildSingleCoin({required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
        ),
        border: Border.all(color: const Color(0xFF5D4037), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 1.0,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          '1',
          style: TextStyle(
            color: const Color(0xFF5D4037),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.45,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}
