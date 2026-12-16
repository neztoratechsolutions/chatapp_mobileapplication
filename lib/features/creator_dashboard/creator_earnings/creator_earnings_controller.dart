import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api_endpoints.dart';
import '../../../core/services/api_response_logger.dart';
import '../../../core/services/session_service.dart';

class CreatorEarningsController extends GetxController {
  final selectedTab = 'Earnings'.obs;
  final isLoading = false.obs;
  final isWithdrawing = false.obs;
  final hasLoaded = false.obs;
  final errorMessage = ''.obs;
  final totalEarned = 0.0.obs;
  final giftEarnings = 0.0.obs;
  final withdrawalAmount = 0.0.obs;
  final availablePayout = 0.0.obs;
  final withdrawalHistory = <Map<String, dynamic>>[].obs;

  final GetConnect _connect = GetConnect(timeout: const Duration(seconds: 30));

  @override
  void onInit() {
    super.onInit();
    fetchEarnings();
  }

  Future<void> fetchEarnings() async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final userId = await _currentUserId();
      if (userId <= 0) {
        errorMessage.value = 'Please log in to view your earnings.';
        return;
      }

      final url = ApiEndpoints.creatorEarningsUrl(userId);
      final headers = await _authHeaders();
      debugPrint('[CREATOR EARNINGS API] Request Method: GET');
      debugPrint('[CREATOR EARNINGS API] Endpoint: $url');

      final response = await _connect.get(url, headers: headers);
      debugPrint(
        '[CREATOR EARNINGS API] Response Code: ${response.statusCode}',
      );
      debugPrint('[CREATOR EARNINGS API] Response Body: ${response.body}');

      if (!response.isOk) {
        errorMessage.value =
            _responseMessage(response.body) ??
            'Earnings API failed (${response.statusCode ?? 'no response'}).';
        return;
      }

      final responseData = _readObject(response.body, 'response');
      final data = _readObject(responseData['data'] ?? responseData, 'data');
      final history = _readWithdrawalHistory(data['withdrawal_history']);

      totalEarned.value = _readAmount(data['total_earned'], 'total_earned');
      giftEarnings.value = _readAmount(data['gift_earnings'], 'gift_earnings');
      withdrawalAmount.value = _readAmount(
        data['withdrawal_amount'],
        'withdrawal_amount',
      );
      availablePayout.value = _readAmount(
        data['available_payout'],
        'available_payout',
      );
      withdrawalHistory.assignAll(history);
      hasLoaded.value = true;
    } on FormatException catch (error) {
      errorMessage.value = 'The earnings API returned invalid data.';
      debugPrint('[CREATOR EARNINGS API] Invalid response: $error');
    } catch (error) {
      errorMessage.value = 'Unable to load earnings. Please try again.';
      debugPrint('[CREATOR EARNINGS API] Request failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> withdrawPayout(double amount) async {
    if (isWithdrawing.value) return;
    if (!amount.isFinite || amount <= 0) {
      _showMessage('Invalid amount', 'Enter an amount greater than zero.');
      return;
    }
    if (amount > availablePayout.value) {
      _showMessage(
        'Invalid amount',
        'Amount cannot exceed your available payout.',
      );
      return;
    }

    isWithdrawing.value = true;
    try {
      final userId = await _currentUserId();
      if (userId <= 0) {
        _showMessage('Sign in required', 'Please log in to request a payout.');
        return;
      }

      final url = ApiEndpoints.earningsWithdrawalUrl(userId, amount);
      final headers = await _authHeaders();
      debugPrint('[EARNINGS WITHDRAW API] Request Method: POST');
      debugPrint('[EARNINGS WITHDRAW API] Endpoint: $url');
      debugPrint('[EARNINGS WITHDRAW API] Request Amount: $amount');

      final response = await _connect.post(url, null, headers: headers);
      logApiResponse(
        tag: 'EARNINGS WITHDRAW API',
        statusCode: response.statusCode,
        body: response.body,
      );

      if (!response.isOk) {
        _showMessage(
          'Withdrawal failed',
          _responseMessage(response.body) ??
              'Withdrawal API failed (${response.statusCode ?? 'no response'}).',
        );
        return;
      }

      _showMessage(
        'Withdrawal requested',
        _responseMessage(response.body) ?? 'Your request was submitted.',
      );
      await fetchEarnings();
    } catch (error) {
      debugPrint('[EARNINGS WITHDRAW API] Request failed: $error');
      _showMessage('Withdrawal failed', 'Please try again.');
    } finally {
      isWithdrawing.value = false;
    }
  }

  Future<int> _currentUserId() async {
    final userId = await SessionService.getUserId();
    return userId > 0 ? userId : SessionService.cachedUserId;
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await SessionService.getToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _readObject(Object? value, String field) {
    if (value is! Map) {
      throw FormatException('$field must be an object');
    }
    return Map<String, dynamic>.from(value);
  }

  double _readAmount(Object? value, String field) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (amount == null || !amount.isFinite) {
      throw FormatException('$field must be a finite number');
    }
    return amount;
  }

  List<Map<String, dynamic>> _readWithdrawalHistory(Object? value) {
    if (value is! List) {
      throw const FormatException('withdrawal_history must be a list');
    }
    return value
        .map((entry) => _readObject(entry, 'withdrawal history item'))
        .toList();
  }

  String? _responseMessage(Object? body) {
    if (body is! Map) return null;
    final message = body['message'] ?? body['detail'] ?? body['error'];
    final text = message?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  String formatCurrency(num amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '₹$whole.${parts[1]}';
  }

  void _showMessage(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF17132F),
      colorText: Colors.white,
    );
  }

  void changeTab(String tabName) {
    if (tabName == 'Dashboard') {
      Get.offNamed('/creator-dashboard');
    } else if (tabName == 'Profile Setup') {
      Get.offNamed('/profile-setup');
    } else if (tabName == 'KYC') {
      Get.offNamed('/kyc-verify');
    } else if (tabName == 'Gallery') {
      Get.offNamed('/creator-gallery');
    } else if (tabName == 'Pricing') {
      Get.offNamed('/creator-pricing');
    } else if (tabName == 'Gifts') {
      Get.offNamed('/gifts-received');
    } else if (tabName == 'Inbox') {
      Get.offNamed('/inbox');
    } else {
      selectedTab.value = tabName;
    }
  }
}
