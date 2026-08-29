import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart' as latlong2;
import '../../../../provider/marketing_provider.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';

import 'package:flutter_background_service/flutter_background_service.dart';
import '../../../../constants/app_constants.dart';
import '../../../../helpers/di.dart';

class GpsTrackingScreen extends StatefulWidget {
  const GpsTrackingScreen({super.key});

  @override
  State<GpsTrackingScreen> createState() => _GpsTrackingScreenState();
}

class _GpsTrackingScreenState extends State<GpsTrackingScreen> {
  
  @override
  void initState() {
    super.initState();
    // You could optionally fetch initial status here if the backend supports it
    // getTrackingStatusRx.fetchStatus();
  }

  void _toggleTracking(MarketingProvider provider) async {
    try {
      EasyLoading.show(status: provider.isGpsTrackingActive ? 'Stopping...' : 'Starting...');
      await postToggleTrackingRx.toggleTracking();
      // If the API call succeeds, toggle the local state
      provider.toggleGpsTracking();
      
      final service = FlutterBackgroundService();
      if (provider.isGpsTrackingActive) {
        appData.write('is_gps_tracking_active', true);
        await service.startService();
      } else {
        appData.write('is_gps_tracking_active', false);
        service.invoke("stopService");
      }
      
      AppToast.success(provider.isGpsTrackingActive 
          ? 'Live GPS Tracking Started' 
          : 'Live GPS Tracking Stopped');
    } catch (e) {
      // Errors are handled by the Rx class (AppToast.error)
    } finally {
      EasyLoading.dismiss();
    }
  }

  Widget _buildMap(bool isActive) {
    // Dummy coordinate for current location
    final currentLocation = const latlong2.LatLng(23.8103, 90.4125);

    return Stack(
      children: [
        flutter_map.FlutterMap(
          options: flutter_map.MapOptions(
            initialCenter: currentLocation,
            initialZoom: 15.0,
          ),
          children: [
            flutter_map.TileLayer(
              urlTemplate: 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.laptopheaven.marketing_apps',
            ),
            if (isActive)
              flutter_map.MarkerLayer(
                markers: [
                  flutter_map.Marker(
                    point: currentLocation,
                    width: 60,
                    height: 60,
                    child: const Icon(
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
                      children: const [
                        Text(
                          'Live Tracking Active',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          'Last updated: Just now',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live GPS Tracking')),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          final isActive = provider.isGpsTrackingActive;
          return Column(
            children: [
              Expanded(
                child: _buildMap(isActive),
              ),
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
                        onPressed: () => _toggleTracking(provider),
                        child: Text(
                          isActive
                              ? 'Stop Live Tracking'
                              : 'Start Live Tracking',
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
          );
        },
      ),
    );
  }
}
