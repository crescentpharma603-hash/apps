import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '/helpers/di.dart';
import '../../constants/app_constants.dart';
import '../endpoints.dart';
import 'log.dart';
import 'token_interceptor.dart';
import 'internet_interceptor.dart';

final class DioSingleton {
  static final DioSingleton _singleton = DioSingleton._internal();
  static CancelToken cancelToken = CancelToken();
  DioSingleton._internal();

  static DioSingleton get instance => _singleton;

  Dio? _dio;
  Dio get dio {
    if (_dio == null) {
      create();
    }
    return _dio!;
  }

  void create() {
    // ✅ FIX 1: Read saved token from storage on app start
    final String? savedToken = appData.read(kKeyAccessToken) as String?;

    Map<String, dynamic> headers = {
      NetworkConstants.ACCEPT: NetworkConstants.ACCEPT_TYPE,
      NetworkConstants.ACCEPT_LANGUAGE: appData.read(kKeyCountryCode) ?? "pt",
      NetworkConstants.APP_KEY: NetworkConstants.APP_KEY_VALUE,
    };

    // Inject token if it exists
    if (savedToken != null && savedToken.isNotEmpty) {
      headers[NetworkConstants.AUTHORIZATION] = "Bearer $savedToken";
    }

    BaseOptions options = BaseOptions(
      baseUrl: url!,
      connectTimeout: const Duration(milliseconds: 100000),
      receiveTimeout: const Duration(milliseconds: 100000),
      responseType: ResponseType.json,
      headers: headers,
    );

    _dio = Dio(options)
      ..interceptors.add(Logger())
      ..interceptors.add(TokenInterceptor())
      ..interceptors.add(InternetInterceptor());
  }

  void update(String auth) {
    if (kDebugMode) print("Dio update - Token refreshed");

    // ✅ FIX 2: DO NOT recreate Dio. Just update the headers on the existing instance.
    // Recreating it drops interceptors and breaks in-flight requests.
    if (_dio != null) {
      _dio!.options.headers[NetworkConstants.AUTHORIZATION] = "Bearer $auth";
    } else {
      create();
      _dio!.options.headers[NetworkConstants.AUTHORIZATION] = "Bearer $auth";
    }
  }

  void updateLanguage(String countryCode) {
    if (kDebugMode) print("Dio update language: $countryCode");

    if (_dio != null) {
      _dio!.options.headers[NetworkConstants.ACCEPT_LANGUAGE] = countryCode;
      // ✅ FIX 3: Removed the trailing space that was causing 401s!
      final token = appData.read(kKeyAccessToken) as String?;
      if (token != null && token.isNotEmpty) {
        _dio!.options.headers[NetworkConstants.AUTHORIZATION] = "Bearer $token";
      }
    }
  }
}

// Helper functions remain exactly the same
Future<Response> postHttp(String path, [dynamic data]) =>
    DioSingleton.instance.dio.post(path, data: data, cancelToken: DioSingleton.cancelToken);

Future<Response> putHttp(String path, [dynamic data]) =>
    DioSingleton.instance.dio.put(path, data: data, cancelToken: DioSingleton.cancelToken);

Future<Response> getHttp(String path, [dynamic data]) =>
    DioSingleton.instance.dio.get(path, cancelToken: DioSingleton.cancelToken);

Future<Response> deleteHttp(String path, [dynamic data]) =>
    DioSingleton.instance.dio.delete(path, data: data, cancelToken: DioSingleton.cancelToken);

Future<Response> patchHttp(String path, [dynamic data]) =>
    DioSingleton.instance.dio.patch(path, data: data, cancelToken: DioSingleton.cancelToken);