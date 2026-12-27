import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../networks/endpoints.dart';
import '../networks/firebase/firebase_notification_service.dart';

Future<String?> resolveExactPlaceName(double lat, double lng) async {
  try {
    final placemarks = await placemarkFromCoordinates(lat, lng);
    if (placemarks.isEmpty) return null;
    final place = placemarks.first;
    final parts = <String>[];
    for (final candidate in [
      place.name,
      place.thoroughfare,
      if ((place.thoroughfare ?? '').trim().isEmpty) place.street,
      place.subLocality,
      place.locality,
      place.subAdministrativeArea,
    ]) {
      final clean = candidate?.trim();
      if (clean == null || clean.isEmpty) continue;
      final lower = clean.toLowerCase();
      if (lower == 'unnamed road') continue;
      final alreadyIncluded = parts.any(
        (existing) =>
            existing.toLowerCase() == lower ||
            existing.toLowerCase().contains(lower),
      );
      if (!alreadyIncluded) {
        parts.add(clean);
      }
    }
    if (parts.isEmpty) return null;
    return parts.take(4).join(', ');
  } catch (_) {
    return null;
  }
}

LocationSettings _trackingLocationSettings({int distanceFilter = 10}) {
  if (Platform.isAndroid) {
    return AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: distanceFilter,
      intervalDuration: const Duration(seconds: 15),
    );
  }
  return LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: distanceFilter,
  );
}

@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  print('🔋 Background service starting...');

  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  final userId = prefs.getInt('user_id') ?? 0;

  if (token == null || token.isEmpty) {
    print('❌ Background service: No access token found');
    service.stopSelf();
    return;
  }

  print('✅ Background service: User ID $userId, token present');

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  StreamSubscription<Position>? streamSubscription;
  Timer? fallbackTimer;

  service.on('stopService').listen((event) async {
    print('🛑 Stopping background service');
    await streamSubscription?.cancel();
    fallbackTimer?.cancel();
    service.stopSelf();
  });

  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    print('❌ Location permission denied');
    service.stopSelf();
    return;
  }

  Future<void> emitAndSend(Position pos) async {
    service.invoke('locationUpdate', {
      'latitude': pos.latitude,
      'longitude': pos.longitude,
      'accuracy': pos.accuracy,
      'timestamp': DateTime.now().toIso8601String(),
    });
    await _sendPing(dio, pos, userId, prefs);
  }

  try {
    Position initialPosition = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
      timeLimit: const Duration(seconds: 15),
    );
    await emitAndSend(initialPosition);
    print('📍 Initial GPS: ${initialPosition.latitude}, ${initialPosition.longitude}');
  } catch (e) {
    print('❌ Error getting initial position: $e');
  }

  try {
    streamSubscription = Geolocator.getPositionStream(
      locationSettings: _trackingLocationSettings(distanceFilter: 10),
    ).listen(
      (Position position) async {
        print('📍 GPS Update: ${position.latitude}, ${position.longitude}');
        await emitAndSend(position);
      },
      onError: (error) {
        print('❌ GPS Stream Error: $error');
      },
    );
  } catch (e) {
    print('⚠️ GPS stream init error: $e');
  }

  // Periodic fallback timer (every 30 seconds)
  fallbackTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
    try {
      Position currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 15),
      );
      await emitAndSend(currentPosition);
    } catch (e) {
      print('❌ Periodic ping error: $e');
    }
    try {
      await FirebaseNotificationService.initializeForBackground();
      await FirebaseNotificationService.checkOrderStatusUpdates(customDio: dio);
    } catch (_) {}
  });
}

Future<bool> _refreshTokenForBackground(Dio dio, SharedPreferences prefs) async {
  try {
    final refreshToken = prefs.getString('refresh_token');
    if (refreshToken == null || refreshToken.isEmpty) return false;
    final res = await dio.post(
      Endpoints.refreshToken(),
      data: {'refresh': refreshToken},
      options: Options(headers: {'Authorization': ''}),
    );
    if (res.statusCode == 200 && res.data is Map) {
      final newAccess = res.data['access']?.toString();
      final newRefresh = res.data['refresh']?.toString();
      if (newAccess != null && newAccess.isNotEmpty) {
        await prefs.setString('access_token', newAccess);
        dio.options.headers['Authorization'] = 'Bearer $newAccess';
        if (newRefresh != null && newRefresh.isNotEmpty) {
          await prefs.setString('refresh_token', newRefresh);
        }
        return true;
      }
    }
  } catch (_) {}
  return false;
}

/// Send exact GPS ping to server
Future<void> _sendPing(
  Dio dio,
  Position position,
  int userId,
  SharedPreferences prefs,
) async {
  final placeName = await resolveExactPlaceName(
    position.latitude,
    position.longitude,
  );
  final payload = {
    'latitude': position.latitude,
    'longitude': position.longitude,
    if (placeName != null && placeName.isNotEmpty) 'location_name': placeName,
    'accuracy': position.accuracy,
    'speed': position.speed,
    'heading': position.heading,
    'batteryLevel': 100,
    'is_mock_location': position.isMocked,
    'recorded_at': DateTime.now().toUtc().toIso8601String(),
  };

  try {
    await dio.post(Endpoints.sendGpsPing(), data: payload);
    print('✅ GPS ping sent: ${position.latitude}, ${position.longitude} ($placeName)');
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      final refreshed = await _refreshTokenForBackground(dio, prefs);
      if (refreshed) {
        try {
          await dio.post(Endpoints.sendGpsPing(), data: payload);
          print('✅ GPS ping sent after token refresh');
          return;
        } catch (_) {}
      }
    }
    print('❌ GPS ping failed: ${e.response?.data ?? e.message}');
  } catch (e) {
    print('❌ GPS ping error: $e');
  }
}

/// Initialize background service
Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'tracking_channel',
    'GPS Tracking',
    description: 'Shows when GPS tracking is active',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  await notifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'tracking_channel',
      initialNotificationTitle: 'Crescent Pharma Tracking',
      initialNotificationContent: 'Live GPS tracking is active',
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