import 'package:get/get.dart';
import '../api_endpoints.dart';
import '../base_url.dart';
import 'session_service.dart';

class AppSettings {
  const AppSettings({
    required this.id,
    required this.appName,
    required this.logo,
    required this.favicon,
    required this.supportEmail,
    required this.supportNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String appName;
  final String logo;
  final String favicon;
  final String supportEmail;
  final String supportNumber;
  final String createdAt;
  final String updatedAt;

  factory AppSettings.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('App settings response is not an object');
    }

    final json = Map<String, Object?>.from(value);
    return AppSettings(
      id: _readInt(json['id'], 'id'),
      appName: _readString(json['app_name'], 'app_name'),
      logo: _readString(json['logo'], 'logo'),
      favicon: _readString(json['favicon'], 'favicon'),
      supportEmail: _readString(json['support_email'], 'support_email'),
      supportNumber: _readString(json['support_number'], 'support_number'),
      createdAt: _readString(json['created_at'], 'created_at'),
      updatedAt: _readString(json['updated_at'], 'updated_at'),
    );
  }

  String get logoUrl => _assetUrl(logo);
  String get faviconUrl => _assetUrl(favicon);

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    throw FormatException('App settings $field must be an integer');
  }

  static String _readString(Object? value, String field) {
    if (value is String) return value;
    throw FormatException('App settings $field must be a string');
  }

  static String _assetUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    final baseUrl = Uri.parse(BaseUrl.baseUrl);
    return baseUrl.resolve(path).toString();
  }
}

class AppSettingsController extends GetxController {
  final settings = Rxn<AppSettings>();
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  final GetConnect _connect = GetConnect();

  String get appName => settings.value?.appName ?? '';

  @override
  void onInit() {
    super.onInit();
    _connect.timeout = const Duration(seconds: 20);
    fetchSettings();
  }

  Future<void> fetchSettings() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final token = await SessionService.getToken();
      final response = await _connect.get(
        ApiEndpoints.appSettingsUrl,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          response.body == null) {
        throw Exception(
          'App settings API returned status ${response.statusCode}',
        );
      }

      settings.value = AppSettings.fromJson(response.body);
    } on Exception catch (error) {
      errorMessage.value = 'Unable to load app settings. Please try again.';
      print('[APP_SETTINGS] Error: $error');
    } finally {
      isLoading.value = false;
    }
  }
}
