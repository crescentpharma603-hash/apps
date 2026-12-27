import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/app_constants.dart';
import '../../features/marketing_management/orders/presentation/my_orders_screen.dart';
import '../../helpers/di.dart';
import '../api_acess.dart';
import '../endpoints.dart';
import 'fcm_api.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  await FirebaseNotificationService.initializeForBackground();
  // When FCM sends only data (no system notification block), render it locally.
  if (message.notification == null && message.data.isNotEmpty) {
    await FirebaseNotificationService.showNotification(message);
  }
}

class FirebaseNotificationService {
  static const String _channelId = 'crescent_pharma_orders';
  static const String _channelName = 'Order Notifications';
  static const String _channelDescription =
      'Notifications when CRM updates or confirms your orders';

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static StreamSubscription<String>? _tokenRefreshSub;
  static WebSocket? _notificationSocket;
  static StreamSubscription<dynamic>? _socketSub;
  static Timer? _reconnectTimer;
  static bool _shouldKeepSocketAlive = false;
  static final Set<String> _recentDedupeKeys = <String>{};

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Permission.notification.request();
    } catch (_) {}

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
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
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );

    try {
      final NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          if (kDebugMode) {
            print('Foreground FCM received: ${message.data}');
          }
          showNotification(message);
          getOrdersCountRx.fetchCount().catchError((_) {});
        });

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          _handleNotificationRouting(
            json.encode(message.data),
            messageData: message.data,
          );
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseMessaging initialize skipped/failed: $e');
      }
    }
  }

  static Future<void> initializeForBackground() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );
    await _localNotificationsPlugin.initialize(initSettings);

    final platform = _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await platform?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  static Future<void> startForAuthenticatedUser() async {
    _shouldKeepSocketAlive = true;
    await generateAndSendToken();

    _tokenRefreshSub ??= _messaging.onTokenRefresh.listen((newToken) {
      if ((appData.read(kKeyIsLoggedIn) ?? false) == true) {
        FcmApi.sendToken(newToken);
      }
    });

    _connectNotificationSocket();
  }

  static Future<void> stopOnLogout() async {
    _shouldKeepSocketAlive = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _socketSub?.cancel();
    _socketSub = null;
    try {
      await _notificationSocket?.close();
    } catch (_) {}
    _notificationSocket = null;

    try {
      final String? token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await FcmApi.removeToken(token);
      }
    } catch (_) {}
  }

  static Future<void> _connectNotificationSocket() async {
    if (!_shouldKeepSocketAlive) return;
    if ((appData.read(kKeyIsLoggedIn) ?? false) != true) return;

    String? accessToken = appData.read(kKeyAccessToken)?.toString();
    if (accessToken == null || accessToken.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      accessToken = prefs.getString('access_token');
    }
    if (accessToken == null || accessToken.isEmpty) return;

    await _socketSub?.cancel();
    _socketSub = null;
    try {
      await _notificationSocket?.close();
    } catch (_) {}
    _notificationSocket = null;

    try {
      final uri = Uri.parse(baseUrl);
      final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
      final wsUrl = uri
          .replace(
            scheme: wsScheme,
            path: '/ws/notifications/',
            queryParameters: {'token': accessToken},
          )
          .toString();

      final socket = await WebSocket.connect(wsUrl);
      if (!_shouldKeepSocketAlive) {
        await socket.close();
        return;
      }
      _notificationSocket = socket;
      socket.pingInterval = const Duration(seconds: 25);

      _socketSub = socket.listen(
        (raw) {
          _handleSocketMessage(raw);
        },
        onError: (_) => _scheduleSocketReconnect(),
        onDone: _scheduleSocketReconnect,
        cancelOnError: true,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Notification WebSocket connect failed: $e');
      }
      _scheduleSocketReconnect();
    }
  }

  static void _scheduleSocketReconnect() {
    if (!_shouldKeepSocketAlive) return;
    if ((appData.read(kKeyIsLoggedIn) ?? false) != true) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 8), () {
      _connectNotificationSocket();
    });
  }

  static void _handleSocketMessage(dynamic raw) {
    try {
      final decoded = raw is String ? json.decode(raw) : raw;
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      final title = data['title']?.toString() ?? 'Order Update';
      final body = data['body']?.toString() ?? data['message']?.toString() ?? '';
      if (body.isEmpty) return;

      _showLocalNotification(
        title: title,
        body: body,
        data: data,
      );
      getOrdersCountRx.fetchCount().catchError((_) {});
    } catch (e) {
      if (kDebugMode) {
        print('Failed to parse notification socket message: $e');
      }
    }
  }

  static bool _shouldDedupe(Map<String, dynamic> data) {
    final orderId = data['order_id'] ?? data['orderId'];
    final status = data['status'];
    if (orderId == null || status == null) return false;
    final key = '$orderId:$status';
    if (_recentDedupeKeys.contains(key)) return true;
    _recentDedupeKeys.add(key);
    Timer(const Duration(seconds: 20), () {
      _recentDedupeKeys.remove(key);
    });
    return false;
  }

  static Future<void> showNotification(RemoteMessage message) async {
    final String title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Order Update';
    final String body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        message.data['message']?.toString() ??
        '';

    await _showLocalNotification(
      title: title,
      body: body,
      data: message.data,
      fallbackId: message.hashCode,
    );
  }

  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    required Map<String, dynamic> data,
    int? fallbackId,
  }) async {
    if (_shouldDedupe(data)) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    final orderIdInt = int.tryParse(
      (data['order_id'] ?? data['orderId'])?.toString() ?? '',
    );
    final int notificationId =
        orderIdInt ?? fallbackId ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _localNotificationsPlugin.show(
      notificationId,
      title,
      body,
      platformDetails,
      payload: json.encode(data),
    );
  }

  static Future<void> generateAndSendToken() async {
    try {
      final String? token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        if (kDebugMode) {
          print('FCM Token Generated');
        }
        await FcmApi.sendToken(token);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error getting FCM token: $e');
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
        try {
          final decoded = json.decode(payload);
          if (decoded is Map) {
            data = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }

      final String? type = data['type']?.toString();
      final bool hasOrderRef =
          data.containsKey('order_id') || data.containsKey('orderId');

      if (type == 'order_status' || hasOrderRef) {
        Get.to(() => const MyOrdersScreen());
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error handling notification routing: $e');
      }
    }
  }

  static Future<void> handleInitialMessage() async {
    try {
      final RemoteMessage? initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationRouting(
          json.encode(initialMessage.data),
          messageData: initialMessage.data,
        );
      }
    } catch (_) {}
  }
}
