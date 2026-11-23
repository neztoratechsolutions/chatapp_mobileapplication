import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class HomeController extends GetxController {
  // Status: Online / Offline for Customer
  final isOnline = true.obs;
  final isUpdatingStatus = false.obs;
  final userId = 0.obs;

  // Real Online Creators fetched from GET /user-status/online-users
  final onlineCreators = <Map<String, String>>[].obs;
  final isOnlineLoading = false.obs;

  // Real Trending Creators fetched from GET /users/filter?role=creator&state_id=3&is_online=true
  final trendingCreators = <Map<String, String>>[].obs;
  final isTrendingLoading = false.obs;

  // States
  final statesList = <Map<String, dynamic>>[].obs;
  final statesMap = <int, String>{}.obs;

  // Selected filter for Trending section
  final selectedFilter = 'All'.obs;
  final filterOptions = <String>['All', 'Maharashtra', 'Delhi', 'Karnataka', 'Tamil Nadu'].obs;

  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    _loadUserSession();
    fetchStates();
    fetchOnlineCreators();
    fetchTrendingCreators();
  }

  Future<void> _loadUserSession() async {
    userId.value = await SessionService.getUserId();
    print('Home View loaded with Customer User ID: ${userId.value}');
  }

  /// Pull-to-refresh handler
  Future<void> refreshAll() async {
    await Future.wait([
      _loadUserSession(),
      fetchOnlineCreators(),
      fetchTrendingCreators(),
    ]);
  }

  /// Set filter for trending creators
  void setFilter(String filter) {
    selectedFilter.value = filter;

    int? stateId;
    if (filter != 'All') {
      for (final entry in statesMap.entries) {
        if (entry.value.toLowerCase().contains(filter.toLowerCase())) {
          stateId = entry.key;
          break;
        }
      }
    }

    fetchTrendingCreators(stateId: stateId);
  }

  /// Fetch states from GET /states/
  Future<void> fetchStates() async {
    try {
      final res = await _connect.get(ApiEndpoints.statesUrl);
      if (res.statusCode == 200 && res.body != null) {
        dynamic data = res.body;
        List list = [];
        if (data is List) {
          list = data;
        } else if (data is Map) {
          if (data['data'] is List) list = data['data'];
          else if (data['states'] is List) list = data['states'];
          else if (data['results'] is List) list = data['results'];
        }

        final List<Map<String, dynamic>> parsedStates = [];
        final List<String> options = ['All'];

        for (final item in list) {
          if (item is Map) {
            final id = int.tryParse(item['id']?.toString() ?? '');
            final name = (item['name'] ?? item['state_name'] ?? '').toString().trim();
            if (id != null && name.isNotEmpty) {
              statesMap[id] = name;
              parsedStates.add({'id': id, 'name': name});
              if (!options.contains(name) && options.length < 7) {
                options.add(name);
              }
            }
          }
        }

        if (parsedStates.isNotEmpty) {
          statesList.assignAll(parsedStates);
          filterOptions.assignAll(options);
        }
      }
    } catch (e) {
      print('[STATES] Error: $e');
    }
  }

  /// 1. Fetch online creators: GET /user-status/online-users?role=creator&is_online=true
  Future<void> fetchOnlineCreators({int? stateId}) async {
    isOnlineLoading.value = true;

    try {
      final url = ApiEndpoints.onlineUsersUrl(role: 'creator', stateId: stateId, isOnline: true);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[ONLINE_CREATORS] Request URL: $url');

      Response response = await _connect.get(url, headers: headers);
      print('[ONLINE_CREATORS] Response Status: ${response.statusCode}');
      print('[ONLINE_CREATORS] Response Body: ${response.body}');

      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final queryIndex = url.indexOf('?');
        final base = queryIndex != -1 ? url.substring(0, queryIndex) : url;
        final query = queryIndex != -1 ? url.substring(queryIndex) : '';
        final slashUrl = base.endsWith('/') ? url : '$base/$query';
        final retryRes = await _connect.get(slashUrl, headers: headers);
        if (retryRes.statusCode == 200 || retryRes.statusCode == 201) {
          response = retryRes;
        }
      }

      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        final List<Map<String, String>> parsed = _parseCreators(response.body);
        onlineCreators.assignAll(parsed);
        print('[ONLINE_CREATORS] Parsed ${parsed.length} online creators');
      }
    } catch (e) {
      print('[ONLINE_CREATORS] Exception: $e');
    } finally {
      isOnlineLoading.value = false;
    }
  }

  /// 2. Fetch trending creators: GET /users/filter?role=creator&state_id=3&is_online=true
  Future<void> fetchTrendingCreators({int? stateId}) async {
    isTrendingLoading.value = true;

    try {
      final url = ApiEndpoints.usersFilterUrl(role: 'creator', stateId: stateId, isOnline: true);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[TRENDING_CREATORS] Request URL: $url');

      Response response = await _connect.get(url, headers: headers);
      print('[TRENDING_CREATORS] Response Status: ${response.statusCode}');
      print('[TRENDING_CREATORS] Response Body: ${response.body}');

      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final queryIndex = url.indexOf('?');
        final base = queryIndex != -1 ? url.substring(0, queryIndex) : url;
        final query = queryIndex != -1 ? url.substring(queryIndex) : '';
        final slashUrl = base.endsWith('/') ? url : '$base/$query';
        final retryRes = await _connect.get(slashUrl, headers: headers);
        if (retryRes.statusCode == 200 || retryRes.statusCode == 201) {
          response = retryRes;
        }
      }

      print('========================================');

      if ((response.statusCode == 200 || response.statusCode == 201) && response.body != null) {
        final List<Map<String, String>> parsed = _parseCreators(response.body);
        trendingCreators.assignAll(parsed);
        print('[TRENDING_CREATORS] Parsed ${parsed.length} trending creators from API');
      }
    } catch (e) {
      print('[TRENDING_CREATORS] Exception: $e');
    } finally {
      isTrendingLoading.value = false;
    }
  }

  /// Helper to convert relative image paths (e.g. "uploads/xyz.jpg") to full URLs
  static String buildFullImageUrl(String? path) {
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

  /// Helper to safely parse creators from server response (List or Map)
  List<Map<String, String>> _parseCreators(dynamic body) {
    List rawList = [];

    if (body is List) {
      rawList = body;
    } else if (body is Map) {
      if (body['data'] is List) {
        rawList = body['data'];
      } else if (body['users'] is List) {
        rawList = body['users'];
      } else if (body['online_users'] is List) {
        rawList = body['online_users'];
      } else if (body['results'] is List) {
        rawList = body['results'];
      }
    }

    final List<Map<String, String>> parsed = [];
    for (final item in rawList) {
      if (item is Map) {
        final id = (item['id'] ?? item['user_id'] ?? '').toString();
        final name = (item['display_name'] ?? item['name'] ?? item['username'] ?? 'Creator $id').toString().trim();
        final rawPhoto = (item['profile_photo'] ?? item['image'] ?? item['photo'] ?? item['avatar'] ?? '').toString().trim();
        final photo = buildFullImageUrl(rawPhoto);

        // State name resolution
        String state = '';
        if (item['state_name'] != null && item['state_name'].toString().isNotEmpty) {
          state = item['state_name'].toString().trim();
        } else if (item['state'] != null && item['state'] is Map) {
          state = (item['state']['name'] ?? '').toString().trim();
        } else if (item['state_id'] != null) {
          final sId = int.tryParse(item['state_id'].toString());
          if (sId != null && statesMap.containsKey(sId)) {
            state = statesMap[sId]!;
          } else if (sId != null) {
            state = 'State $sId';
          }
        }
        if (state.isEmpty) {
          state = (item['location'] ?? 'India').toString();
        }

        // Reviews parsing: { "average_rating": 0, "total_reviews": 0 }
        String rating = 'New';
        String followers = '0 reviews';
        if (item['reviews'] != null && item['reviews'] is Map) {
          final r = item['reviews'] as Map;
          final avg = r['average_rating'];
          final tot = r['total_reviews'];
          if (avg != null) {
            final numVal = double.tryParse(avg.toString()) ?? 0;
            rating = numVal > 0 ? numVal.toStringAsFixed(1) : 'New';
          }
          if (tot != null) {
            followers = '$tot reviews';
          }
        } else if (item['rating'] != null) {
          rating = item['rating'].toString();
        }

        // Pricing parsing: { "chat_amount": 100, "voice_call_amount": 200, "video_call_amount": 500 }
        String chat = '₹100/m';
        String voice = '₹200/m';
        String video = '₹500/m';
        if (item['pricing'] != null && item['pricing'] is Map) {
          final p = item['pricing'] as Map;
          if (p['chat_amount'] != null) {
            chat = '₹${p['chat_amount']}/m';
          }
          if (p['voice_call_amount'] != null) {
            voice = '₹${p['voice_call_amount']}/m';
          }
          if (p['video_call_amount'] != null) {
            video = '₹${p['video_call_amount']}/m';
          }
        } else {
          if (item['chat'] != null) chat = item['chat'].toString();
          if (item['voice'] != null) voice = item['voice'].toString();
          if (item['video'] != null) video = item['video'].toString();
        }

        final bio = (item['bio'] ?? item['description'] ?? "Hey there! Let's connect & vibe ✨").toString();
        final email = (item['email'] ?? '').toString();
        final phone = (item['phone'] ?? '').toString();
        final language = (item['language'] ?? 'English').toString();
        final isOnline = (item['is_online'] == true).toString();
        final tag = isOnline == 'true' ? 'Online Now' : 'Creator';

        parsed.add({
          'id': id,
          'name': name.isNotEmpty ? name : 'Creator',
          'display_name': name,
          'image': photo,
          'profile_photo': photo,
          'email': email,
          'phone': phone,
          'state': state,
          'bio': bio,
          'language': language,
          'rating': rating,
          'followers': followers,
          'chat': chat,
          'voice': voice,
          'video': video,
          'tag': tag,
          'online': isOnline,
        });
      }
    }
    return parsed;
  }

  /// 3. Toggle customer Online/Offline status via POST /user-status/
  Future<void> toggleOnlineStatus() async {
    if (isUpdatingStatus.value) return;
    isUpdatingStatus.value = true;

    if (userId.value <= 0) {
      userId.value = await SessionService.getUserId();
    }
    if (userId.value <= 0) {
      userId.value = 21; // Fallback customer user id
    }

    final targetStatus = !isOnline.value;

    try {
      final body = {
        'user_id': userId.value,
        'is_online': targetStatus,
      };

      final token = await SessionService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('Customer Status API Endpoint: ${ApiEndpoints.userStatusUrl}');
      print('Customer Status API Request Body: $body');

      Response response = await _connect.post(
        ApiEndpoints.userStatusUrl,
        body,
        headers: headers,
      );

      print('Customer Status API Response Status Code: ${response.statusCode}');
      print('Customer Status API Response Body: ${response.body}');

      if (response.statusCode == 404 ||
          response.statusCode == 301 ||
          response.statusCode == 307) {
        final noSlashUrl = ApiEndpoints.userStatusUrl.endsWith('/')
            ? ApiEndpoints.userStatusUrl.substring(0, ApiEndpoints.userStatusUrl.length - 1)
            : ApiEndpoints.userStatusUrl;
        final retryResponse = await _connect.post(noSlashUrl, body, headers: headers);
        if (retryResponse.statusCode == 200 || retryResponse.statusCode == 201) {
          response = retryResponse;
        }
      }

      print('========================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body != null && response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['is_online'] != null) {
            isOnline.value = resMap['is_online'] == true;
          } else {
            isOnline.value = targetStatus;
          }
          if (resMap['user_id'] != null) {
            userId.value = int.tryParse(resMap['user_id'].toString()) ?? userId.value;
          }
        } else {
          isOnline.value = targetStatus;
        }

        Get.snackbar(
          'Status Updated',
          isOnline.value
              ? 'You are now Online and visible to creators'
              : 'You are now Offline',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor:
              isOnline.value ? const Color(0xFF0F3223) : const Color(0xFF221F35),
          colorText: Colors.white,
          icon: Icon(
            Icons.power_settings_new_rounded,
            color: isOnline.value ? const Color(0xFF00E676) : Colors.white54,
          ),
          duration: const Duration(seconds: 2),
        );
      } else {
        isOnline.value = targetStatus;
      }
    } catch (e) {
      print('Customer status update error: $e');
      isOnline.value = targetStatus;
    } finally {
      isUpdatingStatus.value = false;
    }
  }
}
