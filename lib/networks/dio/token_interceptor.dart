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
    // ✅ FIX 1: Ignore network errors (don't logout on offline/blips)
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        err.response == null) {
      handler.next(err);
      return;
    }

    if (err.response?.statusCode == 401) {
      final path = err.requestOptions.path;

      // ✅ FIX 2: NEVER intercept auth endpoints (prevents infinite loops)
      if (path.contains('/auth/login') || path.contains('/auth/refresh') || path.contains('/login')) {
        handler.next(err);
        return;
      }

      final requestId = err.requestOptions.hashCode.toString();
      final retries = _retryCount[requestId] ?? 0;

      if (retries >= maxRetries) {
        if (kDebugMode) print('Max retries reached, forcing logout');
        _retryCount.remove(requestId);
        await _logout();
        handler.next(err);
        return;
      }

      final refreshToken = appData.read('refresh_token') as String?;

      if (refreshToken != null) {
        try {
          if (kDebugMode) print('Attempting token refresh...');
          final response = await _refreshDio.post(
            Endpoints.refreshToken(),
            data: {"refresh": refreshToken},
          );

          if (response.statusCode == 200 && response.data['access'] != null) {
            final newAccessToken = response.data['access'] as String;
            await appData.write(kKeyAccessToken, newAccessToken);

            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('access_token', newAccessToken);

            // This now safely updates headers without recreating Dio
            DioSingleton.instance.update(newAccessToken);

            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';

            _retryCount[requestId] = retries + 1;

            if (kDebugMode) print('Token refresh successful, retrying...');
            final clonedResponse = await DioSingleton.instance.dio.fetch(opts);

            _retryCount.remove(requestId);
            handler.resolve(clonedResponse);
            return;
          }
        } catch (e) {
          if (kDebugMode) print('Token refresh failed: $e');
          _retryCount.remove(requestId);

          // If refresh token itself is expired (401), force logout immediately
          if (e is DioException && e.response?.statusCode == 401) {
            await _logout();
            handler.next(err);
            return;
          }
        }
      }

      // Only logout if refresh completely failed or no refresh token exists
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