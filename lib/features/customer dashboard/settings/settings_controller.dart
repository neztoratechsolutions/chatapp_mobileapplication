import 'package:get/get.dart';

import '../../../core/api_endpoints.dart';
import '../../../core/services/session_service.dart';

class _CustomerSettings {
  const _CustomerSettings({
    required this.pushNotifications,
    required this.onlineStatus,
    required this.showInSearch,
    required this.autoRechargeCoins,
  });

  final bool pushNotifications;
  final bool onlineStatus;
  final bool showInSearch;
  final bool autoRechargeCoins;

  factory _CustomerSettings.fromResponse(Object? responseBody) {
    Object? value = responseBody;
    if (value is Map && value['data'] != null) {
      value = value['data'];
    }
    if (value is List && value.isNotEmpty) {
      value = value.first;
    }
    if (value is! Map) {
      throw const FormatException('Unexpected customer settings response');
    }

    final json = Map<String, Object?>.from(value);
    return _CustomerSettings(
      pushNotifications: _readStatus(json, 'push_notifications'),
      onlineStatus: _readStatus(json, 'online_status'),
      showInSearch: _readStatus(json, 'show_in_search'),
      autoRechargeCoins: _readStatus(json, 'auto_recharge_coins'),
    );
  }

  Map<String, Object> toPayload(int customerId) => {
    'customer_id': customerId,
    'push_notifications': _status(pushNotifications),
    'online_status': _status(onlineStatus),
    'show_in_search': _status(showInSearch),
    'auto_recharge_coins': _status(autoRechargeCoins),
  };

  static bool _readStatus(Map<String, Object?> json, String key) {
    final value = json[key]?.toString().toLowerCase().trim();
    if (value == 'active') return true;
    if (value == 'inactive') return false;
    throw FormatException('Customer settings response has invalid $key');
  }

  static String _status(bool value) => value ? 'Active' : 'Inactive';
}

class SettingsController extends GetxController {
  final pushNotifications = true.obs;
  final onlineStatus = true.obs;
  final showInSearch = true.obs;
  final autoRechargeCoins = false.obs;
  final isLoading = false.obs;
  final isLoaded = false.obs;
  final isSaving = false.obs;
  final errorMessage = ''.obs;

