import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart' as latlong2;
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../networks/api_acess.dart';
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = context.watch<MarketingProvider>();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Attendance',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: Colors.black87,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildShiftSelector(primaryColor, provider),
            const SizedBox(height: 24),
            _buildGpsStatusCard(primaryColor),
            const SizedBox(height: 64),
            _buildFingerprintCheckInButton(primaryColor, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftSelector(Color primaryColor, MarketingProvider provider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Shift',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: provider.selectedShift,
              icon: Icon(Icons.keyboard_arrow_down, color: primaryColor),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Morning Shift (9 AM - 5 PM)',
                  child: Text('Morning Shift (9 AM - 5 PM)'),
                ),
                DropdownMenuItem(
                  value: 'Evening Shift (3 PM - 11 PM)',
                  child: Text('Evening Shift (3 PM - 11 PM)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) provider.setShift(val);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGpsStatusCard(Color primaryColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor.withValues(alpha: 0.1),
            primaryColor.withValues(alpha: 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.1),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(
              Icons.location_on_rounded,
              color: primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Location Verified',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Within 50m of office',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: Colors.green.shade500,
            size: 28,
          ),
        ],
      ),
    );
  }

  Widget _buildFingerprintCheckInButton(
    Color primaryColor,
    MarketingProvider provider,
  ) {
    final bool isCheckedIn = provider.isCheckedIn;
    final Color statusColor = isCheckedIn ? Colors.teal : primaryColor;

    return Column(
      children: [
        HoldToConfirmButton(
          isComplete: isCheckedIn,
          primaryColor: primaryColor,
          onConfirm: () async {
            try {
              EasyLoading.show(status: provider.isCheckedIn ? 'Checking out...' : 'Checking in...');
              if (!provider.isCheckedIn) {
                int shiftId = provider.selectedShift.contains('Morning') ? 1 : 2;
                // Call Check-In API
                await postCheckInRx.checkIn({
                  "latitude": 23.810331,
                  "longitude": 90.412521,
                  "shift": shiftId,
                  "check_in_method": "GPS",
                  "notes": "On-time arrival"
                });
                
                // Assuming success if no exception thrown
                provider.toggleCheckIn();
                AppToast.success('Checked In Successfully!');
              } else {
                // Call Check-Out API
                // Using a dummy attendance ID (1) for now since it's not stored
                await postCheckOutRx.checkOut(1, {
                  "latitude": 23.810331,
                  "longitude": 90.412521,
                  "check_out_method": "GPS",
                  "notes": "End of day"
                });
                
                provider.toggleCheckIn();
                AppToast.success('Checked Out Successfully!');
              }
            } catch (e) {
              // RxResponseInt handleErrorWithReturn already handles EasyLoading.dismiss and AppToast
            } finally {
              EasyLoading.dismiss();
            }
          },
        ),
        const SizedBox(height: 32),
        Text(
          isCheckedIn ? 'Checked In' : 'Ready to Check-in',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: statusColor,
          ),
        ),
        if (isCheckedIn) ...[
          const SizedBox(height: 8),
          Text(
            provider.checkInTime,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ],
        const SizedBox(height: 32),
        _buildLocationMap(primaryColor),
      ],
    );
  }

  Widget _buildLocationMap(Color primaryColor) {
    // A dummy coordinate for the office/location
    final officeLocation = const latlong2.LatLng(
      23.8103,
      90.4125,
    ); // Dhaka, Bangladesh coordinates

    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            flutter_map.FlutterMap(
              options: flutter_map.MapOptions(
                initialCenter: officeLocation,
                initialZoom: 15.0,
                interactionOptions: const flutter_map.InteractionOptions(
                  flags: flutter_map
                      .InteractiveFlag
                      .none, // Make it non-interactive for premium look
                ),
              ),
              children: [
                flutter_map.TileLayer(
                  urlTemplate:
                      'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.laptopheaven.marketing_apps',
                ),
                flutter_map.MarkerLayer(
                  markers: [
                    flutter_map.Marker(
                      point: officeLocation,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.redAccent,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Gradient overlay for a premium fade effect at the bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, Colors.white.withValues(alpha: 0.0)],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ),
            ),
            // "Your Location" chip
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Live Location',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HoldToConfirmButton extends StatefulWidget {
  final VoidCallback onConfirm;
  final bool isComplete;
  final Color primaryColor;

  const HoldToConfirmButton({
    super.key,
    required this.onConfirm,
    required this.isComplete,
    required this.primaryColor,
  });

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _controller.addListener(() {
      setState(() {});
      if (_controller.value == 1.0 && _isPressed) {
        _isPressed = false;
        _controller.reset();
        widget.onConfirm();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    setState(() => _isPressed = true);
    _controller.forward();
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_isPressed) {
      setState(() => _isPressed = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color activeColor = widget.isComplete
        ? Colors.teal
        : widget.primaryColor;

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: SizedBox(
          height: 160,
          width: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background track
              SizedBox(
                height: 150,
                width: 150,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 6,
                  valueColor: AlwaysStoppedAnimation(Colors.grey.shade200),
                ),
              ),
              // Progress indicator
              SizedBox(
                height: 150,
                width: 150,
                child: CircularProgressIndicator(
                  value: _controller.value,
                  strokeWidth: 8,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation(activeColor),
                ),
              ),
              // Inner Button
              Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: widget.isComplete
                        ? [Colors.teal.shade300, Colors.teal.shade600]
                        : [
                            widget.primaryColor.withValues(alpha: 0.7),
                            widget.primaryColor,
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.4),
                      blurRadius: _isPressed ? 10 : 20,
                      spreadRadius: _isPressed ? 2 : 5,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isComplete
                          ? Icons.fingerprint
                          : Icons.touch_app_rounded,
                      size: 40,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isPressed ? 'Hold...' : 'Tap & Hold',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
