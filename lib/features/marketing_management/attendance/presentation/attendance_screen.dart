import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart' as latlong2;
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../networks/api_acess.dart';
import '../../../../services/background_location_service.dart';
import '../../tracking/data/tracking_control.dart';
import '../../tracking/presentation/gps_tracking_screen.dart';
import './model/attendance_models.dart';
import 'package:geocoding/geocoding.dart'; // ✅ CORRECT IMPORT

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
  String _locationStatus = 'Fetching location...';
  final flutter_map.MapController _mapController = flutter_map.MapController();
  DateTime _selectedMonth = DateTime.now();

  // ✅ Track stream subscriptions to cancel in dispose
  StreamSubscription? _officeSub;
  StreamSubscription? _todaySub;
  StreamSubscription? _summarySub;

  // ✅ Loading state to prevent double-taps
  bool _isProcessing = false;
  StreamSubscription<Position>? _positionStreamSubscription;

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  @override
  void dispose() {
    _officeSub?.cancel();
    _todaySub?.cancel();
    _summarySub?.cancel();
    _positionStreamSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initializeScreen() async {
    await Future.wait([
      _fetchOfficeLocations(),
      _fetchTodayAttendance(),
      _fetchMonthlySummary(),
      _getCurrentLocation(),
      _syncTrackingStatus(),
    ]);
  }

  Future<void> _syncTrackingStatus() async {
    try {
      await getTrackingStatusRx.fetchStatus();
      final statusData = getTrackingStatusRx.getStatusData.value;
      if (!mounted || statusData is! Map) return;
      final raw = statusData['is_tracking_active'] ??
          statusData['isTrackingActive'] ??
          statusData['isGpsTrackingActive'];
      if (raw is bool) {
        context.read<MarketingProvider>().isGpsTrackingActive = raw;
      }
    } catch (_) {}
  }
  Future<String> _getAreaName(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final area = place.subLocality ?? place.locality ?? place.subAdministrativeArea;
        final city = place.administrativeArea ?? place.country;

        if (area != null && city != null) {
          return '$area, $city';
        } else if (area != null) {
          return area;
        } else if (city != null) {
          return city;
        }
      }
      return 'GPS Location';
    } catch (e) {
      print('Geocoding error: $e');
      return 'GPS Location';
    }
  }
  Future<Position?> _getCurrentLocation() async {
    if (!mounted) return null;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _locationStatus = 'GPS disabled');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) setState(() => _locationStatus = 'Location permission denied');
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locationStatus = 'Location permission permanently denied');
        return null;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 15),
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _locationStatus = 'Location updated';
        });
        _mapController.move(
          latlong2.LatLng(position.latitude, position.longitude),
          15.0,
        );
      }

      // Start continuous background stream to refine accuracy (like Google Maps)
      _positionStreamSubscription?.cancel();
      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      ).listen((Position newPosition) {
        if (newPosition.accuracy > 100) return; // Ignore very bad initial pings

        if (mounted) {
          setState(() {
            _currentPosition = newPosition;
            _locationStatus = 'Live tracking...';
          });
          _mapController.move(
            latlong2.LatLng(newPosition.latitude, newPosition.longitude),
            15.0,
          );
        }
      });

      return position;
    } on TimeoutException {
      if (mounted) setState(() => _locationStatus = 'Location timeout');
    } catch (e) {
      if (mounted) setState(() => _locationStatus = 'Location error');
    }
    return null;
  }



  Future<void> _fetchOfficeLocations() async {
    _officeSub?.cancel();
    await getOfficeLocationsRx.fetchOfficeLocations();
    _officeSub = getOfficeLocationsRx.getOfficeLocations.listen(
          (locations) {
        if (mounted) setState(() => _officeLocations = locations);
      },
      onError: (_) {
        if (mounted) setState(() => _officeLocations = []);
      },
    );
  }

  Future<void> _fetchTodayAttendance() async {
    _todaySub?.cancel();
    await getTodayAttendanceRx.fetchToday();
    _todaySub = getTodayAttendanceRx.getTodayAttendance.listen(
          (attendance) {
        if (mounted) setState(() => _todayAttendance = attendance);
      },
      onError: (_) {
        if (mounted) setState(() => _todayAttendance = null);
      },
    );
  }

  Future<void> _fetchMonthlySummary() async {
    _summarySub?.cancel();
    await getAttendanceSummaryRx.fetchSummary(_selectedMonth.month, _selectedMonth.year);
    _summarySub = getAttendanceSummaryRx.getSummary.listen(
          (summary) {
        if (mounted) setState(() => _monthlySummary = summary);
      },
      onError: (_) {
        if (mounted) setState(() => _monthlySummary = null);
      },
    );
  }

  bool get _isCheckedIn {
    if (_todayAttendance?.records != null &&
        _todayAttendance!.records!.isNotEmpty) {
      return _todayAttendance!.records!.any(
        (r) => r.checkInTime != null && r.checkOutTime == null,
      );
    }
    if (_todayAttendance != null) {
      return _todayAttendance!.hasCheckedIn == true &&
          _todayAttendance!.checkOutTime == null;
    }
    return false;
  }

  bool get _isCompleted {
    return _todayAttendance?.hasCheckedIn == true &&
        _todayAttendance?.checkOutTime != null;
  }

  void _onCheckInCheckOut(MarketingProvider provider, int shiftNumber) async {
    if (_isProcessing) return;

    // Check if this specific shift is already completed
    if (_todayAttendance?.isShiftCompleted(shiftNumber) ?? false) {
      AppToast.info('This shift is already completed for today');
      return;
    }

    final isShiftActive = _todayAttendance?.isShiftCheckedIn(shiftNumber) ?? false;

    // Show confirmation dialog for CHECKOUT only
    if (isShiftActive) {
      final shouldProceed = await _showCheckoutConfirmationDialog(shiftNumber);
      if (shouldProceed != true) return;
    }

    setState(() => _isProcessing = true);

    // Get the latest position explicitly on button click for maximum accuracy
    Position? position;
    try {
      EasyLoading.show(status: 'Getting your accurate location...');
      position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 15),
      );
    } catch (e) {
      debugPrint('GPS Fetch Error: $e');
      position = _currentPosition;
    }

    EasyLoading.dismiss();

    if (position == null) {
      AppToast.error('Unable to get accurate location. Please enable Precise Location/GPS and try again.');
      if (mounted) setState(() => _isProcessing = false);
      return;
    }

    debugPrint('CURRENT GPS LAT: ${position.latitude}');
    debugPrint('CURRENT GPS LNG: ${position.longitude}');
    debugPrint('CURRENT GPS ACCURACY: ${position.accuracy}');

    // Block coarse cell-tower fixes (500m-2000m) while permitting indoor fused fixes
    if (position.accuracy > 100) {
      AppToast.error('GPS signal is weak (${position.accuracy.toStringAsFixed(0)}m). Please move near a window or turn on Wi-Fi and try again.');
      if (mounted) setState(() => _isProcessing = false);
      return;
    }

    // ✅ Get exact place/area name from coordinates
    final exactPlace =
        await resolveExactPlaceName(position.latitude, position.longitude) ??
            await _getAreaName(position);

    try {
      final action = isShiftActive ? 'Checking out...' : 'Checking in...';
      EasyLoading.show(status: action);

      if (!isShiftActive && !await requestTrackingPermissions()) {
        AppToast.error(
          'Live tracking permission is required to check in. Tracking will be visible in your device notification.',
        );
        return;
      }

      final data = {
        "latitude": position.latitude,
        "longitude": position.longitude,
        "shift": shiftNumber,
        "location_name": exactPlace,
      };

      debugPrint('--- ATTENDANCE API PAYLOAD ---');
      debugPrint(data.toString());
      debugPrint('------------------------------');

      final response = await postAttendanceRx.toggleAttendance(data);

      debugPrint('--- BACKEND API RESPONSE ---');
      debugPrint(response.toString());
      debugPrint('----------------------------');

      EasyLoading.dismiss();

      if (response != null && response.id != null) {
        String? trackingError;
        final hasAnotherActiveShift = isShiftActive &&
            (_todayAttendance?.records?.any(
                  (record) =>
                      record.shift != shiftNumber &&
                      record.checkInTime != null &&
                      record.checkOutTime == null,
                ) ??
                false);
        try {
          await setGpsTrackingActive(
            active: !isShiftActive || hasAnotherActiveShift,
            provider: provider,
          );
        } catch (e) {
          trackingError = e.toString();
        }

        if (isShiftActive) {
          // Checked out
          provider.setAttendanceIdForShift(shiftNumber, null);
          provider.setShiftCheckedInStatus(shiftNumber, false);
          AppToast.success('Shift ${shiftNumber == 1 ? "Morning" : "Evening"} - Checked Out!');
        } else {
          // Checked in
          provider.setAttendanceIdForShift(shiftNumber, response.id!);
          provider.setShiftCheckedInStatus(shiftNumber, true);
          AppToast.success('Shift ${shiftNumber == 1 ? "Morning" : "Evening"} - Checked In!');
        }
        if (trackingError != null) {
          AppToast.error(
            'Attendance was saved, but live tracking could not be updated: $trackingError',
          );
        }
        _fetchTodayAttendance();
      } else {
        AppToast.error('Unable to record attendance. Please try again.');
        _fetchTodayAttendance();
      }
    } catch (e) {
      EasyLoading.dismiss();
      print('Attendance error: $e');
      AppToast.error('Failed to record attendance');
      _fetchTodayAttendance();
    } finally {
      EasyLoading.dismiss();
      if (mounted) setState(() => _isProcessing = false);
    }
  }
  Future<bool?> _showCheckoutConfirmationDialog(int shiftNumber) async {
    String timeWorked = 'Unknown';
    String currentLocationName = 'Fetching location...';

    // ✅ Get current physical coordinates for Check-Out
    if (_currentPosition != null) {
      currentLocationName = '${_currentPosition!.latitude}, ${_currentPosition!.longitude}';
    } else {
      currentLocationName = 'Location not detected';
    }

    // ✅ Get the record for the specific shift
    final record = _todayAttendance?.getRecordByShift(shiftNumber);

    if (record?.checkInTime != null) {
      try {
        final checkInDateTime = DateTime.parse(record!.checkInTime!).toLocal();
        final now = DateTime.now();
        final duration = now.difference(checkInDateTime);
        final hours = duration.inHours;
        final minutes = duration.inMinutes % 60;
        timeWorked = '${hours}h ${minutes}m';
      } catch (e) {
        timeWorked = 'Unable to calculate';
      }
    }

    final shiftName = shiftNumber == 1 ? 'Morning Shift' : 'Evening Shift';
    final reasonController = TextEditingController();

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
              const SizedBox(width: 8),
              Expanded(child: Text('Confirm Check Out')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Show which shift is being checked out
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        shiftNumber == 1 ? Icons.wb_sunny : Icons.nightlight_round,
                        color: Colors.blue.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          shiftName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Time worked info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.schedule, size: 20, color: Colors.orange.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Time Worked: $timeWorked',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (record?.checkInTime != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Checked in at: ${_formatTime(record!.checkInTime!)}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.location_on, size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Current GPS: $currentLocationName',
                              style: TextStyle(fontSize: 12, color: Colors.blue.shade800, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Are you sure you want to check out from this shift?',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Reason for checkout (optional)',
                    hintText: 'e.g., End of shift, Personal emergency',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.note_alt),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final provider = context.read<MarketingProvider>();
                if (reasonController.text.trim().isNotEmpty) {
                  provider.setCheckoutReason(reasonController.text.trim());
                }
                Navigator.pop(ctx, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Check Out'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = context.watch<MarketingProvider>();

    final isCheckedIn = _isCheckedIn;
    final isCompleted = _isCompleted;

    String statusText;
    if (isCompleted) {
      statusText = 'Completed for Today';
    } else if (isCheckedIn) {
      statusText = 'Checked In';
    } else {
      statusText = 'Ready to Check-in';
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
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildShiftSelector(primaryColor, provider),
              const SizedBox(height: 16),
              _buildGpsStatusCard(primaryColor),
              const SizedBox(height: 16),
              _buildTrackingControlCard(primaryColor, provider),
              const SizedBox(height: 16),
              _buildTodayStatusCard(primaryColor, isCheckedIn, isCompleted, statusText),
              const SizedBox(height: 16),
              _buildMonthlySummaryCard(primaryColor),
              const SizedBox(height: 32),
              _buildShiftCards(primaryColor, provider),
              const SizedBox(height: 32),
              _buildLocationMap(primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackingControlCard(
    Color primaryColor,
    MarketingProvider provider,
  ) {
    final isTracking = provider.isGpsTrackingActive;
    final statusColor = isTracking ? Colors.green.shade700 : Colors.grey.shade700;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isTracking ? Colors.green.shade50 : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTracking ? Colors.green.shade300 : Colors.blue.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isTracking ? Icons.gps_fixed : Icons.gps_not_fixed,
                color: statusColor,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Live GPS Tracking',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isTracking ? Colors.green.shade600 : Colors.grey.shade500,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isTracking ? 'TRACKING ON' : 'TRACKING OFF',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Live GPS tracking turns ON automatically when you Check In and turns OFF when you Check Out.',
            style: TextStyle(
              color: Colors.blueGrey.shade800,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GpsTrackingScreen(),
                      ),
                    );
                    if (mounted) {
                      _syncTrackingStatus();
                    }
                  },
                  icon: Icon(Icons.map_outlined, size: 18, color: primaryColor),
                  label: Text(
                    'GPS Tracking Map',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: BorderSide(color: primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
    final hasLocation = _currentPosition != null;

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
              hasLocation ? Icons.location_on_rounded : Icons.location_off_rounded,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  hasLocation
                      ? '${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}'
                      : 'GPS location not available',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            hasLocation ? Icons.check_circle_rounded : Icons.error_rounded,
            color: hasLocation ? Colors.green : Colors.orange,
            size: 28,
          ),
        ],
      ),
    );
  }

  Widget _buildTodayStatusCard(Color primaryColor, bool isCheckedIn, bool isCompleted, String statusText) {
    IconData statusIcon;
    Color statusColor;

    if (isCompleted) {
      statusIcon = Icons.check_circle_outline;
      statusColor = Colors.blue;
    } else if (isCheckedIn) {
      statusIcon = Icons.check_circle;
      statusColor = Colors.teal;
    } else {
      statusIcon = Icons.schedule;
      statusColor = primaryColor;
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: statusColor, size: 28),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (_todayAttendance?.checkInTime != null)
                  Text(
                    'In: ${_formatTime(_todayAttendance!.checkInTime!)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  )
                else
                  Text(
                    'No check-in today',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                if (_todayAttendance?.checkOutTime != null)
                  Text(
                    'Out: ${_formatTime(_todayAttendance!.checkOutTime!)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String isoTime) {
    try {
      final dateTime = DateTime.parse(isoTime).toLocal();
      final hour = dateTime.hour;
      final minute = dateTime.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:$minute $period';
    } catch (e) {
      return isoTime;
    }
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
          // ✅ FIX: Use Row with Expanded to prevent overflow
          Row(
            children: [
              Expanded(
                child: Text(
                  'Monthly Summary',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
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
                icon: Icon(Icons.calendar_month, size: 16, color: primaryColor),
                label: Text(
                  '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}',
                  style: TextStyle(color: primaryColor, fontSize: 13),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

  Widget _buildShiftCards(Color primaryColor, MarketingProvider provider) {
    return Column(
      children: [
        // Morning Shift Card
        _buildShiftCard(
          shiftNumber: 1,
          shiftName: 'Morning Shift',
          shiftTime: '9:00 AM - 5:00 PM',
          icon: Icons.wb_sunny,
          primaryColor: primaryColor,
          provider: provider,
        ),
        const SizedBox(height: 16),

        // Evening Shift Card
        _buildShiftCard(
          shiftNumber: 2,
          shiftName: 'Evening Shift',
          shiftTime: '3:00 PM - 11:00 PM',
          icon: Icons.nightlight_round,
          primaryColor: primaryColor,
          provider: provider,
        ),
      ],
    );
  }

  Widget _buildShiftCard({
    required int shiftNumber,
    required String shiftName,
    required String shiftTime,
    required IconData icon,
    required Color primaryColor,
    required MarketingProvider provider,
  }) {
    final record = _todayAttendance?.getRecordByShift(shiftNumber);
    final isShiftActive = _todayAttendance?.isShiftCheckedIn(shiftNumber) ?? false;
    final isShiftCompleted = _todayAttendance?.isShiftCompleted(shiftNumber) ?? false;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isShiftCompleted) {
      statusColor = Colors.blue;
      statusText = 'Completed';
      statusIcon = Icons.check_circle;
    } else if (isShiftActive) {
      statusColor = Colors.orange;
      statusText = 'Active';
      statusIcon = Icons.play_circle;
    } else {
      statusColor = Colors.grey;
      statusText = 'Not Started';
      statusIcon = Icons.schedule;
    }

    return Container(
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
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: statusColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shiftName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      shiftTime,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 16, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Times
          if (record != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  if (record.checkInTime != null)
                    _timeRow('Check In', _formatTime(record.checkInTime!)),
                  if (record.checkOutTime != null) ...[
                    const SizedBox(height: 8),
                    _timeRow('Check Out', _formatTime(record.checkOutTime!)),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Action button
          HoldToConfirmButton(
            isComplete: isShiftCompleted,
            isActive: isShiftActive,
            isProcessing: _isProcessing,
            primaryColor: primaryColor,
            onConfirm: () => _onCheckInCheckOut(provider, shiftNumber),
          ),
        ],
      ),
    );
  }

  Widget _timeRow(String label, String time) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          time,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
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

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'If GPS is inaccurate, tap the map to adjust your location.',
                style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 250,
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
        child: flutter_map.FlutterMap(
          mapController: _mapController,
          options: flutter_map.MapOptions(
            initialCenter: center,
            initialZoom: 15.0,
            onTap: (tapPosition, point) {
              setState(() {
                _currentPosition = Position(
                  longitude: point.longitude,
                  latitude: point.latitude,
                  timestamp: DateTime.now(),
                  accuracy: 1.0,
                  altitude: 0.0,
                  altitudeAccuracy: 0.0,
                  heading: 0.0,
                  headingAccuracy: 0.0,
                  speed: 0.0,
                  speedAccuracy: 0.0,
                );
              });
            },
          ),
          children: [
            flutter_map.TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.marketing_apps',
            ),
            flutter_map.MarkerLayer(
              markers: [
                ..._officeLocations.where((o) => o.latitude != null).map((office) {
                  return flutter_map.Marker(
                    point: latlong2.LatLng(office.latitude!, office.longitude!),
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.business,
                      color: Colors.redAccent,
                      size: 32,
                    ),
                  );
                }),
                if (_currentPosition != null)
                  flutter_map.Marker(
                    point: latlong2.LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blueAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.3),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      ),
      ],
    );
  }
}

class HoldToConfirmButton extends StatefulWidget {
  final VoidCallback onConfirm;
  final bool isComplete;
  final bool isActive;
  final bool isProcessing;
  final Color primaryColor;

  const HoldToConfirmButton({
    super.key,
    required this.onConfirm,
    required this.isComplete,
    required this.isActive,
    required this.isProcessing,
    required this.primaryColor,
  });

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;
  bool _hasConfirmed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _controller.addListener(() {
      if (mounted) setState(() {});
      if (_controller.value == 1.0 && _isPressed && !_hasConfirmed) {
        _hasConfirmed = true;
        _isPressed = false;
        widget.onConfirm();
      }
    });
  }

  @override
  void didUpdateWidget(HoldToConfirmButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isProcessing && !widget.isProcessing) {
      _hasConfirmed = false;
      _controller.reset();
    }
    if (oldWidget.isActive != widget.isActive) {
      _hasConfirmed = false;
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (widget.isProcessing || widget.isComplete) return;
    setState(() {
      _isPressed = true;
      _hasConfirmed = false;
    });
    _controller.forward();
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_isPressed && !_hasConfirmed) {
      setState(() => _isPressed = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    Color activeColor;
    IconData icon;
    String label;

    if (widget.isComplete) {
      activeColor = Colors.blue;
      icon = Icons.check_circle;
      label = 'Completed';
    } else if (widget.isActive) {
      activeColor = Colors.orange;
      icon = Icons.logout;
      label = _isPressed ? 'Hold to Check Out...' : 'Hold to Check Out';
    } else {
      activeColor = widget.primaryColor;
      icon = Icons.login;
      label = _isPressed ? 'Hold to Check In...' : 'Hold to Check In';
    }

    final isDisabled = widget.isProcessing || widget.isComplete;

    return Listener(
      onPointerDown: isDisabled ? null : _onPointerDown,
      onPointerUp: isDisabled ? null : _onPointerUp,
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Opacity(
          opacity: isDisabled ? 0.6 : 1.0,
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
                          ? [Colors.blue.shade300, Colors.blue.shade600]
                          : widget.isActive
                          ? [Colors.orange.shade300, Colors.orange.shade600]
                          : [
                        widget.primaryColor.withValues(alpha: 0.7),
                        widget.primaryColor,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: _isPressed ? 0.4 : 0.2),
                        blurRadius: _isPressed ? 10 : 20,
                        spreadRadius: _isPressed ? 2 : 5,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 40, color: Colors.white),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isProcessing)
                  Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.3),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}