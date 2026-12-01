import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';

class CreatorsController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // State Filter
  final RxString selectedState = 'All'.obs;
  final RxList<String> availableStates = <String>['All'].obs;

  // Optional online filter
  final RxBool isOnlineOnly = false.obs;

  final RxList<Map<String, dynamic>> creators = <Map<String, dynamic>>[].obs;
  final GetConnect _connect = GetConnect();

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchCreators();
  }

  Future<void> fetchCreators() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final response = await _connect.get(
        ApiEndpoints.creatorsUrl,
        headers: const {'Accept': 'application/json'},
      );

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          response.body == null) {
        throw Exception('Creators API returned status ${response.statusCode}');
      }

      final parsedCreators = _parseCreators(response.body);
      final stateSet = <String>{};
      for (final creator in parsedCreators) {
        final state = (creator['state'] ?? '').toString().trim();
        if (state.isNotEmpty && state.toLowerCase() != 'india') {
          stateSet.add(state);
        }
      }

      creators.assignAll(parsedCreators);

      final sortedStates = stateSet.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      availableStates.assignAll(['All', ...sortedStates]);
      if (!availableStates.contains(selectedState.value)) {
        selectedState.value = 'All';
      }
    } on Exception catch (error) {
      errorMessage.value = 'Unable to load creators: $error';
    } finally {
      isLoading.value = false;
    }
  }

  List<Map<String, dynamic>> _parseCreators(dynamic body) {
    dynamic payload = body;

    while (payload is Map &&
        !payload.containsKey('display_name') &&
        !payload.containsKey('name') &&
        !payload.containsKey('profile_photo')) {
      dynamic nested;
      for (final key in ['data', 'creators', 'results']) {
        if (payload[key] is List || payload[key] is Map) {
          nested = payload[key];
          break;
        }
      }
      if (nested == null) break;
      payload = nested;
    }

    final List<dynamic> rows;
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

    return rows.map((row) {
      if (row is! Map) {
        throw const FormatException('Creator entry is not an object');
      }

      final item = Map<String, dynamic>.from(row);
      final name = (item['display_name'] ?? item['name'] ?? '').toString().trim();
      final displayName = name.isEmpty
          ? 'Creator ${item['id'] ?? ''}'.trim()
          : name;
      final statusValue = item['status'];
      final hasOnlineStatus = item.containsKey('is_online') ||
          item.containsKey('online') ||
          statusValue != null;
      final online = item['online'] == true ||
          item['is_online'] == true ||
          statusValue?.toString().toLowerCase() == 'active';
      final status = (statusValue ??
              (hasOnlineStatus ? (online ? 'Active' : 'Offline') : ''))
          .toString()
          .trim();
      final photo = buildFullImageUrl(item['profile_photo']?.toString());

      return <String, dynamic>{
        ...item,
        'display_name': displayName,
        'name': displayName,
        'profile_photo': photo,
        'image': photo,
        'state': (item['state'] ?? '').toString(),
        'gender': (item['gender'] ?? '').toString(),
        'status': status,
        'online': online,
        'rating': (item['rating'] ?? '').toString(),
        'price': (item['price'] ?? '').toString(),
        'bio': (item['bio'] ?? '').toString(),
      };
    }).toList();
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

  /// Return creator count matching a particular state
  int getCountForState(String stateName) {
    if (stateName == 'All' || stateName == 'All States') return creators.length;
    final sel = stateName.trim().toLowerCase().replaceAll(' ', '');
    return creators.where((c) {
      final cState = (c['state'] ?? '').toString().trim().toLowerCase().replaceAll(' ', '');
      return cState == sel || cState.contains(sel) || sel.contains(cState);
    }).length;
  }

  /// Filtered list based on selected state
  List<Map<String, dynamic>> get displayed {
    var result = creators.toList();

    // 1. State Filter
    if (selectedState.value != 'All') {
      final sel = selectedState.value.trim().toLowerCase().replaceAll(' ', '');
      result = result.where((c) {
        final cState = (c['state'] ?? '').toString().trim().toLowerCase().replaceAll(' ', '');
        return cState == sel || cState.contains(sel) || sel.contains(cState);
      }).toList();
    }

    // 2. Online only filter if enabled
    if (isOnlineOnly.value) {
      result = result.where((c) => c['online'] == true).toList();
    }

    return result;
  }

  void selectState(String state) {
    selectedState.value = state;
  }

  void clearStateFilter() {
    selectedState.value = 'All';
  }

  void toggleOnlineOnly() {
    isOnlineOnly.value = !isOnlineOnly.value;
  }
}
