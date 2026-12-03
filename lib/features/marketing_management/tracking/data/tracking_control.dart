import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/di.dart';
import '../../../../networks/api_acess.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../services/background_location_service.dart';

Future<bool> requestTrackingPermissions() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    await Geolocator.openLocationSettings();
    return false;
  }

  var locationPermission = await Geolocator.checkPermission();
  if (locationPermission == LocationPermission.denied) {
    locationPermission = await Geolocator.requestPermission();
  }
  if (locationPermission == LocationPermission.deniedForever) {
    await openAppSettings();
    return false;
  }
  if (locationPermission == LocationPermission.denied) return false;

  if (locationPermission != LocationPermission.always) {
    if (Platform.isAndroid) {
      final permission = await Permission.locationAlways.request();
      if (!permission.isGranted) {
        await openAppSettings();
        return false;
      }
    } else {
      locationPermission = await Geolocator.requestPermission();
      if (locationPermission != LocationPermission.always) return false;
    }
  }

  if (Platform.isAndroid) {
    final notificationPermission = await Permission.notification.request();
    if (!notificationPermission.isGranted) return false;
  }

  return true;
}

Future<void> setGpsTrackingActive({
  required bool active,
  required MarketingProvider provider,
}) async {
  if (active && !await requestTrackingPermissions()) {
    throw StateError(
      'Location and notification permissions are required for live tracking.',
    );
  }

  if (!active) {
    await stopBackgroundService();
    await appData.write('is_gps_tracking_active', false);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('is_gps_tracking_active', false);
    provider.isGpsTrackingActive = false;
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
  }

  if (active) {
    await appData.write('is_gps_tracking_active', true);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('is_gps_tracking_active', true);
    provider.isGpsTrackingActive = true;
  }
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
