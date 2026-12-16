import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/widgets/app_brand.dart';
import 'creator_dashboard_controller.dart';

class CreatorDashboardView extends GetView<CreatorDashboardController> {
  const CreatorDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Header (Logo, App Name, Logout)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AppBrand(
                          logoSize: 38,
                          maxNameWidth: 150,
                          nameStyle: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Obx(() {
                              final profilePhoto =
                                  controller.profilePhoto.value;
                              return IconButton(
                                tooltip: 'Profile information',
                                onPressed: () =>
                                    Get.toNamed('/creator-profile-resources'),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFF221838),
                                  backgroundImage: profilePhoto.isNotEmpty
                                      ? NetworkImage(profilePhoto)
                                      : null,
                                  child: profilePhoto.isEmpty
                                      ? const Icon(
                                          Icons.person,
                                          color: Colors.white70,
                                          size: 20,
                                        )
                                      : null,
                                ),
                              );
                            }),
                            IconButton(
                              tooltip: 'Customer support',
                              icon: const Icon(
                                Icons.support_agent_rounded,
                                color: Colors.white70,
                              ),
                              onPressed: () => Get.toNamed('/customer-support'),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.logout_rounded,
                                color: Colors.white70,
                              ),
                              onPressed: controller.confirmLogout,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 2. Online status switch (connected to API http://62.72.31.253:8002/user-status/)
                    Obx(
                      () => GestureDetector(
                        onTap: controller.isUpdatingStatus.value
                            ? null
                            : controller.toggleOnlineStatus,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: controller.isOnline.value
                                ? const Color(0xFF0F3223)
                                : const Color(0xFF221F35),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: controller.isOnline.value
                                  ? const Color(0x3300C853)
                                  : Colors.white12,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  if (controller.isUpdatingStatus.value)
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFFFF58D6),
                                      ),
                                    )
                                  else
                                    Icon(
                                      Icons.power_settings_new_rounded,
                                      color: controller.isOnline.value
                                          ? const Color(0xFF00C853)
                                          : Colors.white54,
                                      size: 22,
                                    ),
                                  const SizedBox(width: 12),
                                  Text(
                                    controller.isOnline.value
                                        ? 'Online'
                                        : 'Offline',
                                    style: TextStyle(
                                      color: controller.isOnline.value
                                          ? const Color(0xFF00C853)
                                          : Colors.white54,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(
                                    controller.isOnline.value
                                        ? 'Available'
                                        : 'Unavailable',
                                    style: TextStyle(
                                      color: controller.isOnline.value
                                          ? const Color(
                                              0xFF00C853,
                                            ).withOpacity(0.8)
                                          : Colors.white38,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: controller.isOnline.value
                                          ? const Color(0xFF00C853)
                                          : Colors.white24,
                                      boxShadow: controller.isOnline.value
                                          ? [
                                              BoxShadow(
                                                color: const Color(
                                                  0xFF00C853,
                                                ).withOpacity(0.6),
                                                blurRadius: 8,
                                                spreadRadius: 2,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 3. Horizontal Tab Navigation Bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Obx(
                        () => Row(
                          children: [
                            _buildTabItem('Dashboard', Icons.grid_view_rounded),
                            const SizedBox(width: 10),
                            _buildTabItem(
                              'Inbox',
                              Icons.chat_bubble_outline_rounded,
                            ),
                            const SizedBox(width: 10),
                            _buildTabItem('Earnings', Icons.bar_chart_rounded),
                            const SizedBox(width: 10),
                            _buildTabItem(
                              'Pricing',
                              Icons.account_balance_wallet_outlined,
                            ),
                            const SizedBox(width: 10),
                            _buildTabItem('Gallery', Icons.image_outlined),
                            const SizedBox(width: 10),
                            _buildTabItem('KYC', Icons.verified_user_outlined),
                            const SizedBox(width: 10),
                            _buildTabItem(
                              'Profile Setup',
                              Icons.person_outline_rounded,
                            ),
                            const SizedBox(width: 10),
                            _buildTabItem('Gifts', Icons.card_giftcard_rounded),
                            const SizedBox(width: 10),
                            _buildTabItem('Logout', Icons.logout_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // 4. Main Body Content Switcher
                    Obx(() {
                      switch (controller.selectedTab.value) {
                        case 'Dashboard':
                          return _buildDashboardContent();
                        default:
                          return _buildDashboardContent();
                      }
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(String tabName, IconData icon) {
    final isSelected = controller.selectedTab.value == tabName;
    return GestureDetector(
      onTap: () => controller.changeTab(tabName),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFFF58D6), Color(0xFF8D32F0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : const Color(0xFF17132F),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.white10,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFF58D6).withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.white60,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              tabName,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dashboard Tab Content (Overview, Stats, KYC Banner, Tools)
  Widget _buildDashboardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Welcome Header
        Obx(
          () => RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 28, fontFamily: 'Roboto'),
              children: [
                const TextSpan(
                  text: 'Hi, ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                TextSpan(
                  text: '${controller.creatorName.value} ',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const TextSpan(text: '👋', style: TextStyle(fontSize: 26)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "Here's how you're doing today",
          style: TextStyle(color: Colors.white60, fontSize: 15),
        ),
        const SizedBox(height: 20),

        Obx(() {
          final call = controller.incomingCall.value;
          if (call == null) return const SizedBox.shrink();

          final callId = call['call_id']?.toString() ?? '';
          final isVideo = controller.incomingCallType.value == 'video';
          final customerPhoto = (call['customer_profile_photo'] ?? '')
              .toString()
              .trim();
          final customerName = controller.incomingCallCustomerName(call);
          final isResponding = controller.respondingCallId.value.isNotEmpty;
          final isAccepting =
              isResponding &&
              controller.respondingCallId.value == callId &&
              controller.respondingCallAction.value == 'accept';
          final isRejecting =
              isResponding &&
              controller.respondingCallId.value == callId &&
              controller.respondingCallAction.value == 'reject';

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isVideo
                  ? const Color(0xFF12232B)
                  : const Color(0xFF211637),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isVideo
                    ? const Color(0xFF25D366)
                    : const Color(0xFFFF58D6),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      (isVideo
                              ? const Color(0xFF25D366)
                              : const Color(0xFFFF58D6))
                          .withOpacity(0.2),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: isVideo
                          ? const Color(0xFF1F3842)
                          : const Color(0xFF38224D),
                      backgroundImage: customerPhoto.isNotEmpty
                          ? NetworkImage(customerPhoto)
                          : null,
                      child: customerPhoto.isEmpty
                          ? Icon(
                              isVideo ? Icons.videocam_rounded : Icons.call,
                              color: isVideo
                                  ? const Color(0xFF25D366)
                                  : const Color(0xFFFF58D6),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName.isEmpty ? 'Customer' : customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                isVideo
                                    ? Icons.videocam_rounded
                                    : Icons.call_rounded,
                                size: 14,
                                color: isVideo
                                    ? const Color(0xFF25D366)
                                    : const Color(0xFFFF58D6),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isVideo
                                    ? 'Incoming video call'
                                    : 'Incoming voice call',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.graphic_eq,
                      color: isVideo
                          ? const Color(0xFF25D366)
                          : const Color(0xFFFF58D6),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isResponding
                            ? null
                            : controller.rejectIncomingCall,
                        icon: isRejecting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.call_end_rounded),
                        label: const Text('Decline'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF3B30),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isResponding
                            ? null
                            : controller.acceptIncomingCall,
                        icon: isAccepting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                isVideo
                                    ? Icons.videocam_rounded
                                    : Icons.call_rounded,
                              ),
                        label: const Text('Accept'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),

        // Complete KYC warning block
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF17132F),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x33FFB300), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFFFB300),
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Complete your KYC',
                      style: TextStyle(
                        color: Color(0xFFFFB300),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "You can't receive payouts until verified.",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => controller.navigateToTool('/kyc-verify'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB300),
                  foregroundColor: const Color(0xFF0F0B21),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Verify',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Obx(
          () => Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      label: 'Total earnings',
                      value: controller.totalEarnings.value,
                      icon: Icons.trending_up_rounded,
                      iconColor: const Color(0xFF00C853),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatCard(
                      label: 'Followers',
                      value: controller.followersCount.value,
                      icon: Icons.people_outline_rounded,
                      iconColor: const Color(0xFFFF58D6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      label: 'Calls',
                      value: controller.callsCount.value,
                      icon: Icons.phone_outlined,
                      iconColor: const Color(0xFF8D32F0),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatCard(
                      label: 'Available payout',
                      value: controller.availablePayout.value,
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: const Color(0xFFFFD600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SizedBox(height: 28),

        // Creator Tools Section
        const Text(
          'Creator Tools',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _buildToolTile(
              title: 'Earnings',
              subtitle: 'View analytics',
              icon: Icons.bar_chart_rounded,
              color: const Color(0xFF00C853),
              routeName: '/creator-earnings',
            ),
            _buildToolTile(
              title: 'Pricing',
              subtitle: 'Set call rates',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xFFFFD600),
              routeName: '/creator-pricing',
            ),
            _buildToolTile(
              title: 'Gallery',
              subtitle: 'Photos & videos',
              icon: Icons.image_outlined,
              color: const Color(0xFFFF58D6),
              routeName: '/creator-gallery',
            ),
            _buildToolTile(
              title: 'Gifts',
              subtitle: 'Gifts received',
              icon: Icons.card_giftcard_rounded,
              color: const Color(0xFF8D32F0),
              routeName: '/gifts-received',
            ),
            _buildToolTile(
              title: 'Profile Setup',
              subtitle: 'Edit details',
              icon: Icons.person_outline_rounded,
              color: const Color(0xFF00B0FF),
              routeName: '/profile-setup',
            ),
            _buildToolTile(
              title: 'KYC Verify',
              subtitle: 'Identity status',
              icon: Icons.verified_user_outlined,
              color: const Color(0xFFFF9100),
              routeName: '/kyc-verify',
            ),
          ],
        ),
        const SizedBox(height: 28),

        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildToolTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String routeName,
  }) {
    return GestureDetector(
      onTap: () => controller.navigateToTool(routeName),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF17132F),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF17132F),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
