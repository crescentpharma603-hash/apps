import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart' as latlong2;
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../networks/api_acess.dart';
import './model/attendance_models.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<OfficeLocationModel> _officeLocations = [];
  TodayAttendanceModel? _todayAttendance;
  AttendanceSummaryModel? _monthlySummary;
  Position? _currentPosition;
  bool _isWithinGeofence = false;
  String _locationStatus = 'Fetching location...';
  final flutter_map.MapController _mapController = flutter_map.MapController();
  DateTime _selectedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    await Future.wait([
      _fetchOfficeLocations(),
      _fetchTodayAttendance(),
      _fetchMonthlySummary(),
      _getCurrentLocation(),
    ]);
  }

  Future<Position?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationStatus = 'GPS disabled');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _locationStatus = 'Location permission denied');
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationStatus = 'Location permission permanently denied');
        return null;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentPosition = position;
        _locationStatus = 'Location updated';
      });

      _validateGeofence(position);
      return position;
    } on TimeoutException {
      setState(() => _locationStatus = 'Location timeout');
    } catch (e) {
      setState(() => _locationStatus = 'Location error');
    }
    return null;
  }

  void _validateGeofence(Position position) {
    if (_officeLocations.isEmpty) {
      setState(() => _isWithinGeofence = true);
      return;
    }

    bool within = false;
    for (var office in _officeLocations) {
      if (office.latitude != null && office.longitude != null && office.radiusMeters != null) {
        double distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          office.latitude!,
          office.longitude!,
        );
        if (distance <= office.radiusMeters!) {
          within = true;
          break;
        }
      }
    }
    setState(() => _isWithinGeofence = within);
  }

  Future<void> _fetchOfficeLocations() async {
    await getOfficeLocationsRx.fetchOfficeLocations();
    getOfficeLocationsRx.getOfficeLocations.listen(
      (locations) => setState(() => _officeLocations = locations),
      onError: (_) => setState(() => _officeLocations = []),
    );
  }

  Future<void> _fetchTodayAttendance() async {
    await getTodayAttendanceRx.fetchToday();
    getTodayAttendanceRx.getTodayAttendance.listen(
      (attendance) => setState(() => _todayAttendance = attendance),
      onError: (_) => setState(() => _todayAttendance = null),
    );
  }

  Future<void> _fetchMonthlySummary() async {
    await getAttendanceSummaryRx.fetchSummary(_selectedMonth.month, _selectedMonth.year);
    getAttendanceSummaryRx.getSummary.listen(
      (summary) => setState(() => _monthlySummary = summary),
      onError: (_) => setState(() => _monthlySummary = null),
    );
  }

  void _onCheckInCheckOut(MarketingProvider provider) async {
    if (!_isWithinGeofence) {
      AppToast.error('You are not within office area');
      return;
    }

    Position? position = await _getCurrentLocation();
    if (position == null) {
      AppToast.error('Unable to get location. Please try again.');
      return;
    }

    try {
      EasyLoading.show(status: provider.isCheckedIn ? 'Checking out...' : 'Checking in...');
      if (!provider.isCheckedIn) {
        int shiftId = provider.selectedShift.contains('Morning') ? 1 : 2;

        final response = await postCheckInRx.checkIn({
          "latitude": position.latitude,
          "longitude": position.longitude,
          "shift": shiftId,
          "checkInMethod": "GPS",
          "checkInLocationName": "GPS Location",
          "notes": "On-time arrival"
        });

        if (response != null && response.id != null) {
          provider.setCurrentAttendanceId(response.id!);
          provider.toggleCheckIn();
          AppToast.success('Checked In Successfully!');
        }
      } else {
        int activeId = provider.currentAttendanceId ?? 0;
        if (activeId == 0) {
          AppToast.error("No active shift found. Please check in first.");
          return;
        }

        await postCheckOutRx.checkOut(activeId, {
          "latitude": position.latitude,
          "longitude": position.longitude,
          "checkOutLocationName": "GPS Location",
          "notes": "End of day"
        });

        provider.setCurrentAttendanceId(0);
        provider.toggleCheckIn();
        AppToast.success('Checked Out Successfully!');
      }
    } catch (e) {
      // Handled by Rx
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = context.watch<MarketingProvider>();

    bool isCheckedIn = _todayAttendance?.isCheckedIn ?? provider.isCheckedIn;
    String statusText = 'Ready to Check-in';
    if (_todayAttendance?.isCheckedOut ?? false) {
      statusText = 'Checked Out';
    } else if (_todayAttendance?.isCheckedIn ?? false) {
      statusText = 'Checked In';
    } else if (provider.isCheckedIn) {
      statusText = 'Checked In';
    }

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
      body: RefreshIndicator(
        onRefresh: _initializeScreen,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildShiftSelector(primaryColor, provider),
              const SizedBox(height: 16),
              _buildGpsStatusCard(primaryColor),
              const SizedBox(height: 16),
              _buildTodayStatusCard(primaryColor, isCheckedIn, statusText, provider),
              const SizedBox(height: 16),
              _buildMonthlySummaryCard(primaryColor),
              const SizedBox(height: 32),
              _buildCheckInButton(primaryColor, provider, isCheckedIn),
              const SizedBox(height: 32),
              _buildLocationMap(primaryColor),
            ],
          ),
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
    Color statusColor = _isWithinGeofence ? Colors.green : Colors.red;
    String statusLabel = _isWithinGeofence ? 'Within office area' : 'Outside office area';
    IconData statusIcon = _isWithinGeofence ? Icons.check_circle_rounded : Icons.cancel_rounded;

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
                Text(
                  _locationStatus,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusLabel,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(
            statusIcon,
            color: statusColor,
            size: 28,
          ),
        ],
      ),
    );
  }

  Widget _buildTodayStatusCard(Color primaryColor, bool isCheckedIn, String statusText, MarketingProvider provider) {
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCheckedIn ? Colors.teal.withValues(alpha: 0.1) : primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCheckedIn ? Icons.check_circle : Icons.schedule,
              color: isCheckedIn ? Colors.teal : primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _todayAttendance?.checkInTime != null
                      ? 'In: ${_todayAttendance!.checkInTime}'
                      : (isCheckedIn ? provider.checkInTime : 'No check-in today'),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                if (_todayAttendance?.checkOutTime != null)
                  Text(
                    'Out: ${_todayAttendance!.checkOutTime}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlySummaryCard(Color primaryColor) {
    if (_monthlySummary == null) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20.0),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly Summary',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedMonth,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                    helpText: 'Select Month',
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(primary: primaryColor),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) {
                    setState(() => _selectedMonth = picked);
                    _fetchMonthlySummary();
                  }
                },
                icon: Icon(Icons.calendar_month, size: 18, color: primaryColor),
                label: Text(
                  '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}',
                  style: TextStyle(color: primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem('Present', _monthlySummary?.presentDays ?? 0, Colors.green),
              _buildSummaryItem('Late', _monthlySummary?.lateDays ?? 0, Colors.orange),
              _buildSummaryItem('Absent', _monthlySummary?.absentDays ?? 0, Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckInButton(Color primaryColor, MarketingProvider provider, bool isCheckedIn) {
    return Column(
      children: [
        HoldToConfirmButton(
          isComplete: isCheckedIn,
          primaryColor: primaryColor,
          onConfirm: () => _onCheckInCheckOut(provider),
        ),
        const SizedBox(height: 32),
        Text(
          isCheckedIn ? 'Checked In' : 'Ready to Check-in',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isCheckedIn ? Colors.teal : primaryColor,
          ),
        ),
        if (isCheckedIn) ...[
          const SizedBox(height: 8),
          Text(
            _todayAttendance?.checkInTime != null
                ? 'Checked in at ${_todayAttendance!.checkInTime}'
                : provider.checkInTime,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLocationMap(Color primaryColor) {
    latlong2.LatLng center;
    if (_currentPosition != null) {
      center = latlong2.LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    } else if (_officeLocations.isNotEmpty && _officeLocations.first.latitude != null) {
      center = latlong2.LatLng(_officeLocations.first.latitude!, _officeLocations.first.longitude!);
    } else {
      center = const latlong2.LatLng(23.8103, 90.4125);
    }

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
              mapController: _mapController,
              options: flutter_map.MapOptions(
                initialCenter: center,
                initialZoom: 15.0,
                interactionOptions: const flutter_map.InteractionOptions(
                  flags: flutter_map.InteractiveFlag.none,
                ),
              ),
              children: [
                flutter_map.TileLayer(
                  urlTemplate: 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.laptopheaven.marketing_apps',
                ),
                flutter_map.MarkerLayer(
                  markers: [
                    if (_officeLocations.isNotEmpty)
                      ..._officeLocations.where((o) => o.latitude != null).map((office) {
                        return flutter_map.Marker(
                          point: latlong2.LatLng(office.latitude!, office.longitude!),
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.location_on,
                            color: Colors.redAccent,
                            size: 40,
                          ),
                        );
                      }),
                    if (_currentPosition != null)
                      flutter_map.Marker(
                        point: latlong2.LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                        width: 40,
                        height: 40,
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
              SizedBox(
                height: 150,
                width: 150,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 6,
                  valueColor: AlwaysStoppedAnimation(Colors.grey.shade200),
                ),
              ),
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
