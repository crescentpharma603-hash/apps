import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart' as latlong2;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../../../../helpers/di.dart';
import '../../../../services/background_location_service.dart';

class GpsTrackingScreen extends StatefulWidget {
  const GpsTrackingScreen({super.key});

  @override
  State<GpsTrackingScreen> createState() => _GpsTrackingScreenState();
}

class _GpsTrackingScreenState extends State<GpsTrackingScreen> {
  double? _currentLatitude;
  double? _currentLongitude;
  List<latlong2.LatLng> _routePoints = [];
  DateTime? _selectedDate;
  bool _isLoadingRoute = false;
  String _lastUpdated = 'Never';
  final flutter_map.MapController _mapController = flutter_map.MapController();

  // ✅ Track subscriptions to cancel on dispose
  StreamSubscription? _statusSubscription;
  StreamSubscription? _routeSubscription;

  @override
  void initState() {
    super.initState();
    _initializeTracking();
  }

  @override
  void dispose() {
    // ✅ Clean up subscriptions to prevent memory leaks
    _statusSubscription?.cancel();
    _routeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeTracking() async {
    await _fetchTrackingStatus();
    await _getCurrentLocation();
  }

  Future<void> _fetchTrackingStatus() async {
    // ✅ Cancel previous subscription if exists
    await _statusSubscription?.cancel();

    await getTrackingStatusRx.fetchStatus();

    // ✅ Save subscription to cancel later
    _statusSubscription = getTrackingStatusRx.getStatusData.listen(
          (data) {
        if (data != null && mounted) {
          final bool isActive = data['isTrackingActive'] ??
              data['is_tracking_active'] ??
              data['isGpsTrackingActive'] ?? false;

          // Extract location from nested 'location' object (based on your logs)
          final location = data['location'];
          final double? lat = location?['latitude'] != null
              ? double.tryParse(location['latitude'].toString())
              : (data['last_latitude']?.toDouble() ?? data['latitude']?.toDouble());
          final double? lng = location?['longitude'] != null
              ? double.tryParse(location['longitude'].toString())
              : (data['last_longitude']?.toDouble() ?? data['longitude']?.toDouble());

          context.read<MarketingProvider>().isGpsTrackingActive = isActive;
          if (lat != null && lng != null) {
            setState(() {
              _currentLatitude = lat;
              _currentLongitude = lng;
              _lastUpdated = 'Just now';
            });
            _mapController.move(latlong2.LatLng(lat, lng), 15.0);
          }
        }
      },
      onError: (_) {},
    );
  }


  Future<Position?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentLatitude = position.latitude;
        _currentLongitude = position.longitude;
        _lastUpdated = 'Just now';
      });
      _mapController.move(latlong2.LatLng(position.latitude, position.longitude), 15.0);
      return position;
    } catch (e) {
      return null;
    }
  }

  Future<void> _fetchRouteHistory() async {
    if (_selectedDate == null) return;
    setState(() => _isLoadingRoute = true);

    // ✅ Cancel previous subscription
    await _routeSubscription?.cancel();

    final userId = context.read<MarketingProvider>().currentSeller.id;
    await getRouteHistoryRx.fetchRouteHistory(
      int.parse(userId),
      date: _selectedDate!.toIso8601String().split('T')[0],
    );

    _routeSubscription = getRouteHistoryRx.getRouteData.listen(
          (data) {
        if (data != null && mounted) {
          final List<dynamic> points = data['points'] ?? data['route'] ?? [];
          setState(() {
            _routePoints = points.map((p) {
              return latlong2.LatLng(
                (p['latitude'] ?? p['lat'] ?? 0).toDouble(),
                (p['longitude'] ?? p['lng'] ?? 0).toDouble(),
              );
            }).toList();
            _isLoadingRoute = false;
          });

          if (_routePoints.isNotEmpty) {
            _mapController.move(_routePoints.first, 15.0);
          }

          final double? distance = data['total_distance']?.toDouble();
          if (distance != null) {
            AppToast.success('Distance: ${distance.toStringAsFixed(2)} km');
          }
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isLoadingRoute = false);
      },
    );
  }

  void _toggleTracking(MarketingProvider provider) async {
    try {
      EasyLoading.show(
        status: provider.isGpsTrackingActive ? 'Stopping...' : 'Starting...',
      );

      final previousState = provider.isGpsTrackingActive;

      // 1️⃣ Toggle tracking state on backend
      await postToggleTrackingRx.toggleTracking();

      if (!postToggleTrackingRx.getToggleResult.hasValue) {
        AppToast.error('Failed to toggle tracking on server');
        return;
      }

      final result = postToggleTrackingRx.getToggleResult.value;
      final bool newState = result['is_tracking_active'] ??
          result['isGpsTrackingActive'] ??
          result['isTrackingActive'] ??
          !previousState;

      // 2️⃣ If STARTING tracking - check permissions first
      if (newState) {
        final hasPermission = await _checkPermissions();
        if (!hasPermission) {
          AppToast.error('Location or notification permissions denied');
          // Revert backend state
          await postToggleTrackingRx.toggleTracking();
          return;
        }

        // 3️⃣ Start background service
        final serviceStarted = await startBackgroundService();
        if (!serviceStarted) {
          AppToast.error(
            'Failed to start GPS service.\n\n'
                'Please enable:\n'
                '• Location access (Allow all the time)\n'
                '• Background app refresh\n'
                '• Disable battery optimization for this app',
          );
          // Revert backend state
          await postToggleTrackingRx.toggleTracking();
          return;
        }

        // 4️⃣ Save state to BOTH storage systems
        appData.write('is_gps_tracking_active', true);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_gps_tracking_active', true);

        provider.isGpsTrackingActive = true;
        AppToast.success('✅ Live GPS Tracking Started');
      } else {
        // 5️⃣ Stop background service
        await stopBackgroundService();

        // Save state to BOTH storage systems
        appData.write('is_gps_tracking_active', false);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_gps_tracking_active', false);

        provider.isGpsTrackingActive = false;
        AppToast.info('🛑 Live GPS Tracking Stopped');
      }
    } catch (e) {
      AppToast.error('Error: $e');
    } finally {
      EasyLoading.dismiss();
    }
  }

  /// Check all required permissions
  Future<bool> _checkPermissions() async {
    // 1. Location permission (critical)
    LocationPermission locationPerm = await Geolocator.checkPermission();

    if (locationPerm == LocationPermission.denied) {
      locationPerm = await Geolocator.requestPermission();
    }

    if (locationPerm == LocationPermission.deniedForever) {
      // User permanently denied - must open settings
      final opened = await openAppSettings();
      return opened;
    }

    if (locationPerm == LocationPermission.denied) {
      return false;
    }

    // 2. Request "Allow all the time" for background tracking (Android 11+)
    if (Platform.isAndroid) {
      final alwaysGranted = await Geolocator.requestPermission();
      if (alwaysGranted != LocationPermission.always) {
        // User chose "While using" instead of "Always"
        // Show educational dialog
        AppToast.info(
          'For reliable tracking, choose "Allow all the time" in Location settings',
        );
      }
    }

    // 3. Notification permission (Android 13+ requires for foreground service)
    if (Platform.isAndroid) {
      final notifStatus = await Permission.notification.status;
      if (!notifStatus.isGranted) {
        final result = await Permission.notification.request();
        if (!result.isGranted) {
          AppToast.info(
            'Notification permission needed for background tracking indicator',
          );
        }
      }
    }

    // 4. Check if location services are enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      AppToast.error('Please enable Location Services (GPS)');
      await Geolocator.openLocationSettings();
      return false;
    }

    return true;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Theme.of(context).primaryColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _fetchRouteHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = context.watch<MarketingProvider>().isGpsTrackingActive;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live GPS Tracking'),
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            tooltip: 'Select date for route history',
          ),
          if (_selectedDate != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Center(
                child: Text(
                  '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMap(isActive)),
          if (_isLoadingRoute)
            const LinearProgressIndicator(minHeight: 2),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isActive ? Colors.red : Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () => _toggleTracking(context.read<MarketingProvider>()),
                    child: Text(
                      isActive ? 'Stop Live Tracking' : 'Start Live Tracking',
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(bool isActive) {
    final center = _currentLatitude != null && _currentLongitude != null
        ? latlong2.LatLng(_currentLatitude!, _currentLongitude!)
        : const latlong2.LatLng(23.8103, 90.4125);

    return Stack(
      children: [
        flutter_map.FlutterMap(
          mapController: _mapController,
          options: flutter_map.MapOptions(
            initialCenter: center,
            initialZoom: 15.0,
          ),
          children: [
            flutter_map.TileLayer(
              urlTemplate: 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.laptopheaven.marketing_apps',
            ),
            if (_routePoints.isNotEmpty)
              flutter_map.PolylineLayer(
                polylines: [
                  flutter_map.Polyline(
                    points: _routePoints,
                    strokeWidth: 4.0,
                    color: Colors.blue.withValues(alpha: 0.7),
                  ),
                ],
              ),
            flutter_map.MarkerLayer(
              markers: [
                if (_currentLatitude != null && _currentLongitude != null)
                  flutter_map.Marker(
                    point: latlong2.LatLng(_currentLatitude!, _currentLongitude!),
                    width: 60,
                    height: 60,
                    child: Icon(
                      Icons.navigation,
                      color: Colors.blueAccent,
                      size: 40,
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (!isActive)
          Container(
            color: Colors.white.withValues(alpha: 0.7),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 80,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tracking Paused',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start tracking to see your live location.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (isActive)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.gps_fixed, color: Colors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Live Tracking Active',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          'Last updated: $_lastUpdated',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
