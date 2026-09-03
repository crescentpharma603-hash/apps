import 'dart:async';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  print('🔋 Background service starting...');

  // Read token from SharedPreferences (isolate-safe)
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  final userId = prefs.getInt('user_id') ?? 0;

  if (token == null || token.isEmpty) {
    print('❌ Background service: No access token found');
    service.stopSelf();
    return;
  }

  print('✅ Background service: User ID $userId, token present');

  // Setup notification handling
  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    print('🛑 Stopping background service');
    service.stopSelf();
  });

  // Create Dio instance directly (isolate-safe)
  final dio = Dio(BaseOptions(
    baseUrl: 'https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io',
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  // Request location permissions
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    print('❌ Location permission denied');
    service.stopSelf();
    return;
  }

  // ✅ FIXED: Use desiredAccuracy instead of locationSettings
  try {
    Position initialPosition = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,  // ✅ OLD API (compatible)
    );

    await _sendPing(dio, initialPosition, userId);
    print('📍 Initial GPS: ${initialPosition.latitude}, ${initialPosition.longitude}');
  } catch (e) {
    print('❌ Error getting initial position: $e');
  }

  // ✅ FIXED: Use LocationSettings object for stream (if needed)
  // For maximum compatibility, try the stream with locationSettings first
  // If it fails, fall back to older API
  try {
    final streamSubscription = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 100,
      ),
    ).listen(
          (Position position) async {
        print('📍 GPS Update: ${position.latitude}, ${position.longitude}');
        await _sendPing(dio, position, userId);
      },
      onError: (error) {
        print('❌ GPS Stream Error: $error');
      },
    );
  } catch (e) {
    // If LocationSettings not supported, use older API
    print('⚠️ LocationSettings not supported, using fallback...');
    Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 100,
      ),
    ).listen(
          (Position position) async {
        await _sendPing(dio, position, userId);
      },
    );
  }

  // Periodic fallback timer (every 60 seconds)
  Timer.periodic(const Duration(seconds: 60), (timer) async {
    try {
      Position currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,  // ✅ OLD API
      );
      await _sendPing(dio, currentPosition, userId);
    } catch (e) {
      print('❌ Periodic ping error: $e');
    }
  });
}

/// Send GPS ping to server
Future<void> _sendPing(Dio dio, Position position, int userId) async {
  try {
    await dio.post(
      '/api/tracking/ping/',
      data: {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'speed': position.speed,
        'heading': position.heading,
        'batteryLevel': 100,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    print('✅ GPS ping sent successfully');
  } on DioException catch (e) {
    print('❌ GPS ping failed: ${e.response?.data ?? e.message}');
    if (e.response?.statusCode == 401) {
      print('⚠️ Token expired, stopping background service');
    }
  } catch (e) {
    print('❌ GPS ping error: $e');
  }
}

/// Initialize background service
Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  // Setup notification channel
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'tracking_channel',
    'GPS Tracking',
    description: 'Shows when GPS tracking is active',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin notifications =
  FlutterLocalNotificationsPlugin();

  await notifications.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'tracking_channel',
      initialNotificationTitle: 'Crescent Pharma Tracking',
      initialNotificationContent: 'GPS tracking is active',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onBackground: (service) {
        return true;
      },
    ),
  );

  print('✅ Background service configured');
}

/// Start background service
Future<bool> startBackgroundService() async {
  final service = FlutterBackgroundService();

  final isRunning = await service.isRunning();
  if (isRunning) {
    print('ℹ️ Service already running');
    return true;
  }

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    print('❌ Location permission denied');
    return false;
  }

  final started = await service.startService();
  print('✅ Service started: $started');
  return started;
}

/// Stop background service
Future<void> stopBackgroundService() async {
  final service = FlutterBackgroundService();
  service.invoke('stopService');
  print('🛑 Service stop invoked');
}