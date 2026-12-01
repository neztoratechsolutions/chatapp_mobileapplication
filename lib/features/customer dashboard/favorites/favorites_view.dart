import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'favorites_controller.dart';
import '../creators/creator_details_view.dart';

class FavoritesView extends GetView<FavoritesController> {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    const accentColor = Color(0xFFFF58D6);
    const darkBg = Color(0xFF0F0B21);

    return Scaffold(
      backgroundColor: darkBg,
      body: SafeArea(
        child: Column(
          children: [
            // Neat, Modern Page Header with Back Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  // Back Arrow Button with matching dark container
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1738),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Page Title & Count Subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Favorites',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Obx(() => Text(
                          '${controller.favorites.length} creators saved',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        )),
                      ],
                    ),
                  ),

                  // Toggle View Mode (List vs Grid)
                  Obx(() => GestureDetector(
                    onTap: controller.toggleViewMode,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1738),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Center(
                        child: Icon(
                          controller.isGridView.value
                              ? Icons.view_agenda_rounded
                              : Icons.grid_view_rounded,
                          color: accentColor,
                          size: 20,
                        ),
                      ),
                    ),
                  )),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFFFF58D6),
                backgroundColor: const Color(0xFF1E193C),
                onRefresh: controller.fetchFavorites,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Trending UI Creators Cards
                      Obx(() {
                        if (controller.isLoading.value && controller.favorites.isEmpty) {
                          return SizedBox(
                            height: MediaQuery.of(context).size.height * 0.5,
                            child: const Center(
                              child: CircularProgressIndicator(color: Color(0xFFFF58D6)),
                            ),
                          );
                        }

                        final list = controller.favorites;

                        if (list.isEmpty) {
                          return SizedBox(
                            height: MediaQuery.of(context).size.height * 0.55,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF17132F),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                                    ),
                                    child: const Icon(
                                      Icons.favorite_border,
                                      color: Colors.white30,
                                      size: 36,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  const Text(
                                    'No favorites yet',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Creators you favorite will appear here.',
                                    style: TextStyle(
                                      color: Colors.white38,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: () => controller.fetchFavorites(),
                                    icon: const Icon(Icons.refresh, size: 16),
                                    label: const Text('Refresh'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: accentColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        // Grid View Mode
                        if (controller.isGridView.value) {
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: list.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.65,
                            ),
                            itemBuilder: (context, index) {
                              final c = list[index];
                              return _buildTrendingGridCard(context, c, index);
                            },
                          );
                        }

                        // Full Card View Mode (Exact Home Trending UI)
                        return ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 18),
                          itemBuilder: (context, index) {
                            final c = list[index];
                            return _buildTrendingFullCard(context, c, index);
                          },
                        );
                      }),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Full-width Trending Card layout matching Home View Trending UI
  Widget _buildTrendingFullCard(BuildContext context, Map<String, dynamic> c, int index) {
    final photo = (c['image'] ?? c['profile_photo'] ?? c['profile_image'] ?? '').toString();
    final name = (c['name'] ?? c['creator_name'] ?? c['display_name'] ?? 'Creator').toString();
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';
    final state = (c['state'] ?? '').toString();
    final language = (c['language'] ?? '').toString();
    final rating = (c['rating'] ?? '').toString();
    final isOnline = c['online'] == true || c['is_online'] == true;

    final creatorMap = c.map((key, val) => MapEntry(key, val.toString()));

    return Container(
      height: 350,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 8),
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
                      Colors.black.withOpacity(0.35),
                      Colors.transparent,
                      Colors.black.withOpacity(0.75),
                      Colors.black.withOpacity(0.95),
                    ],
                    stops: const [0.0, 0.35, 0.7, 1.0],
                  ),
                ),
              ),
            ),

            // Top Badges Row (Hot Rank + Rating + Red Heart Action)
            Positioned(
              top: 14,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Rank badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                        const Icon(Icons.whatshot_rounded, color: Colors.white, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          '#${index + 1} FAVORITE',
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

                  // Rating and Red Heart Button
                  Row(
                    children: [
                      if (rating.isNotEmpty)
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
                                rating,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 8),
                      // Red Heart Icon to toggle/remove favorite
                      GestureDetector(
                        onTap: () => controller.toggleFavorite(c),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Online Badge Tag
            if (isOnline)
              Positioned(
                top: 54,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.circle, color: Colors.white, size: 6),
                      SizedBox(width: 4),
                      Text(
                        'Online',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Bottom Content Section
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
                            fontSize: 19,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (c['is_verified'] == true) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, color: Color(0xFF00E676), size: 17),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),

                  // State & Language
                  if (state.isNotEmpty || language.isNotEmpty)
                    Text(
                      [state, language].where((value) => value.isNotEmpty).join(' · '),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  if (state.isNotEmpty || language.isNotEmpty)
                    const SizedBox(height: 8),

                  // Pricing Chips
                  if ([c['chat'], c['voice'], c['video']]
                      .any((value) => value != null && value.toString().isNotEmpty)) ...[
                    Row(
                      children: [
                        if ((c['chat'] ?? '').toString().isNotEmpty)
                          _buildMiniRate(Icons.chat_bubble_rounded, c['chat'].toString()),
                        if ((c['voice'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _buildMiniRate(Icons.call_rounded, c['voice'].toString()),
                        ],
                        if ((c['video'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _buildMiniRate(Icons.videocam_rounded, c['video'].toString()),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Action Connect Button
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton(
                      onPressed: () => Get.to(() => CreatorDetailsView(
                        creator: creatorMap,
                        userId: c['creator_id'] ?? c['id'] ?? c['user_id'],
                      )),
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

  /// Compact Trending Card for Grid View
  Widget _buildTrendingGridCard(BuildContext context, Map<String, dynamic> c, int index) {
    final photo = (c['image'] ?? c['profile_photo'] ?? c['profile_image'] ?? '').toString();
    final name = (c['name'] ?? c['creator_name'] ?? c['display_name'] ?? 'Creator').toString();
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';
    final state = (c['state'] ?? '').toString();
    final rating = (c['rating'] ?? '').toString();

    final creatorMap = c.map((key, val) => MapEntry(key, val.toString()));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: photo.isNotEmpty && (photo.startsWith('http://') || photo.startsWith('https://'))
                  ? Image.network(
                      photo,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildPlaceholderBackground(initial),
                    )
                  : _buildPlaceholderBackground(initial),
            ),

            // Vignette Gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.transparent,
                      Colors.black.withOpacity(0.85),
                      Colors.black.withOpacity(0.98),
                    ],
                    stops: const [0.0, 0.4, 0.75, 1.0],
                  ),
                ),
              ),
            ),

            // Top Row: Rating & Red Heart
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (rating.isNotEmpty)
                    Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFFFD700), size: 12),
                        const SizedBox(width: 2),
                        Text(
                          rating,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => controller.toggleFavorite(c),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.favorite, color: Colors.red, size: 14),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Content
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (c['is_verified'] == true) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded, color: Color(0xFF00E676), size: 14),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  if (state.isNotEmpty)
                    Text(
                      state,
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if ((c['chat'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      c['chat'].toString(),
                      style: const TextStyle(color: Color(0xFFFF58D6), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: () => Get.to(() => CreatorDetailsView(
                        creator: creatorMap,
                        userId: c['creator_id'] ?? c['id'] ?? c['user_id'],
                      )),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF58D6),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: const Text('View', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
