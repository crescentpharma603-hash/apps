import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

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

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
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
            DioSingleton.instance.update(newAccessToken);

            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';

            final clonedResponse =
                await DioSingleton.instance.dio.fetch(opts);
            handler.resolve(clonedResponse);
            return;
          }
        } catch (e) {
          if (kDebugMode) {
            print('Token refresh failed: $e');
          }
        }
      }

      await _logout();
    }

    handler.next(err);
  }

  Future<void> _logout() async {
    await appData.write(kKeyIsLoggedIn, false);
    await appData.remove('refresh_token');
    await appData.remove(kKeyAccessToken);
    DioSingleton.instance.create();
    Get.offAllNamed(Routes.LOGIN);
  }
}
