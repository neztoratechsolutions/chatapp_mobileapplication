import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class FavoritesController extends GetxController {
  final favorites = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isToggling = false.obs;
  final isGridView = false.obs;

  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchFavorites();
  }

  void toggleViewMode() {
    isGridView.value = !isGridView.value;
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

  /// Fetch favorites for the logged-in customer: GET /favorites/{customer_id}
  Future<void> fetchFavorites() async {
    try {
      int customerId = await SessionService.getUserId();
      if (customerId <= 0) customerId = SessionService.cachedUserId;
      if (customerId <= 0) return;

      isLoading.value = true;
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      final url = ApiEndpoints.customerFavoritesUrl(customerId);

      print('========================================');
      print('[GET FAVORITES API] Endpoint: $url');

      Response response = await _connect.get(url, headers: headers);

      // Retry with or without slash if 404, 301, 307
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final altUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : '$url/';
        print('[GET FAVORITES API] Retrying with URL: $altUrl');
        final retryRes = await _connect.get(altUrl, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      print('[GET FAVORITES API] Status Code: ${response.statusCode}');
      print('[GET FAVORITES API] Response Body: ${response.body}');
      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        List rawList = [];
        if (response.body is List) {
          rawList = response.body;
        } else if (response.body is Map) {
          if (response.body['data'] is List) {
            rawList = response.body['data'];
          } else if (response.body['favorites'] is List) {
            rawList = response.body['favorites'];
          }
        }

        final List<Map<String, dynamic>> parsedList = [];
        for (final item in rawList) {
          if (item is Map) {
            final rawPhoto = (item['profile_image'] ?? item['image'] ?? item['profile_photo'] ?? '').toString();
            final fullImage = _buildFullImageUrl(rawPhoto);
            final cName = (item['creator_name'] ?? item['name'] ?? item['display_name'] ?? '').toString();
            final cId = item['creator_id'] ?? item['id'] ?? item['user_id'] ?? 0;

            parsedList.add({
              'id': cId.toString(),
              'creator_id': cId.toString(),
              'user_id': cId.toString(),
              'favorite_id': item['id']?.toString() ?? '',
              'name': cName,
              'display_name': cName,
              'creator_name': cName,
              'image': fullImage,
              'profile_image': fullImage,
              'profile_photo': fullImage,
              'state': (item['state'] ?? item['state_name'] ?? '').toString(),
              'language': (item['language'] ?? '').toString(),
              'rating': item['rating']?.toString() ?? '',
              'is_verified': item['is_verified'] == true,
              'chat': item['chat']?.toString() ?? '',
              'voice': item['voice']?.toString() ?? '',
              'video': item['video']?.toString() ?? '',
              'followers': item['followers']?.toString() ?? '',
              'online': item['online'] == true || item['is_online'] == true,
            });
          }
        }
        favorites.assignAll(parsedList);

        // Fetch detailed profile for each creator in background
        for (int i = 0; i < parsedList.length; i++) {
          final cId = int.tryParse(parsedList[i]['creator_id']?.toString() ?? '') ?? 0;
          if (cId > 0) {
            _enrichCreatorDetails(i, cId);
          }
        }
      }
    } catch (e) {
      print('[GET FAVORITES API] Error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Background enrich creator with full user details (state, ratings, pricing, etc.)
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
        if (data.isNotEmpty && index < favorites.length) {
          final current = Map<String, dynamic>.from(favorites[index]);
          if (data['display_name'] != null || data['name'] != null) {
            current['name'] = (data['display_name'] ?? data['name']).toString().trim();
            current['display_name'] = current['name'];
          }
          if (data['profile_photo'] != null && data['profile_photo'].toString().trim().isNotEmpty) {
            final p = _buildFullImageUrl(data['profile_photo'].toString());
            current['image'] = p;
            current['profile_photo'] = p;
            current['profile_image'] = p;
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
              current['rating'] = d > 0 ? d.toStringAsFixed(1) : '';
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
          if (data['is_verified'] != null) {
            current['is_verified'] = data['is_verified'] == true;
          }
          favorites[index] = current;
        }
      }
    } catch (error) {
      print('[GET FAVORITES API] Creator details error: $error');
    }
  }

  /// Remove favorite by index
  void removeFavorite(int index) {
    if (index >= 0 && index < favorites.length) {
      final creator = favorites[index];
      toggleFavorite(creator);
    }
  }

  /// Toggle or add favorite via POST /favorites/
  Future<void> toggleFavorite(Map<String, dynamic> creator) async {
    final rawCreatorId = creator['creator_id'] ?? creator['id'] ?? creator['user_id'];
    final creatorId = int.tryParse(rawCreatorId?.toString() ?? '') ?? 0;

    if (creatorId <= 0) {
      Get.snackbar(
        'Error',
        'Creator ID not found',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    int customerId = await SessionService.getUserId();
    if (customerId <= 0) {
      customerId = SessionService.cachedUserId;
    }

    if (customerId <= 0) {
      Get.snackbar(
        'Login Required',
        'Please login to favorite creators',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    if (customerId == creatorId) {
      Get.snackbar(
        'Notice',
        'You cannot favorite yourself',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
      return;
    }

    isToggling.value = true;

    try {
      final url = ApiEndpoints.favoritesUrl;
      final body = {
        'customer_id': customerId,
        'creator_id': creatorId,
      };

      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[FAVORITES API] Endpoint: $url');
      print('[FAVORITES API] Request Body: $body');

      Response response = await _connect.post(url, body, headers: headers);

      // Retry without trailing slash if 404, 301, 307
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final altUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : '$url/';
        print('[FAVORITES API] Retrying with URL: $altUrl');
        final retryRes = await _connect.post(altUrl, body, headers: headers);
        if (retryRes.statusCode != null && retryRes.statusCode != 404) {
          response = retryRes;
        }
      }

      print('[FAVORITES API] Response Status Code: ${response.statusCode}');
      print('[FAVORITES API] Response Body: ${response.body}');
      print('========================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final creatorName = creator['name'] ?? creator['creator_name'] ?? creator['display_name'] ?? 'Creator';
        final idx = favorites.indexWhere((c) {
          final cId = c['creator_id']?.toString() ?? c['id']?.toString() ?? c['user_id']?.toString();
          return (cId != null && cId == creatorId.toString()) ||
              (c['name']?.toString().toLowerCase() == creatorName.toString().toLowerCase());
        });

        bool isRemoved = false;
        if (response.body is Map) {
          final msg = (response.body['message'] ?? response.body['status'] ?? '').toString().toLowerCase();
          if (msg.contains('removed') || msg.contains('deleted') || msg.contains('unfavorited')) {
            isRemoved = true;
          }
        }

        if (isRemoved || idx != -1) {
          if (idx != -1) {
            favorites.removeAt(idx);
          }
          Get.snackbar(
            'Removed',
            '$creatorName removed from favorites',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF1F1834),
            colorText: Colors.white,
          );
        } else {
          favorites.add(Map<String, dynamic>.from(creator));
          Get.snackbar(
            'Favorited',
            '$creatorName added to favorites',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF1F1834),
            colorText: Colors.white,
          );
        }

        // Re-sync with backend
        await fetchFavorites();
      } else {
        String msg = 'Failed to update favorite';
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
      print('[FAVORITES API] Error: $e');
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1F1834),
        colorText: Colors.white,
      );
    } finally {
      isToggling.value = false;
    }
  }

  /// Check whether a creator is favorited by ID or Name
  bool isFavorite(dynamic creatorIdOrName) {
    if (creatorIdOrName == null) return false;
    final target = creatorIdOrName.toString().trim();
    if (target.isEmpty) return false;

    return favorites.any((c) {
      final cId = (c['creator_id'] ?? c['id'] ?? c['user_id'])?.toString();
      if (cId != null && cId.isNotEmpty && cId == target) return true;
      final cName = (c['name'] ?? c['creator_name'] ?? c['display_name'])?.toString();
      if (cName != null && cName.toLowerCase() == target.toLowerCase()) return true;
      return false;
    });
  }
}
