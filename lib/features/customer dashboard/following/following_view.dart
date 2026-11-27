import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'following_controller.dart';
import '../../creator_dashboard/creators/creator_details_view.dart';

class FollowingView extends GetView<FollowingController> {
  const FollowingView({super.key});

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
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Row(
                children: [
                  // Back Arrow Button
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
                          'Following',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Obx(
                          () => Text(
                            '${controller.followingList.length} creators followed',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Refresh Button
                  GestureDetector(
                    onTap: controller.fetchFollowingList,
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
                          Icons.refresh_rounded,
                          color: Color(0xFFFF58D6),
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFFFF58D6),
                backgroundColor: const Color(0xFF1E193C),
                onRefresh: controller.fetchFollowingList,
                child: Obx(() {
                  if (controller.isLoading.value &&
                      controller.followingList.isEmpty) {
                    return SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: const Center(
                        child: CircularProgressIndicator(color: accentColor),
                      ),
                    );
                  }

                  final list = controller.followingList;

                  if (list.isEmpty) {
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.65,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFF17132F),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.05),
                                ),
                              ),
                              child: const Icon(
                                Icons.person_add_disabled_outlined,
                                color: Colors.white30,
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Not following anyone yet',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Explore creators on Home or Search and follow them to see them here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: () => Get.toNamed('/home'),
                              icon: const Icon(Icons.explore_rounded, size: 18),
                              label: const Text('Discover Creators'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final c = list[index];
                      return _buildFollowCard(context, c);
                    },
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Modern Creator Card in Following List
  Widget _buildFollowCard(BuildContext context, Map<String, dynamic> c) {
    final photo = (c['image'] ?? c['profile_photo'] ?? '').toString();
    final name = (c['name'] ?? c['display_name'] ?? 'Creator').toString();
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';
    final state = (c['state'] ?? '').toString().trim();
    final rating = (c['rating'] ?? '').toString().trim();
    final isOnline = c['online'] == true;
    final chatPrice = (c['chat'] ?? '').toString().trim();

    final creatorMap = c.map((key, val) => MapEntry(key, val.toString()));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF17132F),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar with Online Badge
          GestureDetector(
            onTap: () => Get.to(
              () => CreatorDetailsView(
                creator: creatorMap,
                userId: c['id'] ?? c['creator_id'],
              ),
            ),
            child: Stack(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
                    ),
                  ),
                  padding: const EdgeInsets.all(2.5),
                  child: ClipOval(
                    child:
                        photo.isNotEmpty &&
                            (photo.startsWith('http://') ||
                                photo.startsWith('https://'))
                        ? Image.network(
                            photo,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _buildAvatarFallback(initial),
                          )
                        : _buildAvatarFallback(initial),
                  ),
                ),
                if (isOnline)
                  Positioned(
                    bottom: 2,
                    right: 2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF17132F),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Details (Name, Rating, State, Price)
          Expanded(
            child: GestureDetector(
              onTap: () => Get.to(
                () => CreatorDetailsView(
                  creator: creatorMap,
                  userId: c['id'] ?? c['creator_id'],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (rating.isNotEmpty || state.isNotEmpty)
                    Row(
                      children: [
                        if (rating.isNotEmpty) ...[
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFD700),
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            rating,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                        if (rating.isNotEmpty && state.isNotEmpty)
                          const Text(
                            ' · ',
                            style: TextStyle(color: Colors.white38),
                          ),
                        if (state.isNotEmpty)
                          Flexible(
                            child: Text(
                              state,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  if (chatPrice.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      chatPrice,
                      style: const TextStyle(
                        color: Color(0xFFFF58D6),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Actions Column (View Profile & Following Tag)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Following badge button
              GestureDetector(
                onTap: () => _confirmUnfollow(context, c),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF261D3F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFF58D6).withOpacity(0.5),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        color: Color(0xFFFF58D6),
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Following',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => Get.to(
                      () => CreatorDetailsView(
                        creator: creatorMap,
                        userId: c['id'] ?? c['creator_id'],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'View',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Delete follow record',
                    onPressed: () => _confirmDelete(context, c),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 19,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmUnfollow(BuildContext context, Map<String, dynamic> c) {
    final name = c['name'] ?? 'Creator';
    Get.defaultDialog(
      title: 'Unfollow $name?',
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      middleText: 'Are you sure you want to unfollow $name?',
      middleTextStyle: const TextStyle(color: Colors.white70, fontSize: 14),
      backgroundColor: const Color(0xFF1E1738),
      radius: 20,
      textCancel: 'Cancel',
      cancelTextColor: Colors.white70,
      textConfirm: 'Unfollow',
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        Get.back();
        controller.unfollowCreator(c);
      },
    );
  }

  void _confirmDelete(BuildContext context, Map<String, dynamic> c) {
    final name = c['name'] ?? 'Creator';
    Get.defaultDialog(
      title: 'Delete follow record?',
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      middleText:
          'Are you sure you want to permanently delete the follow record for $name?',
      middleTextStyle: const TextStyle(color: Colors.white70, fontSize: 14),
      backgroundColor: const Color(0xFF1E1738),
      radius: 20,
      textCancel: 'Cancel',
      cancelTextColor: Colors.white70,
      textConfirm: 'Delete',
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        Get.back();
        controller.deleteFollow(c);
      },
    );
  }

  Widget _buildAvatarFallback(String initial) {
    return Container(
      color: const Color(0xFF2E124D),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
