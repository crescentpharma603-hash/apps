import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart' hide Response;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/app_constants.dart';
import '../../features/marketing_management/orders/presentation/my_orders_screen.dart';
import '../../helpers/di.dart';
import '../api_acess.dart';
import '../dio/dio.dart';
import '../endpoints.dart';
import 'fcm_api.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  await FirebaseNotificationService.initializeForBackground();
  if (message.notification == null && message.data.isNotEmpty) {
    await FirebaseNotificationService.showNotification(message);
  }
}

class FirebaseNotificationService {
  static const String channelId = 'crescent_pharma_orders_v2';
  static const String channelName = 'Order Notifications';
  static const String channelDescription =
      'Notifications with sound when CRM updates or confirms your orders';
  static const String _knownStatusesKey = 'known_order_statuses_json';
  static const String _notifiedOrderKeysPref = 'notified_order_status_keys';

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static bool _permissionRequestedInUi = false;
  static StreamSubscription<String>? _tokenRefreshSub;
  static WebSocket? _notificationSocket;
  static StreamSubscription<dynamic>? _socketSub;
  static Timer? _reconnectTimer;
  static Timer? _orderPollTimer;
  static bool _shouldKeepAlive = false;
  static bool _isPollingOrders = false;
  static final Set<String> _recentDedupeKeys = <String>{};

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        showBadge: true,
      );

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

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
    await platform?.createNotificationChannel(_androidChannel);

    try {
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
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseMessaging initialize skipped/failed: $e');
      }
    }
  }

  /// Must be called after the Activity UI is attached so Android 13+ can show
  /// the runtime notification permission prompt.
  static Future<void> ensureNotificationPermission() async {
    if (_permissionRequestedInUi) return;
    _permissionRequestedInUi = true;

    try {
      if (Platform.isAndroid) {
        final status = await Permission.notification.status;
        if (!status.isGranted) {
          await Permission.notification.request();
        }
        final androidImpl = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidImpl?.requestNotificationsPermission();
      }
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Notification permission request failed: $e');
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
    await platform?.createNotificationChannel(_androidChannel);
  }

  static Future<void> startForAuthenticatedUser() async {
    _shouldKeepAlive = true;
    await generateAndSendToken();

    _tokenRefreshSub ??= _messaging.onTokenRefresh.listen((newToken) {
      if ((appData.read(kKeyIsLoggedIn) ?? false) == true) {
        FcmApi.sendToken(newToken);
      }
    });

    _connectNotificationSocket();
    _startOrderPolling();
  }

  static Future<void> onAppResumed() async {
    if ((appData.read(kKeyIsLoggedIn) ?? false) != true) return;
    _shouldKeepAlive = true;
    if (_notificationSocket == null ||
        _notificationSocket!.readyState != WebSocket.open) {
      _connectNotificationSocket();
    }
    await checkOrderStatusUpdates();
  }

  static Future<void> stopOnLogout() async {
    _shouldKeepAlive = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _orderPollTimer?.cancel();
    _orderPollTimer = null;
    await _socketSub?.cancel();
    _socketSub = null;
    try {
      await _notificationSocket?.close();
    } catch (_) {}
    _notificationSocket = null;
    _recentDedupeKeys.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_knownStatusesKey);
      await prefs.remove(_notifiedOrderKeysPref);
    } catch (_) {}

    try {
      final String? token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await FcmApi.removeToken(token);
      }
    } catch (_) {}
  }

  static void _startOrderPolling() {
    _orderPollTimer?.cancel();
    // Initial check + periodic fallback every 15s while app is active.
    checkOrderStatusUpdates();
    _orderPollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      checkOrderStatusUpdates();
    });
  }

  /// Checks `/api/customer-orders/my-orders/` for CRM status transitions and
  /// triggers a local sound notification if an order was confirmed/updated
  /// while WebSocket or FCM could not reach the device.
  static Future<void> checkOrderStatusUpdates({Dio? customDio}) async {
    if (_isPollingOrders) return;
    _isPollingOrders = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool isLoggedIn =
          (appData.read(kKeyIsLoggedIn) ?? prefs.getBool('is_logged_in') ?? false) ==
          true;
      if (!isLoggedIn) return;

      final Response response = customDio != null
          ? await customDio.get('${Endpoints.myOrders()}?page=1&page_size=25')
          : await getHttp('${Endpoints.myOrders()}?page=1&page_size=25');

      if (response.statusCode != 200) return;

      final body = response.data;
      List<dynamic> rawOrders = [];
      if (body is List) {
        rawOrders = body;
      } else if (body is Map) {
        final inner = body['data'] ?? body['results'];
        if (inner is List) rawOrders = inner;
      }
      if (rawOrders.isEmpty) return;

      final String? prevRaw = prefs.getString(_knownStatusesKey);
      final Map<String, String> previousMap = {};
      if (prevRaw != null && prevRaw.isNotEmpty) {
        final decoded = json.decode(prevRaw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            previousMap[k.toString()] = v.toString();
          });
        }
      }

      final Map<String, String> updatedMap = Map<String, String>.from(previousMap);
      final bool hadBaseline = prevRaw != null;

      for (final rawOrder in rawOrders) {
        if (rawOrder is! Map) continue;
        final orderId = rawOrder['id']?.toString();
        final status = rawOrder['status']?.toString().toUpperCase();
        if (orderId == null || status == null || status == 'DRAFT') continue;

        final prevStatus = previousMap[orderId];
        updatedMap[orderId] = status;

        if (hadBaseline &&
            prevStatus != null &&
            prevStatus != status &&
            const {'CONFIRMED', 'PROCESSING', 'SHIPPED', 'DELIVERED', 'CANCELLED'}
                .contains(status)) {
          final orderNo =
              rawOrder['orderNumber']?.toString() ??
              rawOrder['order_number']?.toString() ??
              '#$orderId';
          String customerName = '';
          final rawCust = rawOrder['customer'];
          if (rawCust is Map && rawCust['name'] != null) {
            customerName = rawCust['name'].toString();
          }
          final suffix = customerName.isNotEmpty ? ' ($customerName)' : '';
          final (title, msgBody) = _statusMessage(orderNo, suffix, status);

          await _showLocalNotification(
            title: title,
            body: msgBody,
            data: {
              'type': 'order_status',
              'order_id': orderId,
              'order_number': orderNo,
              'status': status,
              'title': title,
              'body': msgBody,
            },
          );
          if (customDio == null) {
            getOrdersCountRx.fetchCount().catchError((_) {});
          }
        }
      }

      await prefs.setString(_knownStatusesKey, json.encode(updatedMap));
    } catch (e) {
      if (kDebugMode) {
        print('Order status poll skipped: $e');
      }
    } finally {
      _isPollingOrders = false;
    }
  }

  static (String, String) _statusMessage(
    String orderNo,
    String suffix,
    String status,
  ) {
    switch (status) {
      case 'CONFIRMED':
        return (
          'Order Confirmed!',
          'Apnar order $orderNo$suffix CRM theke confirm hoyeche.',
        );
      case 'PROCESSING':
        return (
          'Order Processing',
          'Apnar order $orderNo$suffix processing shuru hoyeche.',
        );
      case 'SHIPPED':
        return (
          'Order Shipped',
          'Apnar order $orderNo$suffix ship kora hoyeche.',
        );
      case 'DELIVERED':
        return (
          'Order Delivered',
          'Apnar order $orderNo$suffix deliver hoyeche.',
        );
      case 'CANCELLED':
        return (
          'Order Cancelled',
          'Apnar order $orderNo$suffix cancel kora hoyeche.',
        );
      default:
        return (
          'Order Updated',
          'Apnar order $orderNo$suffix status: $status.',
        );
    }
  }

  static Future<void> _connectNotificationSocket() async {
    if (!_shouldKeepAlive) return;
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
      if (!_shouldKeepAlive) {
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
    if (!_shouldKeepAlive) return;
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
      final body =
          data['body']?.toString() ?? data['message']?.toString() ?? '';
      if (body.isEmpty) return;

      _recordNotifiedStatusFromPayload(data);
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

  static Future<void> _recordNotifiedStatusFromPayload(
    Map<String, dynamic> data,
  ) async {
    try {
      final orderId = (data['order_id'] ?? data['orderId'])?.toString();
      final status = data['status']?.toString().toUpperCase();
      if (orderId == null || status == null) return;
      final prefs = await SharedPreferences.getInstance();
      final prevRaw = prefs.getString(_knownStatusesKey);
      final Map<String, String> map = {};
      if (prevRaw != null && prevRaw.isNotEmpty) {
        final decoded = json.decode(prevRaw);
        if (decoded is Map) {
          decoded.forEach((k, v) => map[k.toString()] = v.toString());
        }
      }
      map[orderId] = status;
      await prefs.setString(_knownStatusesKey, json.encode(map));
    } catch (_) {}
  }

  static Future<bool> _shouldDedupe(Map<String, dynamic> data) async {
    final orderId = data['order_id'] ?? data['orderId'];
    final status = data['status']?.toString().toUpperCase();
    if (orderId == null || status == null) return false;
    final key = '$orderId:$status';
    if (_recentDedupeKeys.contains(key)) return true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_notifiedOrderKeysPref) ?? <String>[];
      if (stored.contains(key)) {
        _recentDedupeKeys.add(key);
        return true;
      }
      stored.add(key);
      if (stored.length > 50) {
        stored.removeRange(0, stored.length - 50);
      }
      await prefs.setStringList(_notifiedOrderKeysPref, stored);
    } catch (_) {}

    _recentDedupeKeys.add(key);
    Timer(const Duration(seconds: 30), () {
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

    await _recordNotifiedStatusFromPayload(message.data);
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
    if (await _shouldDedupe(data)) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          audioAttributesUsage: AudioAttributesUsage.notificationEvent,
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
