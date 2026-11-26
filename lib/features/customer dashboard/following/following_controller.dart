import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class FollowingController extends GetxController {
  final isLoading = false.obs;
  final isActionLoading = false.obs;

  final followingList = <Map<String, dynamic>>[].obs;
  final followersCount = 0.obs;
  final followingCount = 0.obs;
  final followingName = ''.obs;
  final userId = 0.obs;

  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchFollowingList();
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

  /// Fetch follow details: GET /follow-details/user/{user_id}
  Future<void> fetchFollowingList() async {
    int currentId = await SessionService.getUserId();
    if (currentId <= 0) {
      currentId = SessionService.cachedUserId;
    }

    userId.value = currentId;

    if (currentId <= 0) {
      print('[USER FOLLOW DETAILS API] No valid user ID found in session');
      return;
    }

    try {
      isLoading.value = true;

      final url = ApiEndpoints.userFollowDetailsUrl(currentId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[USER FOLLOW DETAILS API] Request URL: $url');

      Response response = await _connect.get(url, headers: headers);

      // Retry with or without slash if 404, 301, 307
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final altUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : '$url/';
        print('[USER FOLLOW DETAILS API] Retrying with URL: $altUrl');
        final retryRes = await _connect.get(altUrl, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      print('[USER FOLLOW DETAILS API] Status Code: ${response.statusCode}');
      print('[USER FOLLOW DETAILS API] Response Body: ${response.body}');
      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        Map<String, dynamic> data = {};
        if (response.body is Map) {
          data = Map<String, dynamic>.from(response.body);
        }

        followersCount.value = int.tryParse(data['followers_count']?.toString() ?? '') ?? 0;
        followingCount.value = int.tryParse(data['following_count']?.toString() ?? '') ?? 0;
        followingName.value = (data['following_name'] ?? '').toString();

        List rawFollowing = [];
        if (data['following'] != null && data['following'] is List) {
          rawFollowing = data['following'] as List;
        }

        final List<Map<String, dynamic>> parsedList = [];
        for (final item in rawFollowing) {
          if (item is Map) {
            final cId = item['id'] ?? item['creator_id'] ?? item['user_id'] ?? 0;
            final cName = (item['display_name'] ?? item['name'] ?? item['creator_name'] ?? 'Creator').toString();
            final rawImage = (item['profile_photo'] ?? item['image'] ?? item['profile_image'] ?? '').toString();
            final fullImage = _buildFullImageUrl(rawImage);

            parsedList.add({
              'id': cId.toString(),
              'creator_id': cId.toString(),
              'user_id': cId.toString(),
              'name': cName,
              'display_name': cName,
              'image': fullImage,
              'profile_photo': fullImage,
              'state': (item['state'] ?? 'India').toString(),
              'rating': (item['rating'] ?? '4.9').toString(),
              'chat': item['chat']?.toString() ?? '₹100/m',
              'voice': item['voice']?.toString() ?? '₹200/m',
              'video': item['video']?.toString() ?? '₹500/m',
              'online': item['online'] == true || item['is_online'] == true,
            });
          }
        }

        followingList.assignAll(parsedList);

        // Enrich each creator's full details (photo, rates, state) in background
        for (int i = 0; i < parsedList.length; i++) {
          final cId = int.tryParse(parsedList[i]['id']?.toString() ?? '') ?? 0;
          if (cId > 0) {
            _enrichCreatorDetails(i, cId);
          }
        }
      }
    } catch (e) {
      print('[USER FOLLOW DETAILS API] Error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Enrich creator details from GET /users/{creator_id}
  Future<void> _enrichCreatorDetails(int index, int creatorId) async {
    try {
      if (creatorId <= 0) return;
      final url = ApiEndpoints.userProfileUrl(creatorId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final res = await _connect.get(url, headers: headers);
      if (res.statusCode == 200 && res.body != null) {
        Map data = {};
        if (res.body is Map) {
          if (res.body['data'] != null && res.body['data'] is Map) {
            data = res.body['data'];
          } else {
            data = res.body;
          }
        }
        if (data.isNotEmpty && index < followingList.length) {
          final current = Map<String, dynamic>.from(followingList[index]);
          if (data['display_name'] != null || data['name'] != null) {
            current['name'] = (data['display_name'] ?? data['name']).toString().trim();
            current['display_name'] = current['name'];
          }
          if (data['profile_photo'] != null && data['profile_photo'].toString().trim().isNotEmpty) {
            final p = _buildFullImageUrl(data['profile_photo'].toString());
            current['image'] = p;
            current['profile_photo'] = p;
          }
          if (data['state'] != null && data['state'] is Map) {
            current['state'] = data['state']['name']?.toString() ?? current['state'];
          } else if (data['state_name'] != null) {
            current['state'] = data['state_name'].toString();
          }
          if (data['reviews'] != null && data['reviews'] is Map) {
            final avg = data['reviews']['average_rating'];
            if (avg != null) {
              final d = double.tryParse(avg.toString()) ?? 0;
              current['rating'] = d > 0 ? d.toStringAsFixed(1) : 'New';
            }
          }
          if (data['pricing'] != null && data['pricing'] is Map) {
            final p = data['pricing'] as Map;
            if (p['chat_amount'] != null) current['chat'] = '₹${p['chat_amount']}/m';
            if (p['voice_call_amount'] != null) current['voice'] = '₹${p['voice_call_amount']}/m';
            if (p['video_call_amount'] != null) current['video'] = '₹${p['video_call_amount']}/m';
          }
          if (data['is_online'] != null) {
            current['online'] = data['is_online'] == true;
          }
          followingList[index] = current;
        }
      }
    } catch (_) {}
  }

  /// Unfollow creator via POST /follow-details/
  Future<void> unfollowCreator(Map<String, dynamic> creator) async {
    final creatorId = int.tryParse((creator['id'] ?? creator['creator_id'])?.toString() ?? '') ?? 0;
    if (creatorId <= 0) return;

    int currentUserId = await SessionService.getUserId();
    if (currentUserId <= 0) currentUserId = SessionService.cachedUserId;
    if (currentUserId <= 0) return;

    try {
      isActionLoading.value = true;
      final url = ApiEndpoints.followDetailsUrl;
      final body = {
        'following_id': creatorId,
        'follower_id': currentUserId,
        'follow_status': 'unfollowed',
      };

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[UNFOLLOW] Calling: $url with body: $body');
      final response = await _connect.post(url, body, headers: headers);
      print('[UNFOLLOW] Response Status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        followingList.removeWhere((c) => (c['id'] ?? c['creator_id'])?.toString() == creatorId.toString());
        if (followingCount.value > 0) followingCount.value--;
        Get.snackbar(
          'Unfollowed',
          'You unfollowed ${creator['name'] ?? 'Creator'}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1F1834),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('[UNFOLLOW] Error: $e');
    } finally {
      isActionLoading.value = false;
    }
  }
}