  final GetConnect _connect = GetConnect();
  int _customerId = 0;
  bool _hasSettingsRecord = false;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    loadSettings();
  }

  Future<void> loadSettings() async {
    if (isLoading.value || isSaving.value) return;
    isLoading.value = true;
    errorMessage.value = '';

    try {
      _customerId = await SessionService.getUserId();
      if (_customerId <= 0) {
        throw Exception('No signed-in customer ID is available');
      }

      final token = await SessionService.getToken();
      final url = ApiEndpoints.customerSettingUrl(_customerId);
      final response = await _connect.get(url, headers: _headers(token));
      _logResponse(
        'GET_CUSTOMER_SETTINGS',
        url,
        statusCode: response.statusCode,
        responseBody: response.body,
      );

      if (response.statusCode == 404) {
        await _createSettings(token);
        _hasSettingsRecord = true;
        isLoaded.value = true;
        return;
      }
      if (response.statusCode != 200 || response.body == null) {
        throw Exception(
          'Customer settings GET failed with status ${response.statusCode}',
        );
      }

      _apply(_CustomerSettings.fromResponse(response.body));
      _hasSettingsRecord = true;
      isLoaded.value = true;
    } on Exception catch (error) {
      errorMessage.value = 'Unable to load settings. Please try again.';
      print('[CUSTOMER_SETTINGS] Load error: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _createSettings(String token) async {
    final settings = _currentSettings();
    final body = settings.toPayload(_customerId);
    final url = ApiEndpoints.customerSettingsUrl;
    final response = await _connect.post(url, body, headers: _headers(token));
    _logResponse(
      'POST_CUSTOMER_SETTINGS',
      url,
      statusCode: response.statusCode,
      responseBody: response.body,
      requestBody: body,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Customer settings POST failed with status ${response.statusCode}',
      );
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    if (!isLoaded.value || isLoading.value || isSaving.value) return;

    final previous = _currentSettings();
    final updated = _withValue(previous, key, value);
    _apply(updated);
    isSaving.value = true;
    errorMessage.value = '';

    try {
      final token = await SessionService.getToken();
      final body = updated.toPayload(_customerId);
      final isUpdate = _hasSettingsRecord;
      final method = isUpdate
          ? 'PUT_CUSTOMER_SETTINGS'
          : 'POST_CUSTOMER_SETTINGS';
      final url = isUpdate
          ? ApiEndpoints.customerSettingUrl(_customerId)
          : ApiEndpoints.customerSettingsUrl;
      final response = isUpdate
          ? await _connect.put(url, body, headers: _headers(token))
          : await _connect.post(url, body, headers: _headers(token));

      _logResponse(
        method,
        url,
        statusCode: response.statusCode,
        responseBody: response.body,
        requestBody: body,
      );
      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        throw Exception(
          'Customer settings save failed with status ${response.statusCode}',
        );
      }
      _hasSettingsRecord = true;
    } on Exception catch (error) {
      _apply(previous);
      errorMessage.value = 'Unable to save this setting. Please try again.';
      print('[CUSTOMER_SETTINGS] Save error: $error');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> togglePushNotifications(bool value) =>
      _saveSetting('push_notifications', value);

  Future<void> toggleOnlineStatus(bool value) =>
      _saveSetting('online_status', value);

  Future<void> toggleShowInSearch(bool value) =>
      _saveSetting('show_in_search', value);

  Future<void> toggleAutoRechargeCoins(bool value) =>
      _saveSetting('auto_recharge_coins', value);

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  _CustomerSettings _currentSettings() => _CustomerSettings(
    pushNotifications: pushNotifications.value,
    onlineStatus: onlineStatus.value,
    showInSearch: showInSearch.value,
    autoRechargeCoins: autoRechargeCoins.value,
  );

  _CustomerSettings _withValue(
    _CustomerSettings settings,
    String key,
    bool value,
  ) {
    switch (key) {
      case 'push_notifications':
        return _CustomerSettings(
          pushNotifications: value,
          onlineStatus: settings.onlineStatus,
          showInSearch: settings.showInSearch,
          autoRechargeCoins: settings.autoRechargeCoins,
        );
      case 'online_status':
        return _CustomerSettings(
          pushNotifications: settings.pushNotifications,
          onlineStatus: value,
          showInSearch: settings.showInSearch,
          autoRechargeCoins: settings.autoRechargeCoins,
        );
      case 'show_in_search':
        return _CustomerSettings(
          pushNotifications: settings.pushNotifications,
          onlineStatus: settings.onlineStatus,
          showInSearch: value,
          autoRechargeCoins: settings.autoRechargeCoins,
        );
      case 'auto_recharge_coins':
        return _CustomerSettings(
          pushNotifications: settings.pushNotifications,
          onlineStatus: settings.onlineStatus,
          showInSearch: settings.showInSearch,
          autoRechargeCoins: value,
        );
      default:
        throw ArgumentError.value(key, 'key', 'Unknown customer setting');
    }
  }

  void _apply(_CustomerSettings settings) {
    pushNotifications.value = settings.pushNotifications;
    onlineStatus.value = settings.onlineStatus;
    showInSearch.value = settings.showInSearch;
    autoRechargeCoins.value = settings.autoRechargeCoins;
  }

  void _logResponse(
    String operation,
    String url, {
    required int? statusCode,
    required Object? responseBody,
    Object? requestBody,
  }) {
    print('[$operation] URL: $url');
    if (requestBody != null) {
      print('[$operation] Request body: $requestBody');
    }
    print('[$operation] Status code: $statusCode');
    print('[$operation] Response body: $responseBody');
  }
}
