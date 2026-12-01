import 'package:flutter/material.dart' hide SearchController;
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/game_wallet_service.dart';
import '../../../core/services/session_service.dart';

class SearchController extends GetxController {
  final searchQuery = ''.obs;
  final searchController = TextEditingController();
  final creators = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final walletBalance = RxnInt();
  final walletCurrency = ''.obs;
  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchCreators();
    fetchWalletBalance();
  }

  Future<void> fetchCreators() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final token = await SessionService.getToken();
      final url = ApiEndpoints.creatorsListUrl;
      final response = await _connect.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      print('[SEARCH_CREATORS] Endpoint: $url');
      print('[SEARCH_CREATORS] Status code: ${response.statusCode}');
      print('[SEARCH_CREATORS] Response body: ${response.body}');

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          response.body == null) {
        throw Exception('Creators API returned status ${response.statusCode}');
      }

      creators.assignAll(_parseCreators(response.body));
    } on Exception catch (error) {
      errorMessage.value = 'Unable to load creators.';
      print('[SEARCH_CREATORS] Error: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchWalletBalance() async {
    try {
      final wallet = await GameWalletService.fetchBalance();
      walletBalance.value = wallet.coins;
      walletCurrency.value = wallet.currency;
    } on Exception catch (error) {
      print('[SEARCH_WALLET] Error: $error');
    }
  }

  List<Map<String, dynamic>> _parseCreators(dynamic body) {
    dynamic payload = body;
    while (payload is Map &&
        !payload.containsKey('display_name') &&
        !payload.containsKey('name') &&
        !payload.containsKey('profile_photo')) {
      dynamic nested;
      for (final key in ['data', 'creators', 'users', 'results']) {
        if (payload[key] is List || payload[key] is Map) {
          nested = payload[key];
          break;
        }
      }
      if (nested == null) break;
      payload = nested;
    }

    final List rows;
    if (payload is List) {
      rows = payload;
    } else if (payload is Map &&
        (payload.containsKey('display_name') ||
            payload.containsKey('name') ||
            payload.containsKey('profile_photo'))) {
      rows = [payload];
    } else {
      throw const FormatException('Unexpected creators API response');
    }
    if (rows.any((row) => row is! Map)) {
      throw const FormatException('Creator entry is not an object');
    }

    return rows.map((row) {
      final item = Map<String, dynamic>.from(row);
      final name =
          (item['display_name'] ?? item['name'] ?? item['username'] ?? '')
              .toString()
              .trim();
      final rawPhoto =
          (item['profile_photo'] ??
                  item['image'] ??
                  item['photo'] ??
                  item['avatar'] ??
                  '')
              .toString()
              .trim();
      final photo = _buildFullImageUrl(rawPhoto);
      final rawState = item['state'];
      final state = rawState is Map
          ? (rawState['name'] ?? '').toString()
          : (item['state_name'] ?? rawState ?? '').toString();
      final rawReviews = item['reviews'];
      final rating = rawReviews is Map
          ? (rawReviews['average_rating'] ?? item['rating'] ?? '').toString()
          : (item['rating'] ?? '').toString();
      final pricing = item['pricing'];

      String price = '';
      String chat = '';
      String voice = '';
      String video = '';
      if (pricing is Map) {
        final chatAmount = pricing['chat_amount'];
        final voiceAmount = pricing['voice_call_amount'];
        final videoAmount = pricing['video_call_amount'];
        if (chatAmount != null) {
          chat = '₹$chatAmount/m';
          price = chat;
        }
        if (voiceAmount != null) voice = '₹$voiceAmount/m';
        if (videoAmount != null) video = '₹$videoAmount/m';
      }
      chat = chat.isEmpty ? (item['chat'] ?? '').toString() : chat;
      voice = voice.isEmpty ? (item['voice'] ?? '').toString() : voice;
      video = video.isEmpty ? (item['video'] ?? '').toString() : video;
      price = price.isEmpty ? (item['price'] ?? chat).toString() : price;

      final rawOnline = item['is_online'] ?? item['online'];
      final status = item['status']?.toString().toLowerCase();
      final bool? isOnline = rawOnline is bool
          ? rawOnline
          : status == 'active' || status == 'online'
          ? true
          : status == 'offline'
          ? false
          : null;
      return <String, dynamic>{
        ...item,
        'id': (item['id'] ?? item['user_id'] ?? '').toString(),
        'name': name.isEmpty ? 'Creator' : name,
        'display_name': name,
        'image': photo,
        'profile_photo': photo,
        'state': state,
        'language': (item['language'] ?? '').toString(),
        'rating': rating,
        'price': price,
        'chat': chat,
        'voice': voice,
        'video': video,
        'bio': (item['bio'] ?? item['description'] ?? '').toString(),
        'online': isOnline,
      };
    }).toList();
  }

  String _buildFullImageUrl(String path) {
    if (path.isEmpty ||
        path.startsWith('http://') ||
        path.startsWith('https://')) {
      return path;
    }
    final base = BaseUrl.baseUrl.endsWith('/')
        ? BaseUrl.baseUrl
        : '${BaseUrl.baseUrl}/';
    return '$base${path.startsWith('/') ? path.substring(1) : path}';
  }

  List<Map<String, dynamic>> get filteredCreators {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return creators.toList();
    return creators.where((creator) {
      final name = (creator['name'] ?? '').toString().toLowerCase();
      final state = (creator['state'] ?? '').toString().toLowerCase();
      return name.contains(query) || state.contains(query);
    }).toList();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
