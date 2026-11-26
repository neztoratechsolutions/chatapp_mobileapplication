import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';
import '../../customer dashboard/favorites/favorites_controller.dart';

class CreatorDetailsView extends StatefulWidget {
  final Map<String, String>? creator;
  final dynamic userId;

  const CreatorDetailsView({
    super.key,
    this.creator,
    this.userId,
  });

  @override
  State<CreatorDetailsView> createState() => _CreatorDetailsViewState();
}

class _CreatorDetailsViewState extends State<CreatorDetailsView> {
  final GetConnect _connect = GetConnect();

  bool isLoading = true;
  String? errorMessage;

  // Creator profile details
  int id = 0;
  String name = 'Creator';
  String email = '';
  String phone = '';
  String bio = '';
  String stateName = 'India';
  String gender = '';
  String profilePhoto = '';
  bool isOnline = false;
  bool isVerified = false;
  int followersCount = 0;
  int followingCount = 0;
  bool isFollowing = false;
  bool isFollowLoading = false;
  double averageRating = 0;
  int totalReviews = 0;
  String referralCode = '';

  // Pricing
  int chatAmount = 100;
  int voiceCallAmount = 200;
  int videoCallAmount = 500;

  // Gallery images
  List<String> galleryImages = [];

  @override
  void initState() {
    super.initState();
    _connect.timeout = const Duration(seconds: 20);
    _populateInitialData();
    _fetchFullUserDetails();
    _fetchFollowStatus();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _fetchFullUserDetails(),
      _fetchFollowStatus(),
    ]);
  }

  /// Populate with data already available from arguments/card so screen has zero flicker
  void _populateInitialData() {
    if (widget.creator != null) {
      final c = widget.creator!;
      id = int.tryParse(c['id'] ?? c['user_id'] ?? '') ?? 0;
      name = c['name'] ?? c['display_name'] ?? 'Creator';
      profilePhoto = c['image'] ?? c['profile_photo'] ?? '';
      stateName = c['state'] ?? 'India';
      bio = c['bio'] ?? '';
      isOnline = c['online'] == 'true' || c['is_online'] == 'true';
      if (c['is_following'] == 'true' || c['is_following'] == '1') {
        isFollowing = true;
      }

      // Parse rates if passed
      final rawChat = c['chat'] ?? '100';
      final cleanChat = rawChat.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanChat.isNotEmpty) chatAmount = int.tryParse(cleanChat) ?? 100;

      final rawVoice = c['voice'] ?? '200';
      final cleanVoice = rawVoice.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanVoice.isNotEmpty) voiceCallAmount = int.tryParse(cleanVoice) ?? 200;

      final rawVideo = c['video'] ?? '500';
      final cleanVideo = rawVideo.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanVideo.isNotEmpty) videoCallAmount = int.tryParse(cleanVideo) ?? 500;

      final rawRating = c['rating'] ?? '0';
      averageRating = double.tryParse(rawRating) ?? 0;
    }

    if (widget.userId != null) {
      id = int.tryParse(widget.userId.toString()) ?? id;
    }
  }

  /// Helper to convert relative image paths (e.g. "uploads/xyz.jpg") to full URLs
  String _buildFullImageUrl(String? path) {
    if (path == null) return '';
    final p = path.trim();
    if (p.isEmpty) return '';
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    final cleanBase = BaseUrl.baseUrl.endsWith('/')
        ? BaseUrl.baseUrl
        : '${BaseUrl.baseUrl}/';
    final cleanPath = p.startsWith('/') ? p.substring(1) : p;
    return '$cleanBase$cleanPath';
  }

  /// Fetch full user details from GET /users/{user_id}
  Future<void> _fetchFullUserDetails() async {
    final targetUserId = id > 0 ? id : (widget.userId != null ? int.tryParse(widget.userId.toString()) ?? 0 : 0);
    if (targetUserId <= 0) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final url = ApiEndpoints.userProfileUrl(targetUserId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[CREATOR_DETAILS] Fetching User ID: $targetUserId');
      print('[CREATOR_DETAILS] Request URL: $url');

      Response response = await _connect.get(url, headers: headers);
      print('[CREATOR_DETAILS] Response Status: ${response.statusCode}');
      print('[CREATOR_DETAILS] Response Body: ${response.body}');

      // Retry with trailing slash if needed
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final queryIndex = url.indexOf('?');
        final base = queryIndex != -1 ? url.substring(0, queryIndex) : url;
        final query = queryIndex != -1 ? url.substring(queryIndex) : '';
        final slashUrl = base.endsWith('/') ? url : '$base/$query';
        final retryRes = await _connect.get(slashUrl, headers: headers);
        if (retryRes.statusCode == 200) {
          response = retryRes;
        }
      }

      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        Map<String, dynamic> data = {};
        if (response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['data'] != null && resMap['data'] is Map) {
            data = Map<String, dynamic>.from(resMap['data']);
          } else {
            data = Map<String, dynamic>.from(resMap);
          }
        }

        if (mounted) {
          setState(() {
            id = int.tryParse(data['id']?.toString() ?? '') ?? targetUserId;
            name = (data['display_name'] ?? data['name'] ?? name).toString().trim();
            email = (data['email'] ?? '').toString();
            phone = (data['phone'] ?? '').toString();
            bio = (data['bio'] ?? '').toString();
            referralCode = (data['referral_code'] ?? '').toString();
            gender = (data['gender'] ?? '').toString();
            isOnline = data['is_online'] == true;
            isVerified = data['is_verified'] == true;
            followersCount = int.tryParse(data['followers_count']?.toString() ?? '') ?? 0;
            followingCount = int.tryParse(data['following_count']?.toString() ?? '') ?? 0;
            if (data['is_following'] != null) {
              isFollowing = data['is_following'] == true ||
                  data['is_following'] == 1 ||
                  data['is_following'].toString().toLowerCase() == 'true' ||
                  data['is_following'].toString().toLowerCase() == 'following';
            }

            // State
            if (data['state'] != null && data['state'] is Map) {
              stateName = (data['state']['name'] ?? stateName).toString();
            } else if (data['state_name'] != null) {
              stateName = data['state_name'].toString();
            }

            // Profile photo
            final rawPhoto = (data['profile_photo'] ?? '').toString().trim();
            if (rawPhoto.isNotEmpty) {
              profilePhoto = _buildFullImageUrl(rawPhoto);
            }

            // Reviews
            if (data['reviews'] != null && data['reviews'] is Map) {
              final r = data['reviews'] as Map;
              averageRating = double.tryParse(r['average_rating']?.toString() ?? '') ?? 0;
              totalReviews = int.tryParse(r['total_reviews']?.toString() ?? '') ?? 0;
            }

            // Pricing
            if (data['pricing'] != null && data['pricing'] is Map) {
              final p = data['pricing'] as Map;
              chatAmount = int.tryParse(p['chat_amount']?.toString() ?? '') ?? chatAmount;
              voiceCallAmount = int.tryParse(p['voice_call_amount']?.toString() ?? '') ?? voiceCallAmount;
              videoCallAmount = int.tryParse(p['video_call_amount']?.toString() ?? '') ?? videoCallAmount;
            }

            // Gallery
            final List<String> loadedGallery = [];
            if (data['gallery'] != null && data['gallery'] is List) {
              for (final g in data['gallery']) {
                if (g is Map && g['photo'] != null) {
                  final gPhoto = _buildFullImageUrl(g['photo'].toString());
                  if (gPhoto.isNotEmpty && !loadedGallery.contains(gPhoto)) {
                    loadedGallery.add(gPhoto);
                  }
                }
              }
            }
            galleryImages = loadedGallery;

            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
            errorMessage = 'Could not load fresh details';
          });
        }
      }
    } catch (e) {
      print('[CREATOR_DETAILS] Error: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
  }

  /// Fetch follow status from GET /follow-details/status?follower_id=X&following_id=Y
  Future<void> _fetchFollowStatus() async {
    final targetFollowingId = id > 0
        ? id
        : (widget.userId != null ? int.tryParse(widget.userId.toString()) ?? 0 : 0);
    if (targetFollowingId <= 0) return;

    int currentFollowerId = await SessionService.getUserId();
    if (currentFollowerId <= 0) {
      currentFollowerId = SessionService.cachedUserId;
    }
    if (currentFollowerId <= 0) return;

    try {
      final url = ApiEndpoints.followStatusUrl(
        followerId: currentFollowerId,
        followingId: targetFollowingId,
      );
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[FOLLOW STATUS API] Request URL: $url');

      Response response = await _connect.get(url, headers: headers);

      print('[FOLLOW STATUS API] Response Status: ${response.statusCode}');
      print('[FOLLOW STATUS API] Response Body: ${response.body}');
      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        bool following = false;
        final resBody = response.body;

        if (resBody is Map) {
          final statusStr = (resBody['follow_status'] ??
                  resBody['status'] ??
                  resBody['data']?['follow_status'] ??
                  resBody['data']?['status'] ??
                  '')
              .toString()
              .toLowerCase()
              .trim();

          final isFollowingBool = resBody['is_following'] ??
              resBody['following'] ??
              resBody['data']?['is_following'];

          if (isFollowingBool == true ||
              statusStr == 'following' ||
              statusStr == 'followed' ||
              statusStr == 'active') {
            following = true;
          } else if (isFollowingBool == false ||
              statusStr == 'not_following' ||
              statusStr == 'unfollowed' ||
              statusStr == 'none') {
            following = false;
          }
        } else if (resBody is bool) {
          following = resBody;
        } else if (resBody is String) {
          final s = resBody.toLowerCase().trim();
          following = s == 'following' || s == 'true';
        }

        if (mounted) {
          setState(() {
            isFollowing = following;
          });
        }
      }
    } catch (e) {
      print('[FOLLOW STATUS API] Error: $e');
    }
  }

  /// Follow creator via POST /follow-details/
  Future<void> _handleFollow() async {
    final targetFollowingId = id > 0
        ? id
        : (widget.userId != null ? int.tryParse(widget.userId.toString()) ?? 0 : 0);

    if (targetFollowingId <= 0) {
      Get.snackbar(
        'Error',
        'Creator ID not found',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    int currentFollowerId = await SessionService.getUserId();
    if (currentFollowerId <= 0) {
      currentFollowerId = SessionService.cachedUserId;
    }

    if (currentFollowerId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please login to follow creators',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    if (currentFollowerId == targetFollowingId) {
      Get.snackbar(
        'Notice',
        'You cannot follow yourself',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isFollowLoading = true);

    try {
      final url = ApiEndpoints.followDetailsUrl;
      final body = {
        'following_id': targetFollowingId,
        'follower_id': currentFollowerId,
        'follow_status': 'following',
      };

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[FOLLOW API] Endpoint: $url');
      print('[FOLLOW API] Request Payload: $body');

      Response response = await _connect.post(url, body, headers: headers);

      // Retry without trailing slash if 404, 301, 307
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final altUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : '$url/';
        print('[FOLLOW API] Retrying with URL: $altUrl');
        final retryRes = await _connect.post(altUrl, body, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      print('[FOLLOW API] Response Status Code: ${response.statusCode}');
      print('[FOLLOW API] Response Body: ${response.body}');
      print('========================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          setState(() {
            isFollowing = true;
            followersCount += 1;
          });
        }
        Get.snackbar(
          'Success',
          'You are now following $name',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );

        // Fetch follow status from GET API to ensure accuracy
        await _fetchFollowStatus();
      } else {
        String msg = 'Failed to follow $name';
        if (response.body is Map) {
          msg = response.body['message'] ?? response.body['detail'] ?? response.body['error'] ?? msg;
        }
        Get.snackbar(
          'Notice',
          msg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('[FOLLOW API] Error: $e');
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() => isFollowLoading = false);
      }
    }
  }

  /// Map representation for navigating to chat and call
  Map<String, String> get currentCreatorMap => {
        'id': id.toString(),
        'user_id': id.toString(),
        'name': name,
        'display_name': name,
        'image': profilePhoto,
        'profile_photo': profilePhoto,
        'state': stateName,
        'gender': gender,
        'bio': bio,
        'language': 'English',
        'rating': averageRating > 0 ? averageRating.toStringAsFixed(1) : 'New',
        'followers': followersCount.toString(),
        'chat': '₹$chatAmount/min',
        'voice': '₹$voiceCallAmount/min',
        'video': '₹$videoCallAmount/min',
        'online': isOnline ? 'true' : 'false',
      };

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF58D6);
    final favoritesController = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : Get.put(FavoritesController());

    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'C';

    return Scaffold(
      backgroundColor: const Color(0xFF120B28),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF58D6),
          backgroundColor: const Color(0xFF1F1834),
          onRefresh: _refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Navigation Bar
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Spacer(),
                    if (isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF58D6)),
                      ),
                    const SizedBox(width: 8),
                    if (favoritesController != null)
                      Obx(() {
                        final isFav = favoritesController.isFavorite(id.toString()) ||
                            favoritesController.isFavorite(name);
                        return IconButton(
                          onPressed: () => favoritesController.toggleFavorite(currentCreatorMap),
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.red : Colors.white70,
                          ),
                        );
                      })
                    else
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.favorite_border, color: Colors.white70),
                      ),
                    IconButton(
                      onPressed: () => Get.toNamed('/rewards'),
                      icon: const Icon(Icons.card_giftcard, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Hero Avatar Profile Photo
                Center(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8D32F0), Color(0xFFFF58D6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: profilePhoto.isNotEmpty &&
                                    (profilePhoto.startsWith('http://') || profilePhoto.startsWith('https://'))
                                ? Image.network(
                                    profilePhoto,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _buildInitialAvatar(initial),
                                  )
                                : _buildInitialAvatar(initial),
                          ),
                          // Online / Offline Indicator Beacon
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: isOnline ? const Color(0xFF00E676) : Colors.grey,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2.5),
                                boxShadow: isOnline
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF00E676).withOpacity(0.6),
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Name & Verified Badge
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.verified_rounded, color: Color(0xFF00E676), size: 24),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // State & Gender Tagline
                Center(
                  child: Text(
                    gender.isNotEmpty ? '$stateName · $gender' : stateName,
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                  ),
                ),
                const SizedBox(height: 18),

                // Ratings & Reviews Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFD700), size: 20),
                    const SizedBox(width: 6),
                    Text(
                      averageRating > 0 ? averageRating.toStringAsFixed(1) : 'New',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      totalReviews > 0 ? '$totalReviews reviews' : '$followersCount followers',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isOnline ? const Color(0xFF00E676).withOpacity(0.18) : Colors.white10,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          color: isOnline ? const Color(0xFF00E676) : Colors.white54,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Bio Card
                if (bio.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1834),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      bio,
                      style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Action Row (Follow & Quick Icons)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: isFollowLoading ? null : _handleFollow,
                        icon: isFollowLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                isFollowing ? Icons.check_circle_rounded : Icons.person_add_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                        label: Text(
                          isFollowing ? 'Following' : 'Follow',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFollowing ? const Color(0xFF2E2450) : accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (favoritesController != null)
                      Obx(() {
                        final isFav = favoritesController.isFavorite(id.toString()) ||
                            favoritesController.isFavorite(name);
                        return GestureDetector(
                          onTap: () => favoritesController.toggleFavorite(currentCreatorMap),
                          child: _buildCircleAction(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.red : Colors.white70,
                          ),
                        );
                      })
                    else
                      _buildCircleAction(Icons.favorite_border),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => Get.toNamed('/rewards'),
                      child: _buildCircleAction(Icons.card_giftcard),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Services & Pricing Cards (Chat, Voice, Video)
                const Text(
                  'Services & Rates',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _buildServiceCard(
                      Icons.chat_bubble_outline_rounded,
                      'Chat',
                      '₹$chatAmount/min',
                      onTap: () => Get.toNamed('/chat-detail', arguments: currentCreatorMap),
                    ),
                    const SizedBox(width: 10),
                    _buildServiceCard(
                      Icons.call_rounded,
                      'Voice',
                      '₹$voiceCallAmount/min',
                      onTap: () => Get.toNamed('/call', arguments: {'creator': currentCreatorMap, 'callType': 'voice'}),
                    ),
                    const SizedBox(width: 10),
                    _buildServiceCard(
                      Icons.videocam_rounded,
                      'Video',
                      '₹$videoCallAmount/min',
                      onTap: () => Get.toNamed('/call', arguments: {'creator': currentCreatorMap, 'callType': 'video'}),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Gallery Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Gallery (${galleryImages.length})',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (galleryImages.isNotEmpty)
                      const Text(
                        'Tap to expand',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                if (galleryImages.isNotEmpty)
                  SizedBox(
                    height: 120,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: galleryImages.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, idx) {
                        final imgUrl = galleryImages[idx];
                        return GestureDetector(
                          onTap: () => _showImagePreview(context, imgUrl),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image.network(
                                imgUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFF1F1834),
                                  child: const Icon(Icons.broken_image, color: Colors.white24),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1834),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.photo_library_outlined, color: Colors.white38, size: 32),
                        SizedBox(height: 8),
                        Text(
                          'No gallery photos uploaded yet',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(String initial) {
    return Container(
      color: const Color(0xFF2E124D),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCircleAction(IconData icon, {Color color = Colors.white70}) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF221838),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildServiceCard(IconData icon, String title, String rateText, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1834),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF58D6).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFFFF58D6), size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                rateText,
                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePreview(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
