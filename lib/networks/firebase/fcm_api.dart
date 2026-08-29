import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../dio/dio.dart';
import '../endpoints.dart';

import 'package:firebase_messaging/firebase_messaging.dart';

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
      
      // If the backend throws a 400 because the token already exists (but is unlinked),
      // force delete the local token to get a brand new one and try again!
      if (e is DioException && e.response?.statusCode == 400) {
        if (kDebugMode) {
          print("Backend rejected token. Deleting local FCM token and retrying with a fresh one...");
        }
        try {
          await FirebaseMessaging.instance.deleteToken();
          String? newToken = await FirebaseMessaging.instance.getToken();
          if (newToken != null && newToken != token) {
            await sendToken(newToken); // Recursive call with new token
          }
        } catch (retryError) {
          if (kDebugMode) {
            print("Failed to retry token generation: $retryError");
          }
        }
      }
    }
  }
}
