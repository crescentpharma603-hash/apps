import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../constants/app_constants.dart';
import '../../../../helpers/di.dart';
import '../../../../networks/api_acess.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../services/background_location_service.dart';

const String kTrackingManuallyStoppedKey = 'tracking_manually_stopped';

Future<bool> requestTrackingPermissions({bool openSettingsIfDisabled = true}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    if (openSettingsIfDisabled) {
      await Geolocator.openLocationSettings();
    }
    return false;
  }

  var locationPermission = await Geolocator.checkPermission();
  if (locationPermission == LocationPermission.denied) {
    locationPermission = await Geolocator.requestPermission();
  }
  if (locationPermission == LocationPermission.deniedForever) {
    if (openSettingsIfDisabled) {
      await openAppSettings();
    }
    return false;
  }
  if (locationPermission == LocationPermission.denied) return false;

  // Android foreground service with foregroundServiceType="location" works
  // with whileInUse or always. Prompt for background permission best-effort
  // without blocking start if the user chose "While using the app".
  if (Platform.isAndroid &&
      openSettingsIfDisabled &&
      locationPermission != LocationPermission.always) {
    try {
      final bgStatus = await Permission.locationAlways.status;
      if (!bgStatus.isGranted && !bgStatus.isPermanentlyDenied) {
        await Permission.locationAlways.request();
      }
    } catch (_) {}
  }

  if (Platform.isAndroid) {
    try {
      final notificationStatus = await Permission.notification.status;
      if (!notificationStatus.isGranted) {
        await Permission.notification.request();
      }
    } catch (_) {}
  }

  return locationPermission == LocationPermission.whileInUse ||
      locationPermission == LocationPermission.always;
}

Future<void> setGpsTrackingActive({
  required bool active,
  required MarketingProvider provider,
  bool isManualAction = true,
}) async {
  final preferences = await SharedPreferences.getInstance();

  if (active &&
      !await requestTrackingPermissions(openSettingsIfDisabled: isManualAction)) {
    throw StateError(
      'Location permission is required for live tracking.',
    );
  }

  if (!active) {
    await stopBackgroundService();
    await appData.write('is_gps_tracking_active', false);
    await preferences.setBool('is_gps_tracking_active', false);
    if (isManualAction) {
      await appData.write(kTrackingManuallyStoppedKey, true);
      await preferences.setBool(kTrackingManuallyStoppedKey, true);
    }
    provider.isGpsTrackingActive = false;
  } else if (isManualAction) {
    await appData.write(kTrackingManuallyStoppedKey, false);
    await preferences.setBool(kTrackingManuallyStoppedKey, false);
  }

  await getTrackingStatusRx.fetchStatus();
  final initialState = _trackingStateFrom(
    getTrackingStatusRx.getStatusData.value,
  );
  if (initialState == null) {
    throw StateError('Unable to determine the current live tracking status.');
  }

  var currentState = initialState;
  if (currentState != active) {
    await postToggleTrackingRx.toggleTracking();
    currentState =
        _trackingStateFrom(postToggleTrackingRx.getToggleResult.value) ??
        !currentState;
    if (currentState != active) {
      throw StateError('Live tracking did not switch to the requested state.');
    }
  }

  if (active) {
    final started = await startBackgroundService();
    if (!started) {
      if (!initialState) {
        await postToggleTrackingRx.toggleTracking();
      }
      throw StateError('Unable to start the background GPS service.');
    }

    // Send an immediate exact GPS ping so live map & CRM update right away.
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 10),
      );
      final placeName =
          await resolveExactPlaceName(pos.latitude, pos.longitude);
      await postPingRx.sendPing({
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        if (placeName != null && placeName.isNotEmpty) 'location_name': placeName,
        'accuracy': pos.accuracy,
        'speed': pos.speed,
        'heading': pos.heading,
        'batteryLevel': 100,
        'is_mock_location': pos.isMocked,
        'recorded_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}

    await appData.write('is_gps_tracking_active', true);
    await preferences.setBool('is_gps_tracking_active', true);
    provider.isGpsTrackingActive = true;
  }
}

/// Automatically ensures live GPS tracking is active whenever a field user has
/// an active Attendance Check-In (and has not manually stopped tracking), and
/// keeps it stopped when checked out.
Future<void> ensureTrackingActiveForSession(MarketingProvider provider) async {
  try {
    if ((appData.read(kKeyIsLoggedIn) ?? false) != true) return;
    await getTodayAttendanceRx.fetchToday();
    final today = getTodayAttendanceRx.dataFetcher.valueOrNull;
    final hasActiveShift = today?.records?.any(
          (r) => r.checkInTime != null && r.checkOutTime == null,
        ) ??
        false;

    if (!hasActiveShift) {
      await stopBackgroundService();
      await appData.write('is_gps_tracking_active', false);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('is_gps_tracking_active', false);
      provider.isGpsTrackingActive = false;
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    final manuallyStopped =
        (appData.read(kTrackingManuallyStoppedKey) ??
            preferences.getBool(kTrackingManuallyStoppedKey) ??
            false) ==
        true;
    if (manuallyStopped) return;

    await setGpsTrackingActive(
      active: true,
      provider: provider,
      isManualAction: false,
    );
  } catch (_) {}
}

bool? _trackingStateFrom(dynamic data) {
  if (data is! Map) return null;

  for (final key in [
    'is_tracking_active',
    'isTrackingActive',
    'isGpsTrackingActive',
  ]) {
    final value = data[key];
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
  }
  return null;
}
