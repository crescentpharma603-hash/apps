import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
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
// ✅ REMOVED: Unused import - we use functions from background_location_service.dart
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
  double? _totalDistance;
  int? _pointCount;
  final flutter_map.MapController _mapController = flutter_map.MapController();

  // ✅ NEW: Track map readiness instead of using hasListeners
  bool _isMapReady = false;

  StreamSubscription? _statusSubscription;
  StreamSubscription? _routeSubscription;

  @override
  void initState() {
    super.initState();
    // ✅ FIXED: Wait for first frame before initializing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Mark map as ready after first frame
        setState(() {
          _isMapReady = true;
        });
        _initializeTracking();
      }
    });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _routeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeTracking() async {
    await _fetchTrackingStatus();
    await _getCurrentLocation();
  }

  // ✅ FIXED: Use boolean flag instead of hasListeners
  void _safeMapMove(latlong2.LatLng point, double zoom) {
    if (!_isMapReady) {
      // If map isn't ready yet, schedule for next frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isMapReady) {
          try {
            _mapController.move(point, zoom);
          } catch (e) {
            print('Map move failed: $e');
          }
        }
      });
      return;
    }

    try {
      _mapController.move(point, zoom);
    } catch (e) {
      print('Map not ready yet: $e');
    }
  }

  // ✅ FIXED: Use boolean flag instead of hasListeners
  void _safeMapFitBounds(flutter_map.LatLngBounds bounds) {
    if (!_isMapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isMapReady) {
          try {
            _mapController.fitCamera(
              flutter_map.CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(50),
              ),
            );
          } catch (e) {
            print('Bounds fit failed: $e');
          }
        }
      });
      return;
    }

    try {
      _mapController.fitCamera(
        flutter_map.CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(50),
        ),
      );
    } catch (e) {
      print('Error fitting bounds: $e');
    }
  }

  Future<void> _fetchTrackingStatus() async {
    await _statusSubscription?.cancel();
    await getTrackingStatusRx.fetchStatus();

    _statusSubscription = getTrackingStatusRx.getStatusData.listen(
          (data) {
        if (data != null && mounted) {
          final bool isActive = data['isTrackingActive'] ??
              data['is_tracking_active'] ??
              data['isGpsTrackingActive'] ?? false;

          final location = data['location'];
          final double? lat = location?['latitude'] != null
              ? double.tryParse(location['latitude'].toString())
              : (data['last_latitude']?.toDouble() ??
              data['latitude']?.toDouble());
          final double? lng = location?['longitude'] != null
              ? double.tryParse(location['longitude'].toString())
              : (data['last_longitude']?.toDouble() ??
              data['longitude']?.toDouble());

          context.read<MarketingProvider>().isGpsTrackingActive = isActive;
          if (lat != null && lng != null) {
            setState(() {
              _currentLatitude = lat;
              _currentLongitude = lng;
              _lastUpdated = _formatTimestamp(DateTime.now());
            });
            _safeMapMove(latlong2.LatLng(lat, lng), 15.0);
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

      if (mounted) {
        setState(() {
          _currentLatitude = position.latitude;
          _currentLongitude = position.longitude;
          _lastUpdated = 'Just now';
        });
        _safeMapMove(
          latlong2.LatLng(position.latitude, position.longitude),
          15.0,
        );
      }
      return position;
    } catch (e) {
      return null;
    }
  }

  Future<void> _fetchRouteHistory() async {
    if (_selectedDate == null) return;
    setState(() => _isLoadingRoute = true);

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
            _pointCount = points.length;
            _totalDistance = data['total_distance']?.toDouble();
          });

          if (_routePoints.isNotEmpty) {
            try {
              final bounds =
              flutter_map.LatLngBounds.fromPoints(_routePoints);
              _safeMapFitBounds(bounds);
            } catch (e) {
              print('Error fitting bounds: $e');
              _safeMapMove(_routePoints.first, 15.0);
            }
          }

          if (_totalDistance != null) {
            AppToast.success(
                'Route loaded: ${_totalDistance!.toStringAsFixed(2)} km, $_pointCount points');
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

      if (newState) {
        final hasPermission = await _checkPermissions();
        if (!hasPermission) {
          AppToast.error('Location or notification permissions denied');
          await postToggleTrackingRx.toggleTracking();
          return;
        }

        final serviceStarted = await startBackgroundService();
        if (!serviceStarted) {
          AppToast.error(
            'Failed to start GPS service.\n\n'
                'Please enable:\n'
                '• Location access (Allow all the time)\n'
                '• Background app refresh\n'
                '• Disable battery optimization for this app',
          );
          await postToggleTrackingRx.toggleTracking();
          return;
        }

        appData.write('is_gps_tracking_active', true);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_gps_tracking_active', true);

        provider.isGpsTrackingActive = true;
        AppToast.success('✅ Live GPS Tracking Started');
      } else {
        await stopBackgroundService();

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

  Future<bool> _checkPermissions() async {
    LocationPermission locationPerm = await Geolocator.checkPermission();

    if (locationPerm == LocationPermission.denied) {
      locationPerm = await Geolocator.requestPermission();
    }

    if (locationPerm == LocationPermission.deniedForever) {
      final opened = await openAppSettings();
      return opened;
    }

    if (locationPerm == LocationPermission.denied) {
      return false;
    }

    if (Platform.isAndroid) {
      final alwaysGranted = await Geolocator.requestPermission();
      if (alwaysGranted != LocationPermission.always) {
        AppToast.info(
          'For reliable tracking, choose "Allow all the time" in Location settings',
        );
      }
    }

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
            colorScheme:
            ColorScheme.light(primary: Theme.of(context).primaryColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _routePoints = [];
        _totalDistance = null;
        _pointCount = null;
      });
      _fetchRouteHistory();
    }
  }

  String _formatTimestamp(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final isActive = context.watch<MarketingProvider>().isGpsTrackingActive;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live GPS Tracking'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            tooltip: 'View route history',
          ),
          if (_selectedDate != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Center(
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Stats bar (shown when route history is loaded)
          if (_selectedDate != null && !_isLoadingRoute)
            _buildStatsBar(primaryColor),

          // Map
          Expanded(child: _buildMap(isActive, primaryColor)),

          // Loading indicator
          if (_isLoadingRoute)
            const LinearProgressIndicator(minHeight: 3),

          // Control button
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Clear date filter button
                  if (_selectedDate != null)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _selectedDate = null;
                          _routePoints = [];
                          _totalDistance = null;
                          _pointCount = null;
                        });
                        _getCurrentLocation();
                      },
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear date filter',
                    ),

                  // Toggle button
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isActive ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      onPressed: () =>
                          _toggleTracking(context.read<MarketingProvider>()),
                      icon: Icon(isActive ? Icons.stop : Icons.play_arrow,
                          size: 24),
                      label: Text(
                        isActive
                            ? 'Stop Live Tracking'
                            : 'Start Live Tracking',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar(Color primaryColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.05),
        border: Border(
          bottom: BorderSide(color: primaryColor.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem(
            icon: Icons.route,
            label: 'Points',
            value: _pointCount?.toString() ?? '0',
            color: primaryColor,
          ),
          _statItem(
            icon: Icons.straighten,
            label: 'Distance',
            value: _totalDistance != null
                ? '${_totalDistance!.toStringAsFixed(2)} km'
                : '0 km',
            color: Colors.green,
          ),
          _statItem(
            icon: Icons.calendar_today,
            label: 'Date',
            value: '${_selectedDate!.day}/${_selectedDate!.month}',
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildMap(bool isActive, Color primaryColor) {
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
            minZoom: 3.0,
            maxZoom: 19.0,
          ),
          children: [
            // ✅ FIXED: Simple TileLayer without custom provider
            flutter_map.TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.marketing_apps',
              maxNativeZoom: 19,
            ),

            // Route polyline
            if (_routePoints.isNotEmpty)
              flutter_map.PolylineLayer(
                polylines: [
                  flutter_map.Polyline(
                    points: _routePoints,
                    strokeWidth: 4.0,
                    color: primaryColor.withValues(alpha: 0.8),
                  ),
                ],
              ),

            // Route points (small dots)
            if (_routePoints.isNotEmpty)
              flutter_map.CircleLayer(
                circles: _routePoints.map((point) {
                  return flutter_map.CircleMarker(
                    point: point,
                    radius: 3,
                    color: primaryColor.withValues(alpha: 0.5),
                    borderStrokeWidth: 1,
                    borderColor: Colors.white,
                  );
                }).toList(),
              ),

            // Markers layer
            flutter_map.MarkerLayer(
              markers: [
                // Route start point (if viewing history)
                if (_routePoints.isNotEmpty)
                  flutter_map.Marker(
                    point: _routePoints.first,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_circle_filled,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),

                // Route end point (if viewing history)
                if (_routePoints.length > 1)
                  flutter_map.Marker(
                    point: _routePoints.last,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.stop_circle,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),

                // Current live location
                if (_currentLatitude != null && _currentLongitude != null)
                  flutter_map.Marker(
                    point:
                    latlong2.LatLng(_currentLatitude!, _currentLongitude!),
                    width: 60,
                    height: 60,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Pulse effect
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                        ),
                        // Main marker
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withValues(alpha: 0.5),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.navigation,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),

        // Overlay when tracking is inactive
        if (!isActive && _selectedDate == null)
          Container(
            color: Colors.white.withValues(alpha: 0.8),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.location_off,
                      size: 60,
                      color: Colors.grey.shade600,
                    ),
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
                    'Start tracking to see your live location',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'or tap 📅 to view route history',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Live tracking indicator
        if (isActive)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding:
              const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.gps_fixed,
                        color: Colors.green, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Live Tracking Active',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Last update: $_lastUpdated',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // My location button
        Positioned(
          bottom: 20,
          right: 20,
          child: FloatingActionButton(
            onPressed: () {
              if (_currentLatitude != null && _currentLongitude != null) {
                _safeMapMove(
                  latlong2.LatLng(_currentLatitude!, _currentLongitude!),
                  15.0,
                );
              } else {
                _getCurrentLocation();
              }
            },
            backgroundColor: Colors.white,
            child: const Icon(Icons.my_location, color: Colors.blue),
          ),
        ),
      ],
    );
  }
}