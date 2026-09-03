import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../internet_checker/internet_controller.dart';

class InternetInterceptor extends Interceptor {
  @override
  void onRequest(
      RequestOptions options,
      RequestInterceptorHandler handler,
      ) async {
    // Try to find the InternetController, skip check if not registered
    if (!Get.isRegistered<InternetController>()) {
      handler.next(options);
      return;
    }

    final internetController = Get.find<InternetController>();

    // Allow login/refresh token requests even when offline check is pending
    final path = options.path.toLowerCase();
    final isAuthEndpoint = path.contains('/api/auth/login/') ||
        path.contains('/api/auth/refresh/');

    if (isAuthEndpoint) {
      handler.next(options);
      return;
    }

    // Block request if no internet connection
    if (!internetController.isConnected) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'No internet connection. Please check your network.',
          error: 'No internet connection',
        ),
      );
      return;
    }

    handler.next(options);
  }
}