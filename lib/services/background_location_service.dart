import 'dart:async';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get_storage/get_storage.dart';

import '../constants/app_constants.dart';
import '../networks/dio/dio.dart';
import '../networks/endpoints.dart';

// Initialize the background service
Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'my_foreground', // id
    'GPS Tracking Service', // title
    description: 'This channel is used for important notifications.', // description
    importance: Importance.low, // importance must be at low or higher level
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'my_foreground',
      initialNotificationTitle: 'Crescent Pharma',
      initialNotificationContent: 'Live tracking is active',
      foregroundServiceNotificationId: 888,
      foregroundServiceTypes: [AndroidForegroundType.location],
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // Only available for flutter 3.0.0 and later
  DartPluginRegistrant.ensureInitialized();

  // Initialize storage for the isolate
  await GetStorage.init();
  final appData = GetStorage();

  // Re-initialize networking for the isolate
  String? token = appData.read(kKeyAccessToken);
  if (token != null) {
    DioSingleton.instance.update(token);
  } else {
    // If no token, we can't sync anyway
    service.stopSelf();
    return;
  }

  // Handle service events
  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // Background Loop (Ping every 5 minutes)
  Timer.periodic(const Duration(minutes: 5), (timer) async {
    // Check if stopped manually while asleep
    bool isTracking = appData.read('is_gps_tracking_active') ?? false;
    if (!isTracking) {
      service.stopSelf();
      timer.cancel();
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final data = {
        "latitude": position.latitude.toString(),
        "longitude": position.longitude.toString(),
        "timestamp": DateTime.now().toIso8601String(),
      };

      // Try sending live ping
      try {
        await DioSingleton.instance.dio.post(Endpoints.sendGpsPing(), data: data);
      } catch (e) {
        // If offline, save to local queue (GetStorage list)
        List<dynamic> offlineQueue = appData.read('offline_gps_queue') ?? [];
        offlineQueue.add(data);
        appData.write('offline_gps_queue', offlineQueue);
      }

      // If online and there is a queue, try to batch sync
      List<dynamic> offlineQueue = appData.read('offline_gps_queue') ?? [];
      if (offlineQueue.isNotEmpty) {
        try {
          await DioSingleton.instance.dio.post(
            Endpoints.batchSyncTracking(),
            data: {"points": offlineQueue},
          );
          // Clear queue if success
          appData.remove('offline_gps_queue');
        } catch (e) {
          // Still offline, ignore and keep queue
        }
      }
    } catch (e) {
      // Geolocator error (e.g. GPS turned off)
    }
  });
}
