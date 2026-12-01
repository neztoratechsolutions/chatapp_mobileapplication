import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/widgets/app_brand.dart';
import '../creators/creator_details_view.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF58D6);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showSecondaryActions = screenWidth >= 430;

    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF58D6),
          backgroundColor: const Color(0xFF17132F),
          onRefresh: () => controller.refreshAll(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: [
              // 1. App Bar Header
              Row(
                children: [
                  AppBrand(
                    logoSize: 38,
                    maxNameWidth:
                        (screenWidth * 0.34).clamp(90.0, 155.0).toDouble(),
                    nameStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 19,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Spacer(),
                  if (showSecondaryActions) ...[
                    IconButton(
                      onPressed: () => Get.toNamed('/search'),
                      icon: const Icon(Icons.search_rounded, color: Colors.white70, size: 22),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      onPressed: () => Get.toNamed('/rewards'),
                      icon: const Icon(Icons.card_giftcard_rounded, color: Colors.white70, size: 22),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                  IconButton(
                    onPressed: () => Get.toNamed('/notifications'),
                    icon: const Icon(Icons.notifications_none_rounded, color: Colors.white70, size: 22),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => Get.toNamed('/wallet'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFB800), Color(0xFFFF8A00)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9E0B).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.monetization_on_rounded, size: 16, color: Colors.white),
                          const SizedBox(width: 5),
                          Obx(
                            () => Text(
                              controller.walletBalance.value?.toString() ?? '—',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. Customer Online / Offline Status Toggle Card
              Obx(() {
                final status = controller.isOnline.value;
                final isOnline = status == true;
                final statusKnown = status != null;
                final isUpdating = controller.isUpdatingStatus.value;

                return GestureDetector(
                  onTap: isUpdating || !statusKnown
                      ? null
                      : controller.toggleOnlineStatus,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isOnline ? const Color(0xFF0C2417) : const Color(0xFF1B1632),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isOnline ? const Color(0xFF00E676).withOpacity(0.4) : Colors.white12,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isOnline
                              ? const Color(0xFF00E676).withOpacity(0.15)
                              : Colors.black.withOpacity(0.2),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Status beacon icon
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            if (isOnline)
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.8, end: 1.4),
                                duration: const Duration(milliseconds: 1200),
                                curve: Curves.easeInOut,
                                builder: (context, scale, child) {
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFF00E676).withOpacity(0.2),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isOnline
                                    ? const Color(0xFF00E676).withOpacity(0.2)
                                    : Colors.white10,
                              ),
                              child: isUpdating
                                  ? const Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFFF58D6),
                                        ),
                                      ),
                                    )
                                  : Icon(
                                      Icons.power_settings_new_rounded,
                                      color: isOnline ? const Color(0xFF00E676) : Colors.white38,
                                      size: 20,
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        // Text Description
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    !statusKnown
                                        ? 'Availability unavailable'
                                        : isOnline
                                        ? 'You are Online'
                                        : 'You are Offline',
                                    style: TextStyle(
                                      color: isOnline ? Colors.white : Colors.white70,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isOnline
                                          ? const Color(0xFF00E676).withOpacity(0.2)
                                          : Colors.white10,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      !statusKnown
                                          ? 'UNKNOWN'
                                          : isOnline
                                          ? 'ACTIVE'
                                          : 'IDLE',
                                      style: TextStyle(
                                        color: isOnline ? const Color(0xFF00E676) : Colors.white38,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                !statusKnown
                                    ? 'Your availability status is unavailable.'
                                    : isOnline
                                    ? 'Visible to creators · ready for incoming chats & calls'
                                    : 'Hidden from discovery · tap to go online',
                                style: TextStyle(
                                  color: isOnline ? Colors.white60 : Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Animated Toggle Switch
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 52,
                          height: 30,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: isOnline ? const Color(0xFF00E676) : Colors.white12,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: AnimatedAlign(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            alignment: isOnline ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),

              // 3. Hero Promo Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF331650), Color(0xFF160E2E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF58D6).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome, color: Color(0xFFFF58D6), size: 14),
                              SizedBox(width: 5),
                              Text(
                                "TODAY'S PICK",
                                style: TextStyle(
                                  color: Color(0xFFFF58D6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.people_alt_outlined, color: Colors.white54, size: 16),
                        const SizedBox(width: 4),
                        Obx(() {
                          final count = controller.onlineCreators.length;
                          return Text(
                            '$count live',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Connect with creators',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Text(
                      'live right now',
                      style: TextStyle(
                        color: Color(0xFFFF58D6),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Connect with creators through chat and voice.',
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Get.toNamed('/search'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        elevation: 4,
                        shadowColor: accent.withOpacity(0.5),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Browse all creators',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 4. Online Now Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fiber_manual_record_rounded, color: Color(0xFF00E676), size: 16),
                      const SizedBox(width: 8),
                      const Text(
                        'Online now',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Obx(() {
                        final count = controller.onlineCreators.length;
                        if (count == 0) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E676).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFFFF58D6), size: 20),
                    tooltip: 'Refresh Online Creators',
                    onPressed: () => controller.fetchOnlineCreators(),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Horizontal Online Creators List
              SizedBox(
                height: 108,
                child: Obx(() {
                  final isLoading = controller.isOnlineLoading.value;
                  final list = controller.onlineCreators;
                  final count = list.length;

                  if (isLoading && count == 0) {
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 5,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (_, __) => Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1E1738),
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF58D6)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 50,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (count == 0) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17132F),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.person_off_rounded, color: Colors.white54, size: 22),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'No creators online right now',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Pull to refresh or check back shortly',
                                  style: TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.replay_rounded, color: Color(0xFFFF58D6)),
                            onPressed: () => controller.fetchOnlineCreators(),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: count,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (ctx, i) {
                      final creator = list[i];
                      final name = creator['name'] ?? 'Creator';
                      final photo = creator['image'] ?? '';
                      final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';

                      return GestureDetector(
                        onTap: () => Get.to(() => CreatorDetailsView(creator: creator)),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
                                    ),
                                  ),
                                  child: photo.isNotEmpty && (photo.startsWith('http://') || photo.startsWith('https://'))
                                      ? CircleAvatar(
                                          radius: 30,
                                          backgroundColor: const Color(0xFF17132F),
                                          backgroundImage: NetworkImage(photo),
                                          onBackgroundImageError: (_, __) {},
                                        )
                                      : CircleAvatar(
                                          radius: 30,
                                          backgroundColor: const Color(0xFF17132F),
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                ),
                                Positioned(
                                  bottom: 2,
                                  right: 2,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF00E676),
                                      border: Border.all(color: const Color(0xFF0F0B21), width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 68,
                              child: Text(
                                name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }),
              ),
              const SizedBox(height: 24),

              // 5. Trending Creators Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF3366), Color(0xFFFF9900)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.local_fire_department, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Trending Creators',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed('/search'),
                    child: const Text('See all', style: TextStyle(color: Color(0xFFFF58D6))),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 6. Interactive Filter Chips (Fixed Obx reactivity)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Obx(() {
                  final selected = controller.selectedFilter.value;
                  final options = controller.filterOptions;

                  return Row(
                    children: options.map((option) {
                      final isSelected = selected == option;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => controller.setFilter(option),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? const LinearGradient(
                                      colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
                                    )
                                  : null,
                              color: isSelected ? null : const Color(0xFF17132F),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isSelected ? Colors.transparent : Colors.white12,
                              ),
                            ),
                            child: Text(
                              option,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white70,
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // 7. Trending Creators Cards Carousel (From GET /users/filter?role=creator&state_id=3&is_online=true)
              SizedBox(
                height: 330,
                child: Obx(() {
                  final isLoading = controller.isTrendingLoading.value;
                  final list = controller.trendingCreators;
                  final count = list.length;

                  if (isLoading && count == 0) {
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 3,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (_, __) => Container(
                        width: 250,
                        decoration: BoxDecoration(
                          color: const Color(0xFF17132F),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(color: Color(0xFFFF58D6)),
                        ),
                      ),
                    );
                  }

                  if (count == 0) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17132F),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.people_outline, color: Colors.white54, size: 36),
                          const SizedBox(height: 10),
                          const Text(
                            'No creators found for this filter',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Try selecting "All" or pull down to refresh',
                            style: TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => controller.fetchTrendingCreators(),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Refresh'),
                            style: ElevatedButton.styleFrom(backgroundColor: accent),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: count,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (_, i) {
                      final t = list[i];
                      return _buildTrendingCard(t, i);
                    },
                  );
                }),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  /// Modern animated card for trending creator
  Widget _buildTrendingCard(Map<String, String> t, int index) {
    final photo = t['image'] ?? '';
    final name = t['name'] ?? 'Creator';
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';

    return Container(
      width: 250,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Background Image / Fallback Avatar
            Positioned.fill(
              child: photo.isNotEmpty && (photo.startsWith('http://') || photo.startsWith('https://'))
                  ? Image.network(
                      photo,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildPlaceholderBackground(initial),
                    )
                  : _buildPlaceholderBackground(initial),
            ),

            // Multi-stop Vignette Gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.2),
                      Colors.transparent,
                      Colors.black.withOpacity(0.75),
                      Colors.black.withOpacity(0.95),
                    ],
                    stops: const [0.0, 0.35, 0.7, 1.0],
                  ),
                ),
              ),
            ),

            // Top Badges Row (Hot Rank + Rating)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF3366), Color(0xFFFF9900)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF3366).withOpacity(0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.whatshot_rounded, color: Colors.white, size: 12),
                        const SizedBox(width: 3),
                        Text(
                          '#${index + 1} TRENDING',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if ((t['rating'] ?? '').isNotEmpty)
                    Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFFFD700), size: 14),
                        const SizedBox(width: 3),
                        Text(
                          t['rating'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Tag Pill in Middle
            if (t['tag'] != null && t['tag']!.isNotEmpty)
              Positioned(
                top: 50,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8D32F0).withOpacity(0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    t['tag']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            // Bottom Content
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Name & Verified Badge
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (t['is_verified'] == 'true') ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, color: Color(0xFF00E676), size: 16),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),

                  // State & Language
                  Text(
                    [
                      t['state'],
                      t['language'],
                    ].where((value) => value != null && value.toString().isNotEmpty).join(' · '),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Pricing Chips
                  if ([
                    t['chat'],
                    t['voice'],
                    t['video'],
                  ].any((value) => value != null && value.toString().isNotEmpty)) ...[
                    Row(
                      children: [
                        if ((t['chat'] ?? '').toString().isNotEmpty)
                          _buildMiniRate(Icons.chat_bubble_rounded, t['chat'].toString()),
                        if ((t['voice'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _buildMiniRate(Icons.call_rounded, t['voice'].toString()),
                        ],
                        if ((t['video'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _buildMiniRate(Icons.videocam_rounded, t['video'].toString()),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Action Connect Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Get.to(() => CreatorDetailsView(creator: t)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF58D6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_rounded, size: 15),
                          SizedBox(width: 6),
                          Text(
                            'Connect Now',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildPlaceholderBackground(String initial) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2E124D), Color(0xFF160E2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white24,
            fontSize: 72,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Helper mini badge for call rates
  Widget _buildMiniRate(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 11),
          const SizedBox(width: 3),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
