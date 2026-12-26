import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';

import '../exception_handler/data_source.dart';

final class Logger extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      log("= = = Dio Request = = =");
      log("${options.baseUrl}${options.path}");
    }
    return super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      log("= = = Dio Success Response = = =");
      log("${response.statusCode} ${response.requestOptions.path}");
      try {
        final encoded = json.encode(response.data);
        log(
          encoded.length > 2000
              ? "${encoded.substring(0, 2000)}...(truncated)"
              : encoded,
        );
      } catch (_) {}
    }

    return super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      log("= = = Dio Error Response = = =");
      log('Error Response: ${err.response}');
      log('Error Message: ${err.message}');
      log('Error Type: ${err.type}');
      log('Error: ${err.error}');
      log('Error Req option: ${err.requestOptions}');
      debugPrint(
        '🔴 Dio Error [${err.response?.statusCode}] ${err.requestOptions.method} '
        '${err.requestOptions.path}: ${err.response?.data ?? err.message}',
      );
    }
    ErrorHandler.handle(err).failure;
    return super.onError(err, handler);
  }
}
