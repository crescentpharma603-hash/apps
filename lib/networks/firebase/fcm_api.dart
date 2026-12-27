import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../dio/dio.dart';
import '../endpoints.dart';

class FcmApi {
  static Future<void> sendToken(String token) async {
    try {
      final response = await postHttp(
        Endpoints.fcmToken(),
        {
          "fcm_token": token,
          "device_type": Platform.isIOS ? "ios" : "android",
        },
      );
      if (kDebugMode) {
        print("FCM Token API Response: ${response.statusCode} - ${response.data}");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error sending FCM Token: $e");
      }

      if (e is DioException && e.response?.statusCode == 400) {
        try {
          await FirebaseMessaging.instance.deleteToken();
          final String? newToken = await FirebaseMessaging.instance.getToken();
          if (newToken != null && newToken != token) {
            await sendToken(newToken);
          }
        } catch (retryError) {
          if (kDebugMode) {
            print("Failed to retry token generation: $retryError");
          }
        }
      }
    }
  }

  static Future<void> removeToken(String token) async {
    try {
      await deleteHttp(
        Endpoints.fcmToken(),
        {"fcm_token": token},
      );
    } catch (e) {
      if (kDebugMode) {
        print("Error removing FCM Token: $e");
      }
    }
  }
}
