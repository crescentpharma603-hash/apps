import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
// import 'package:marchant_apps/features/messenger/chat_detail/presentation/chat_screen.dart';
// import 'package:marchant_apps/features/messenger/shared/models/chat_models.dart';
import 'fcm_api.dart';

class FirebaseNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Request permission explicitly for Android 13+
    await Permission.notification.request();

    // Request permission for iOS and Firebase
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) {
        print('User granted permission');
      }

      // Initialize local notifications for foreground display
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _localNotificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (kDebugMode) {
            print("Local Notification clicked: ${response.payload}");
          }
          if (response.payload != null) {
            _handleNotificationRouting(response.payload!);
          }
        },
      );

      final platform = _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await platform?.createNotificationChannel(
        const AndroidNotificationChannel(
          'marchant_apps_channel_v2',
          'Marchant Apps Notifications',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );

      // Listen to foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          print("Foreground Message Received: ${message.notification?.title}");
        }

        EasyLoading.showToast("Received FCM: ${message.data}");

        showNotification(message);
      });

      // Handle message click when app is in background but opened
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (kDebugMode) {
          print("Message clicked: ${message.data}");
        }
        _handleNotificationRouting(
          message.data.toString(),
          messageData: message.data,
        );
      });
    } else {
      if (kDebugMode) {
        print('User declined or has not accepted permission');
      }
    }
  }

  // Initialize specifically for background isolates where we cannot request permissions
  static Future<void> initializeForBackground() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotificationsPlugin.initialize(initSettings);
  }

  static Future<void> showNotification(RemoteMessage message) async {
    // Only show local notification if it's a data-only message in the background,
    // or if we explicitly want to show it in foreground.
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'marchant_apps_channel_v2', // channel id
          'Marchant Apps Notifications', // channel name
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    String? title =
        message.notification?.title ??
        message.data['title'] ??
        message.data['title_'] ??
        "New Notification";
    String? body =
        message.notification?.body ??
        message.data['body'] ??
        message.data['message'] ??
        message.data['body_'] ??
        "";

    await _localNotificationsPlugin.show(
      message.hashCode,
      title,
      body,
      platformDetails,
      payload: json.encode(message.data),
    );
  }

  static Future<void> generateAndSendToken() async {
    try {
      String? token = await _messaging.getToken();
      if (token != null) {
        if (kDebugMode) {
          print("FCM Token Generated: $token");
        }
        await FcmApi.sendToken(token);

        // --- TEST LOCAL NOTIFICATION ---
        // Showing a test notification to verify the notification system is working
        try {
          await _localNotificationsPlugin.show(
            999,
            "Notification Test",
            "Local notifications are working perfectly on this device!",
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'marchant_apps_channel_v2',
                'Marchant Apps Notifications',
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
                enableVibration: true,
              ),
            ),
          );
        } catch (e) {
          if (kDebugMode) {
            print("Failed to show test notification: $e");
          }
        }
        // --- END TEST ---
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error getting FCM token: $e");
      }
    }
  }

  static void _handleNotificationRouting(
    String payload, {
    Map<String, dynamic>? messageData,
  }) {
    try {
      Map<String, dynamic> data = messageData ?? {};
      if (messageData == null) {
        // flutter_local_notifications passes the payload as a string
        // We assume it's JSON if we can decode it
        try {
          data = json.decode(payload);
        } catch (_) {
          // If it fails to parse, it might be a Map.toString(), but typically FCM payload is JSON if we passed json.encode
          // In our code we passed message.data.toString() which is a Dart Map string representation.
          // Since parsing Dart Map string is hard, we can just log it. If messageData is provided, we use that.
        }
      }

      String? type = data['type']?.toString();
      String? sessionIdStr = data['session_id']?.toString();
      String? senderIdStr = data['sender_id']?.toString();

      if (type == 'chat' && sessionIdStr != null) {
        int sessionId = int.parse(sessionIdStr);
        int senderId = int.tryParse(senderIdStr ?? '0') ?? 0;

        // Create a dummy session for routing
        // InboxSession dummySession = InboxSession(
        //   sessionId: sessionId,
        //   chatType: 'VENDOR',
        //   contactId: senderId,
        //   contactPhone: 'Unknown',
        //   contactRole: 'User',
        //   updatedAt: DateTime.now(),
        //   unreadCount: 0,
        // );

        // Get.to(() => ChatScreen(session: dummySession));
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error handling notification routing: $e");
      }
    }
  }

  static Future<void> handleInitialMessage() async {
    RemoteMessage? initialMessage = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationRouting(
        initialMessage.data.toString(),
        messageData: initialMessage.data,
      );
    }
  }
}
