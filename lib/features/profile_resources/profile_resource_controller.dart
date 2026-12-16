import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/api_endpoints.dart';
import '../../core/services/session_service.dart';

enum ProfileResource { termsAndConditions, faqs, privacyPolicy, tags }

extension ProfileResourceDetails on ProfileResource {
  String get title {
    switch (this) {
      case ProfileResource.termsAndConditions:
        return 'Terms & Conditions';
      case ProfileResource.faqs:
        return 'FAQs';
      case ProfileResource.privacyPolicy:
        return 'Privacy Policy';
      case ProfileResource.tags:
        return 'Tags';
    }
  }

  IconData get icon {
    switch (this) {
      case ProfileResource.termsAndConditions:
        return Icons.description_outlined;
      case ProfileResource.faqs:
        return Icons.help_outline_rounded;
      case ProfileResource.privacyPolicy:
        return Icons.privacy_tip_outlined;
      case ProfileResource.tags:
        return Icons.sell_outlined;
    }
  }

  String get url {
    switch (this) {
      case ProfileResource.termsAndConditions:
        return ApiEndpoints.termsAndConditionsUrl;
      case ProfileResource.faqs:
        return ApiEndpoints.faqsUrl;
      case ProfileResource.privacyPolicy:
        return ApiEndpoints.privacyPolicyUrl;
      case ProfileResource.tags:
        return ApiEndpoints.tagsUrl;
    }
  }

  String get emptyMessage {
    switch (this) {
      case ProfileResource.termsAndConditions:
        return 'No terms and conditions are available.';
      case ProfileResource.faqs:
        return 'No frequently asked questions are available.';
      case ProfileResource.privacyPolicy:
        return 'No privacy policy is available.';
      case ProfileResource.tags:
        return 'No tags are available.';
    }
  }

  String get routeName {
    switch (this) {
      case ProfileResource.termsAndConditions:
        return '/terms-and-conditions';
      case ProfileResource.faqs:
        return '/faqs';
      case ProfileResource.privacyPolicy:
        return '/privacy-policy';
      case ProfileResource.tags:
        return '/profile-tags';
    }
  }
}

class ProfileResourceController extends GetxController {
  ProfileResourceController(this.resource);

  final ProfileResource resource;
  final GetConnect _connect = GetConnect();
  final items = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    loadItems();
  }

  Future<void> loadItems() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final token = await SessionService.getToken();
      final response = await _connect.get(
        resource.url,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to load ${resource.title.toLowerCase()} '
          '(HTTP ${response.statusCode ?? 'unknown'}).',
        );
      }

      final records = _readRecords(response.body);
      items.assignAll(records.where((record) => record['status'] != false));
    } catch (error) {
      errorMessage.value =
          'Could not load ${resource.title.toLowerCase()}. '
          'Please try again.';
      Get.snackbar(
        'Unable to load ${resource.title}',
        error.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  List<Map<String, dynamic>> _readRecords(dynamic body) {
    dynamic data = body;
    if (data is Map) {
      data = data['data'] ?? data['results'];
    }
    if (data is! List) {
      throw const FormatException('Expected a list in the API response.');
    }

    return data.map((record) {
      if (record is! Map) {
        throw const FormatException('An API record was not an object.');
      }
      return Map<String, dynamic>.from(record);
    }).toList();
  }
}
