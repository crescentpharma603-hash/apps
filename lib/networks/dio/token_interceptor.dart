import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/app_constants.dart';
import '../../helpers/di.dart';
import '../../route/app_pages.dart';
import '../endpoints.dart';
import 'dio.dart';

class TokenInterceptor extends Interceptor {
  final Dio _refreshDio = Dio(BaseOptions(
    baseUrl: url!,
    connectTimeout: const Duration(milliseconds: 100000),
    receiveTimeout: const Duration(milliseconds: 100000),
    headers: {
      NetworkConstants.ACCEPT: NetworkConstants.ACCEPT_TYPE,
      NetworkConstants.ACCEPT_LANGUAGE:
      appData.read(kKeyCountryCode) ?? "pt",
      NetworkConstants.APP_KEY: NetworkConstants.APP_KEY_VALUE,
    },
  ));

  // Track retry attempts per request to prevent infinite loops
  final Map<String, int> _retryCount = {};
  static const int maxRetries = 2;

  // Prevent multiple simultaneous logout calls
  bool _isLoggingOut = false;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final requestId = err.requestOptions.hashCode.toString();

    if (err.response?.statusCode == 401) {
      // Check retry limit
      final retries = _retryCount[requestId] ?? 0;
      if (retries >= maxRetries) {
        if (kDebugMode) {
          print('Max retries reached for request, forcing logout');
        }
        _retryCount.remove(requestId);
        await _logout();
        handler.next(err);
        return;
      }

      final refreshToken = appData.read('refresh_token') as String?;

      if (refreshToken != null) {
        try {
          final response = await _refreshDio.post(
            Endpoints.refreshToken(),
            data: {"refresh": refreshToken},
          );

          if (response.statusCode == 200 && response.data['access'] != null) {
            final newAccessToken = response.data['access'] as String;
            appData.write(kKeyAccessToken, newAccessToken);

            // Also update SharedPreferences for background service
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('access_token', newAccessToken);

            DioSingleton.instance.update(newAccessToken);

            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';

            // Increment retry count
            _retryCount[requestId] = retries + 1;

            final clonedResponse =
            await DioSingleton.instance.dio.fetch(opts);

            // Clean up retry count on success
            _retryCount.remove(requestId);

            handler.resolve(clonedResponse);
            return;
          }
        } catch (e) {
          if (kDebugMode) {
            print('Token refresh failed: $e');
          }
          _retryCount.remove(requestId);
        }
      }

      await _logout();
    }

    handler.next(err);
  }

  Future<void> _logout() async {
    // Prevent multiple simultaneous logout calls
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      // Clear GetStorage
      await appData.write(kKeyIsLoggedIn, false);
      await appData.remove('refresh_token');
      await appData.remove(kKeyAccessToken);
      await appData.remove(kKeyUserID);
      await appData.remove(kKeyUserName);

      // Clear SharedPreferences (for background service)
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('refresh_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.setBool('is_logged_in', false);

      // Reset Dio instance
      DioSingleton.instance.create();

      // Clear retry tracking
      _retryCount.clear();

      // Navigate to login
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      if (kDebugMode) {
        print('Logout error: $e');
      }
    } finally {
      _isLoggingOut = false;
    }
  }
}