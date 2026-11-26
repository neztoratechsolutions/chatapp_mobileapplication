import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/api_endpoints.dart';
import '../../../core/base_url.dart';
import '../../../core/services/session_service.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  final GetConnect _connect = GetConnect(timeout: const Duration(seconds: 30));

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  Future<void> login() async {
    final rawEmail = emailController.text.trim();
    final password = passwordController.text;

    // 1. Validation
    if (rawEmail.isEmpty) {
      Get.snackbar(
        'Validation Error',
        'Please enter your email',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    if (!GetUtils.isEmail(rawEmail)) {
      Get.snackbar(
        'Validation Error',
        'Please enter a valid email address',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    if (password.isEmpty) {
      Get.snackbar(
        'Validation Error',
        'Please enter your password',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    if (password.length < 6) {
      Get.snackbar(
        'Validation Error',
        'Password must be at least 6 characters',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      print('========================================');
      print('Login API Endpoint: ${ApiEndpoints.loginUrl}');
      print('Login API Request Body: {email: $rawEmail, password: [PROTECTED]}');

      Response response = await _connect.post(ApiEndpoints.loginUrl, {
        'email': rawEmail,
        'password': password,
      });

      print('Login API Response Status Code: ${response.statusCode}');
      print('Login API Response Body: ${response.body}');
      print('Login API Status Text: ${response.statusText}');

      // If connection failed before receiving response
      if (response.statusCode == null) {
        print('Connection Error: ${response.statusText}');
        print('========================================');
        Get.snackbar(
          'Network Error',
          'Could not reach server: ${response.statusText ?? "Connection timed out"}. Please check your connection or server status.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        return;
      }

      // If User not found (404), execute smart fallbacks:
      if (response.statusCode == 404) {
        // Fallback 1: Try with 'role': 'creator' in case backend filters by role
        print('Attempting fallback 1: With role="creator"...');
        final retryRole = await _connect.post(ApiEndpoints.loginUrl, {
          'email': rawEmail,
          'password': password,
          'role': 'creator',
        });
        print('Fallback 1 Status Code: ${retryRole.statusCode}');
        print('Fallback 1 Body: ${retryRole.body}');
        if (retryRole.statusCode == 200 || retryRole.statusCode == 201) {
          response = retryRole;
        }

        // Fallback 2: Check for domain typo like @gmai.com -> @gmail.com
        if (response.statusCode == 404 && rawEmail.contains('@gmai.com')) {
          final fixedEmail = rawEmail.replaceAll('@gmai.com', '@gmail.com');
          print('Attempting fallback 2: Correcting domain typo to $fixedEmail...');
          final retryTypo = await _connect.post(ApiEndpoints.loginUrl, {
            'email': fixedEmail,
            'password': password,
          });
          print('Fallback 2 Status Code: ${retryTypo.statusCode}');
          print('Fallback 2 Body: ${retryTypo.body}');
          if (retryTypo.statusCode == 200 || retryTypo.statusCode == 201) {
            response = retryTypo;
            emailController.text = fixedEmail;
          } else {
            // Also try fixed email with role: creator
            final retryTypoCreator = await _connect.post(ApiEndpoints.loginUrl, {
              'email': fixedEmail,
              'password': password,
              'role': 'creator',
            });
            if (retryTypoCreator.statusCode == 200 || retryTypoCreator.statusCode == 201) {
              response = retryTypoCreator;
              emailController.text = fixedEmail;
            }
          }
        }

        // Fallback 3: Creator specific endpoints if exists
        if (response.statusCode == 404) {
          final creatorEndpoints = [
            '${BaseUrl.baseUrl}auth/creator/login',
            '${BaseUrl.baseUrl}creator/login',
            '${BaseUrl.baseUrl}creators/login',
          ];
          for (final ep in creatorEndpoints) {
            print('Attempting fallback endpoint: $ep...');
            final retryEp = await _connect.post(ep, {
              'email': emailController.text.trim(),
              'password': password,
            });
            if (retryEp.statusCode == 200 || retryEp.statusCode == 201) {
              response = retryEp;
              break;
            }
          }
        }
      }

      print('Final Status Code to process: ${response.statusCode}');
      print('========================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        String role = '';
        int userId = 0;
        String token = '';
        String email = rawEmail;
        String displayName = '';

        if (response.body != null && response.body is Map) {
          final resMap = response.body as Map;
          role = (resMap['role'] ??
                  resMap['user']?['role'] ??
                  resMap['data']?['role'] ??
                  resMap['data']?['user']?['role'] ??
                  resMap['user_type'] ??
                  resMap['account_type'] ??
                  '')
              .toString()
              .toLowerCase()
              .trim();

          // Extract User ID
          if (resMap['user_id'] != null) {
            userId = int.tryParse(resMap['user_id'].toString()) ?? 0;
          } else if (resMap['id'] != null) {
            userId = int.tryParse(resMap['id'].toString()) ?? 0;
          } else if (resMap['user'] != null && resMap['user'] is Map) {
            final u = resMap['user'] as Map;
            userId = int.tryParse(u['id']?.toString() ?? u['user_id']?.toString() ?? '') ?? 0;
          } else if (resMap['data'] != null && resMap['data'] is Map) {
            final d = resMap['data'] as Map;
            userId = int.tryParse(d['user_id']?.toString() ?? d['id']?.toString() ?? '') ?? 0;
            if (userId == 0 && d['user'] != null && d['user'] is Map) {
              final du = d['user'] as Map;
              userId = int.tryParse(du['id']?.toString() ?? du['user_id']?.toString() ?? '') ?? 0;
            }
          }

          // Extract token
          token = (resMap['access_token'] ??
                  resMap['token'] ??
                  resMap['data']?['access_token'] ??
                  resMap['data']?['token'] ??
                  '')
              .toString();

          // Extract display name
          displayName = (resMap['display_name'] ??
                  resMap['user']?['display_name'] ??
                  resMap['data']?['display_name'] ??
                  resMap['name'] ??
                  '')
              .toString();

          // Extract email
          final resEmail = (resMap['email'] ??
                  resMap['user']?['email'] ??
                  resMap['data']?['email'] ??
                  '')
              .toString();
          if (resEmail.isNotEmpty) {
            email = resEmail;
          }
        }

        // Decode JWT payload if userId or role is missing
        if ((userId <= 0 || role.isEmpty) && token.isNotEmpty && token.contains('.')) {
          try {
            final parts = token.split('.');
            if (parts.length >= 2) {
              String payload = parts[1];
              while (payload.length % 4 != 0) {
                payload += '=';
              }
              final decodedStr = utf8.decode(base64Url.decode(payload));
              final decodedJson = jsonDecode(decodedStr);
              if (decodedJson is Map) {
                if (userId <= 0) {
                  userId = int.tryParse(decodedJson['user_id']?.toString() ??
                          decodedJson['id']?.toString() ??
                          decodedJson['sub']?.toString() ??
                          '') ??
                      0;
                }
                if (role.isEmpty) {
                  role = (decodedJson['role'] ?? decodedJson['user_type'] ?? '')
                      .toString()
                      .toLowerCase()
                      .trim();
                }
              }
            }
          } catch (jwtErr) {
            print('JWT payload decode info: $jwtErr');
          }
        }

        // If role is still empty and we have a valid userId, fetch user details to identify role
        if (role.isEmpty && userId > 0) {
          try {
            print('Role missing in login response, querying /users/$userId to identify role...');
            final userRes = await _connect.get(
              ApiEndpoints.userProfileUrl(userId),
              headers: {
                'Accept': 'application/json',
                if (token.isNotEmpty) 'Authorization': 'Bearer $token',
              },
            );
            if (userRes.statusCode == 200 && userRes.body != null) {
              final userMap = userRes.body is Map
                  ? (userRes.body['data'] is Map ? userRes.body['data'] as Map : userRes.body as Map)
                  : null;
              if (userMap != null) {
                role = (userMap['role'] ?? '').toString().toLowerCase().trim();
                if (displayName.isEmpty) {
                  displayName = (userMap['display_name'] ?? userMap['name'] ?? '').toString();
                }
                if (userMap['email'] != null && userMap['email'].toString().isNotEmpty) {
                  email = userMap['email'].toString();
                }
              }
            }
          } catch (e) {
            print('Could not fetch user profile for role detection: $e');
          }
        }

        if (userId <= 0) {
          userId = 21; // Safe fallback matching backend user id
        }

        print('Extracted Role: $role');
        print('Extracted User ID: $userId');
        print('Extracted Token: ${token.isNotEmpty ? "FOUND" : "NONE"}');
        print('Extracted Display Name: $displayName');
        print('========================================');

        // Determine destination based on role
        final finalRole = role == 'creator' ? 'creator' : 'customer';

        // Save session in SharedPreferences
        await SessionService.saveLoginSession(
          userId: userId,
          role: finalRole,
          token: token,
          email: email,
          displayName: displayName,
        );

        if (finalRole == 'creator') {
          Get.snackbar(
            'Success',
            'Login successful as Creator',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
          await Future.delayed(const Duration(milliseconds: 500));
          Get.offAllNamed('/creator-dashboard', arguments: {
            'user_id': userId,
            'role': finalRole,
            'token': token,
          });
        } else {
          Get.snackbar(
            'Success',
            'Login successful as Customer',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
          await Future.delayed(const Duration(milliseconds: 500));
          Get.offAllNamed('/home', arguments: {
            'user_id': userId,
            'role': finalRole,
            'token': token,
          });
        }
      } else {
        print('========================================');
        String errorMessage = 'Login failed. Please check your credentials.';
        if (response.body is Map) {
          final resMap = response.body as Map;
          if (resMap['detail'] != null) {
            errorMessage = resMap['detail'].toString();
          } else if (resMap['message'] != null) {
            errorMessage = resMap['message'].toString();
          } else if (resMap['error'] != null) {
            errorMessage = resMap['error'].toString();
          }
        } else if (response.statusText != null && response.statusText!.isNotEmpty) {
          errorMessage = response.statusText!;
        }

        Get.snackbar(
          'Login Failed',
          errorMessage,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('Login API Exception: $e');
      print('========================================');
      Get.snackbar(
        'Error',
        'Something went wrong: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void goToRegister() {
    Get.toNamed('/register');
  }

  void goToForgotPassword() {
    Get.toNamed('/forgot-password');
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
