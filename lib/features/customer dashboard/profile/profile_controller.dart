import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class ProfileController extends GetxController {
  // Observables for user profile details
  final userId = 0.obs;
  final name = ''.obs;
  final email = ''.obs;
  final phone = ''.obs;
  final location = ''.obs;
  final bio = ''.obs;
  final profilePhoto = ''.obs;
  final gender = ''.obs;
  final role = ''.obs;

  final isLoading = false.obs;
  final isLoggingOut = false.obs;
  final GetConnect _connect = GetConnect();

  // Cached states mapping {id: name}
  final Map<int, String> _statesMap = {};

  final profileMenu = <Map<String, dynamic>>[
    {'title': 'Edit Profile', 'icon': Icons.edit},
    {'title': 'Wallet', 'icon': Icons.account_balance_wallet_outlined},
    {'title': 'Following', 'icon': Icons.people_outline_rounded},
    {'title': 'Favorite Creators', 'icon': Icons.favorite_border},
    {'title': 'Rewards', 'icon': Icons.emoji_events_outlined},
    {'title': 'Notifications', 'icon': Icons.notifications_none},
    {'title': 'Games', 'icon': Icons.videogame_asset_outlined},
    {'title': 'Game History', 'icon': Icons.history},
    {'title': 'Settings', 'icon': Icons.settings_outlined},
    {'title': 'Customer Support', 'icon': Icons.support_agent_outlined},
    {'title': 'Terms & Conditions', 'icon': Icons.description_outlined},
    {'title': 'FAQs', 'icon': Icons.help_outline_rounded},
    {'title': 'Privacy Policy', 'icon': Icons.privacy_tip_outlined},
    {'title': 'Tags', 'icon': Icons.sell_outlined},
    {'title': 'Logout', 'icon': Icons.logout, 'isLogout': true},
  ].obs;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    initAndFetchProfile();
  }

  /// Initialize user ID and fetch profile from GET /users/{user_id}
  Future<void> initAndFetchProfile() async {
    int id = 0;

    // 1. Check navigation arguments
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      id = int.tryParse(args['user_id']?.toString() ?? args['id']?.toString() ?? '') ?? 0;
    }

    // 2. Fallback to saved session
    if (id <= 0) {
      id = await SessionService.getUserId();
    }

    if (id <= 0) {
      Get.snackbar(
        'Profile unavailable',
        'No signed-in customer ID is available.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    userId.value = id;

    // Load initial values from SessionService to avoid blank screen
    if (SessionService.cachedDisplayName.isNotEmpty) {
      name.value = SessionService.cachedDisplayName;
    }
    if (SessionService.cachedEmail.isNotEmpty) {
      email.value = SessionService.cachedEmail;
    }

    await fetchUserProfile(id);
  }

  /// Fetch user profile from GET /users/{user_id}
  Future<void> fetchUserProfile([int? id]) async {
    final targetUserId = (id != null && id > 0) ? id : (userId.value > 0 ? userId.value : await SessionService.getUserId());
    if (targetUserId <= 0) return;

    userId.value = targetUserId;
    isLoading.value = true;

    try {
      final url = ApiEndpoints.userProfileUrl(targetUserId);
      final token = await SessionService.getToken();
      final headers = {
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('[CUSTOMER_PROFILE] Request URL: $url');
      print('[CUSTOMER_PROFILE] Fetching User ID: $targetUserId');

      final response = await _connect.get(url, headers: headers);

      print('[CUSTOMER_PROFILE] Response Status: ${response.statusCode}');
      print('[CUSTOMER_PROFILE] Response Body: ${response.body}');
      print('========================================');

      if (response.statusCode == 200 && response.body != null) {
        Map<String, dynamic> data = {};
        if (response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['data'] != null && resMap['data'] is Map) {
            data = Map<String, dynamic>.from(resMap['data']);
          } else {
            data = Map<String, dynamic>.from(resMap);
          }
        }

        // Parse user profile fields
        final fetchedName = (data['display_name'] ?? data['name'] ?? '').toString().trim();
        if (fetchedName.isNotEmpty) {
          name.value = fetchedName;
        } else if (name.value.isEmpty) {
          name.value = SessionService.cachedDisplayName.isNotEmpty ? SessionService.cachedDisplayName : 'Customer';
        }

        final fetchedEmail = (data['email'] ?? '').toString().trim();
        if (fetchedEmail.isNotEmpty) {
          email.value = fetchedEmail;
        } else if (email.value.isEmpty) {
          email.value = SessionService.cachedEmail;
        }

        phone.value = (data['phone'] ?? '').toString().trim();
        bio.value = (data['bio'] ?? '').toString().trim();

        String rawPhoto = (data['profile_photo'] ?? '').toString().trim();
        if (rawPhoto.isNotEmpty && !rawPhoto.startsWith('http://') && !rawPhoto.startsWith('https://')) {
          final cleanBase = BaseUrl.baseUrl.endsWith('/') ? BaseUrl.baseUrl : '${BaseUrl.baseUrl}/';
          final cleanPath = rawPhoto.startsWith('/') ? rawPhoto.substring(1) : rawPhoto;
          rawPhoto = '$cleanBase$cleanPath';
        }
        profilePhoto.value = rawPhoto;

        gender.value = (data['gender'] ?? '').toString().trim();
        role.value = (data['role'] ?? 'customer').toString().trim();

        // Parse State / Location
        String loc = '';
        if (data['state'] != null && data['state'] is Map) {
          loc = (data['state']['name'] ?? '').toString().trim();
        } else if (data['state_name'] != null && data['state_name'].toString().trim().isNotEmpty) {
          loc = data['state_name'].toString().trim();
        } else if (data['location'] != null && data['location'].toString().trim().isNotEmpty) {
          loc = data['location'].toString().trim();
        } else if (data['state_id'] != null) {
          final stateId = int.tryParse(data['state_id'].toString());
          if (stateId != null && stateId > 0) {
            loc = await _resolveStateName(stateId);
          }
        }

        location.value = loc;

        // Keep session updated with fresh details
        await SessionService.saveLoginSession(
          userId: targetUserId,
          role: role.value.isNotEmpty ? role.value : SessionService.cachedRole,
          token: token,
          email: email.value,
          displayName: name.value,
        );
      }
    } catch (e) {
      print('[CUSTOMER_PROFILE] Error fetching profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Helper to resolve state name from state_id using states endpoint
  Future<String> _resolveStateName(int stateId) async {
    if (_statesMap.containsKey(stateId)) {
      return _statesMap[stateId]!;
    }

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

        for (final item in list) {
          if (item is Map) {
            final id = int.tryParse(item['id']?.toString() ?? '');
            final sName = (item['name'] ?? item['state_name'] ?? '').toString().trim();
            if (id != null && sName.isNotEmpty) {
              _statesMap[id] = sName;
            }
          }
        }
      }
    } catch (_) {}

    return _statesMap[stateId] ?? '';
  }

  /// Confirmation dialog before logging out
  void confirmLogout() {
    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF1B1632),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout, color: Colors.redAccent, size: 30),
              ),
              const SizedBox(height: 18),
              const Text(
                'Log Out',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Are you sure you want to log out of your account?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        logout();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Log Out',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Execute Logout: POST /auth/logout, clear session, navigate to /login
  Future<void> logout() async {
    isLoggingOut.value = true;
    _connect.timeout = const Duration(seconds: 15);

    try {
      final token = await SessionService.getToken();
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      print('========================================');
      print('Logout API Endpoint: ${ApiEndpoints.logoutUrl}');

      // Try POST first
      Response response = await _connect.post(
        ApiEndpoints.logoutUrl,
        {},
        headers: headers,
      );

      print('Logout API Response Status Code: ${response.statusCode}');
      print('Logout API Response Body: ${response.body}');

      // If method not allowed (405), fallback to GET
      if (response.statusCode == 405) {
        print('Retrying logout with GET method...');
        response = await _connect.get(
          ApiEndpoints.logoutUrl,
          headers: headers,
        );
        print('GET Logout Status Code: ${response.statusCode}');
        print('GET Logout Body: ${response.body}');
      }

      // If 404, 301, 307, try trailing slash
      if (response.statusCode == 404 || response.statusCode == 301 || response.statusCode == 307) {
        final trailingUrl = '${ApiEndpoints.logoutUrl}/';
        print('Retrying logout with trailing slash: $trailingUrl...');
        final retrySlash = await _connect.post(
          trailingUrl,
          {},
          headers: headers,
        );
        if (retrySlash.statusCode == 200 || retrySlash.statusCode == 201) {
          response = retrySlash;
        }
      }

      print('========================================');

      String message = 'Logout successful';
      if (response.body is Map && response.body['message'] != null) {
        message = response.body['message'].toString();
      }

      Get.snackbar(
        'Success',
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

      await Future.delayed(const Duration(milliseconds: 300));
    } catch (e) {
      print('Logout Exception: $e');
    } finally {
      // Always clear session and redirect to /login
      await SessionService.clearSession();
      isLoggingOut.value = false;
      Get.offAllNamed('/login');
    }
  }
}
