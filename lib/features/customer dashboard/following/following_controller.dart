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
      if (response.statusCode == 404 ||
          response.statusCode == 301 ||
          response.statusCode == 307) {
        final altUrl = url.endsWith('/')
            ? url.substring(0, url.length - 1)
            : '$url/';
        print('[USER FOLLOW DETAILS API] Retrying with URL: $altUrl');
        final retryRes = await _connect.get(altUrl, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      print('[USER FOLLOW DETAILS API] Response Code: ${response.statusCode}');
      print('[USER FOLLOW DETAILS API] Response Body: ${response.body}');
      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.body != null) {
        Map<String, dynamic> data = {};
        if (response.body is Map) {
          data = Map<String, dynamic>.from(response.body);
        }

        followersCount.value =
            int.tryParse(data['followers_count']?.toString() ?? '') ?? 0;
        followingCount.value =
            int.tryParse(data['following_count']?.toString() ?? '') ?? 0;
        followingName.value = (data['following_name'] ?? '').toString();

        List rawFollowing = [];
        if (data['following'] != null && data['following'] is List) {
          rawFollowing = data['following'] as List;
        }

        final followRecordIds = await _fetchFollowRecordIds(currentId);
        final List<Map<String, dynamic>> parsedList = [];
        for (final item in rawFollowing) {
          if (item is Map) {
            final nestedCreator = item['following'] is Map
                ? item['following'] as Map
                : null;
            final nestedFollow = item['follow_detail'] is Map
                ? item['follow_detail'] as Map
                : item['follow'] is Map
                ? item['follow'] as Map
                : null;
            final cId =
                item['following_id'] ??
                item['creator_id'] ??
                item['user_id'] ??
                nestedCreator?['id'] ??
                item['id'] ??
                0;
            final followId =
                item['follow_id'] ??
                item['follow_detail_id'] ??
                item['follow_details_id'] ??
                item['follow_record_id'] ??
                item['relationship_id'] ??
                nestedFollow?['follow_id'] ??
                nestedFollow?['id'] ??
                ((item['following_id'] != null ||
                        item['follower_id'] != null ||
                        item['creator_id'] != null ||
                        item['user_id'] != null ||
                        nestedCreator != null)
                    ? item['id']
                    : null) ??
                followRecordIds[cId.toString()];
            final cName =
                (item['display_name'] ??
                        item['name'] ??
                        item['creator_name'] ??
                        nestedCreator?['display_name'] ??
                        nestedCreator?['name'] ??
                        'Creator')
                    .toString();
            final rawImage =
                (item['profile_photo'] ??
                        item['image'] ??
                        item['profile_image'] ??
                        nestedCreator?['profile_photo'] ??
                        '')
                    .toString();
            final fullImage = _buildFullImageUrl(rawImage);
            final rawState =
                item['state'] ??
                item['state_name'] ??
                nestedCreator?['state'] ??
                nestedCreator?['state_name'];
            final state = rawState is Map
                ? (rawState['name'] ?? '').toString()
                : (rawState ?? '').toString();
            final reviews = item['reviews'] ?? nestedCreator?['reviews'];
            final rating =
                item['rating'] ??
                (reviews is Map ? reviews['average_rating'] : null);
            final pricing = item['pricing'] ?? nestedCreator?['pricing'];
            final pricingData = pricing is Map ? pricing : null;
            final chat =
                item['chat'] ??
                item['chat_amount'] ??
                nestedCreator?['chat'] ??
                pricingData?['chat_amount'];

            parsedList.add({
              'id': cId.toString(),
              'creator_id': cId.toString(),
              'user_id': cId.toString(),
              if (followId != null) 'follow_id': followId.toString(),
              'name': cName,
              'display_name': cName,
              'image': fullImage,
              'profile_photo': fullImage,
              'state': state,
              'rating': (rating ?? '').toString(),
              'chat': _formatPrice(chat),
              'voice': _formatPrice(
                item['voice'] ??
                    item['voice_call_amount'] ??
                    nestedCreator?['voice'] ??
                    pricingData?['voice_call_amount'],
              ),
              'video': _formatPrice(
                item['video'] ??
                    item['video_call_amount'] ??
                    nestedCreator?['video'] ??
                    pricingData?['video_call_amount'],
              ),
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

  Future<Map<String, String>> _fetchFollowRecordIds(int followerId) async {
    final followIdsByCreator = <String, String>{};
    final url = ApiEndpoints.followDetailsUrl;

    try {
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[FOLLOW RECORDS API] Request URL: $url');
      final response = await _connect.get(url, headers: headers);
      print('[FOLLOW RECORDS API] Response Code: ${response.statusCode}');
      print('[FOLLOW RECORDS API] Response Body: ${response.body}');

      if (response.statusCode != 200 || response.body == null) {
        return followIdsByCreator;
      }

      List records = [];
      if (response.body is List) {
        records = response.body as List;
      } else if (response.body is Map && response.body['data'] is List) {
        records = response.body['data'] as List;
      }

      for (final record in records) {
        if (record is! Map) continue;
        final recordFollowerId = int.tryParse(
          record['follower_id']?.toString() ?? '',
        );
        final creatorId = int.tryParse(
          record['following_id']?.toString() ?? '',
        );
        final followId = record['id'];
        final status = (record['follow_status'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

        if (recordFollowerId == followerId &&
            creatorId != null &&
            followId != null &&
            (status.isEmpty ||
                status == 'following' ||
                status == 'followed' ||
                status == 'active')) {
          followIdsByCreator[creatorId.toString()] = followId.toString();
        }
      }
    } catch (e) {
      print('[FOLLOW RECORDS API] Error: $e');
    }

    return followIdsByCreator;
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
      print('[FOLLOWING CREATOR DETAILS API] Request URL: $url');
      final res = await _connect.get(url, headers: headers);
      print('[FOLLOWING CREATOR DETAILS API] Response Code: ${res.statusCode}');
      print('[FOLLOWING CREATOR DETAILS API] Response Body: ${res.body}');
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
            current['name'] = (data['display_name'] ?? data['name'])
                .toString()
                .trim();
            current['display_name'] = current['name'];
          }
          if (data['profile_photo'] != null &&
              data['profile_photo'].toString().trim().isNotEmpty) {
            final p = _buildFullImageUrl(data['profile_photo'].toString());
            current['image'] = p;
            current['profile_photo'] = p;
          }
          if (data['state'] != null && data['state'] is Map) {
            current['state'] =
                data['state']['name']?.toString() ?? current['state'];
          } else if (data['state_name'] != null) {
            current['state'] = data['state_name'].toString();
          }
          if (data['reviews'] != null && data['reviews'] is Map) {
            final avg = data['reviews']['average_rating'];
            if (avg != null) {
              final d = double.tryParse(avg.toString()) ?? 0;
              if (d > 0) current['rating'] = d.toStringAsFixed(1);
            }
          }
          if (data['pricing'] != null && data['pricing'] is Map) {
            final p = data['pricing'] as Map;
            if (p['chat_amount'] != null) {
              current['chat'] = _formatPrice(p['chat_amount']);
            }
            if (p['voice_call_amount'] != null) {
              current['voice'] = _formatPrice(p['voice_call_amount']);
            }
            if (p['video_call_amount'] != null) {
              current['video'] = _formatPrice(p['video_call_amount']);
            }
          }
          if (data['is_online'] != null) {
            current['online'] = data['is_online'] == true;
          }
          followingList[index] = current;
        }
      }
    } catch (e) {
      print('[FOLLOWING CREATOR DETAILS API] Error: $e');
    }
  }

  String _formatPrice(dynamic value) {
    final price = value?.toString().trim() ?? '';
    if (price.isEmpty) return '';
    if (price.contains('₹') || price.contains('/')) return price;
    return '₹$price/m';
  }

  /// Unfollow creator via PUT /follow-details/{follow_id}
  Future<void> unfollowCreator(Map<String, dynamic> creator) async {
    if (isActionLoading.value) return;

    final followId = int.tryParse(creator['follow_id']?.toString() ?? '') ?? 0;
    if (followId <= 0) {
      _showActionMessage(
        'Unable to unfollow',
        'Follow record ID was not found.',
      );
      return;
    }

    try {
      isActionLoading.value = true;
      final url = ApiEndpoints.followDetailUrl(followId);
      const body = {'follow_status': 'unfollowed'};

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[UNFOLLOW] Calling: $url with body: $body');
      final response = await _connect.put(url, body, headers: headers);
      print('[UNFOLLOW] Response Code: ${response.statusCode}');
      print('[UNFOLLOW] Response Status Text: ${response.statusText}');
      print('[UNFOLLOW] Response Body: ${response.body}');
      print('[UNFOLLOW] Response Body String: ${response.bodyString}');

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        followingList.removeWhere(
          (c) => c['follow_id']?.toString() == followId.toString(),
        );
        if (followingCount.value > 0) followingCount.value--;
        _showActionMessage(
          'Unfollowed',
          'You unfollowed ${creator['name'] ?? 'Creator'}',
        );
      } else {
        final errorDetails =
            response.body ??
            (response.bodyString?.trim().isNotEmpty == true
                ? response.bodyString
                : null) ??
            response.statusText;
        _showActionMessage(
          'Unfollow failed (${response.statusCode ?? 'unknown'})',
          _responseMessage(errorDetails, 'Please try again.'),
        );
      }
    } catch (e) {
      print('[UNFOLLOW] Error: $e');
      _showActionMessage('Unfollow failed', 'Something went wrong: $e');
    } finally {
      isActionLoading.value = false;
    }
  }

  /// Delete a follow record via DELETE /follow-details/{follow_id}
  Future<void> deleteFollow(Map<String, dynamic> creator) async {
    if (isActionLoading.value) return;

    final followId = int.tryParse(creator['follow_id']?.toString() ?? '') ?? 0;
    if (followId <= 0) {
      _showActionMessage('Unable to delete', 'Follow record ID was not found.');
      return;
    }

    try {
      isActionLoading.value = true;
      final url = ApiEndpoints.followDetailUrl(followId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('[DELETE_FOLLOW] Request URL: $url');
      final response = await _connect.delete(url, headers: headers);
      print('[DELETE_FOLLOW] Response Code: ${response.statusCode}');
      print('[DELETE_FOLLOW] Response Status Text: ${response.statusText}');
      print('[DELETE_FOLLOW] Response Body: ${response.body}');
      print('[DELETE_FOLLOW] Response Body String: ${response.bodyString}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        followingList.removeWhere(
          (c) => c['follow_id']?.toString() == followId.toString(),
        );
        if (followingCount.value > 0) followingCount.value--;
        _showActionMessage('Deleted', 'Follow record deleted.');
      } else {
        final errorDetails =
            response.body ??
            (response.bodyString?.trim().isNotEmpty == true
                ? response.bodyString
                : null) ??
            response.statusText;
        _showActionMessage(
          'Delete failed (${response.statusCode ?? 'no response'})',
          _responseMessage(errorDetails, 'Please try again.'),
        );
      }
    } catch (e) {
      print('[DELETE_FOLLOW] Error: $e');
      _showActionMessage('Delete failed', 'Something went wrong: $e');
    } finally {
      isActionLoading.value = false;
    }
  }

  String _responseMessage(dynamic body, String fallback) {
    if (body is Map) {
      return (body['message'] ?? body['detail'] ?? body['error'] ?? fallback)
          .toString();
    }
    if (body != null && body.toString().trim().isNotEmpty) {
      return body.toString();
    }
    return fallback;
  }

  void _showActionMessage(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1F1834),
      colorText: Colors.white,
    );
  }
}
