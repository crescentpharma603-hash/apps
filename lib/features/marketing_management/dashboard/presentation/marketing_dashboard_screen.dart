import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../networks/dio/dio.dart';
import '../../../../networks/firebase/firebase_notification_service.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_constants.dart';
import '../../../../helpers/di.dart';
import '../presentation/model/report_models.dart';
import '../../pos/presentation/pos_screen.dart';
import '../../orders/presentation/my_orders_screen.dart';
import '../../tracking/presentation/gps_tracking_screen.dart';
import '../../closing/presentation/monthly_closing_screen.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../target_tracking/presentation/target_tracking_screen.dart';
import '../../allowance_bills/presentation/allowance_bill_screen.dart';
import '../../product_master/presentation/product_stock_master_screen.dart';
import 'package:get/get.dart';
import '../../../../route/app_pages.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';

class MarketingDashboardScreen extends StatefulWidget {
  const MarketingDashboardScreen({super.key});

  @override
  State<MarketingDashboardScreen> createState() =>
      _MarketingDashboardScreenState();
}

class _MarketingDashboardScreenState extends State<MarketingDashboardScreen> {
  bool _isSuperUser = false;

  bool _checkIsSuperUser() {
    final isSuper = appData.read('is_superuser') ?? false;
    final roleName = (appData.read('role_name') ??
            appData.read('role') ??
            appData.read('role_type'))
        as String?;
    final isStaff = appData.read('is_staff') ?? false;
    final username = appData.read(kKeyUserName);
    final userId = appData.read(kKeyUserID);

    final role = roleName?.toLowerCase() ?? '';
    final result = isSuper == true || isStaff == true || role.contains('super') || role.contains('admin');

    debugPrint('📊 [DASHBOARD USER CHECK] User: $username (ID: $userId) | role: $roleName | is_superuser: $isSuper => HAS_SUPER_ACCESS: $result');

    return result;
  }

  @override
  void initState() {
    super.initState();
    _isSuperUser = _checkIsSuperUser();
    getLiveSalesRx.fetchSalesAndCommission();
    getOrdersCountRx.fetchCount().catchError((_) {});
    // Warm up customer list cache right when dashboard opens.
    getCustomersRx.fetchCustomers(forceRefresh: true).catchError((_) {});
  }

  Future<bool> _showExitConfirmation() async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Exit App',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to exit the application?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'No',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Yes, Exit',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ) ??
        false;
  }

  // In your logout function (wherever it is in your code)
  Future<void> _logout() async {
    EasyLoading.show(status: 'Logging out...');

    try {
      // Unregister device token & close order notification stream before clearing auth.
      await FirebaseNotificationService.stopOnLogout();

      // 1. Clear GetStorage
      await appData.remove(kKeyAccessToken);
      await appData.remove('refresh_token');
      await appData.remove(kKeyUserID);
      await appData.remove(kKeyUserName);
      await appData.remove('role_name');
      await appData.remove('is_superuser');
      await appData.write(kKeyIsLoggedIn, false);
      await appData.remove('is_gps_tracking_active');

      // 2. Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('refresh_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.remove('role_name');
      await prefs.remove('is_superuser');
      await prefs.setBool('is_logged_in', false);
      await prefs.setBool('is_gps_tracking_active', false);

      // ✅ FIX: Call create() to build a completely fresh Dio instance without tokens
      DioSingleton.instance.create();

      // 3. Stop background GPS service if running
      try {
        final service = FlutterBackgroundService();
        final isRunning = await service.isRunning();
        if (isRunning) {
          service.invoke('stopService');
        }
      } catch (e) {
        print('Error stopping background service: $e');
      }

      EasyLoading.dismiss();
      Get.offAllNamed(Routes.LOGIN);

    } catch (e) {
      EasyLoading.dismiss();
      AppToast.error('Logout failed: $e');
      Get.offAllNamed(Routes.LOGIN);
    }
  }

  Future<void> _checkLocationAndNavigateToAttendance(BuildContext context) async {
    // Show explicit warning dialog
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.my_location, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            const Expanded(child: Text('Live Location Access')),
          ],
        ),
        content: const Text('To verify your attendance, we need to capture your live location. Do you want to proceed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColor),
            child: const Text('Proceed', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      AppToast.error('Please enable GPS to use Attendance.');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        AppToast.error('Location permission is required for Attendance.');
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      AppToast.error('Location permission permanently denied. Please enable it in Settings.');
      return;
    } 

    Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceScreen()));
  }
  Widget _buildDashboardCard({
    required BuildContext context,
    required String title,
    String? subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, size: 30, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            if (subtitle != null && subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, bool isSuperUser) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDark,
                  AppColors.primary,
                  AppColors.primaryLight,
                ],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: AppColors.primary),
                ),
                SizedBox(height: 10),
                Text(
                  'Crescent Pharma',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard, color: Colors.blue),
            title: const Text('Dashboard'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.point_of_sale, color: Colors.blue),
            title: const Text('POS & Billing'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PosScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.list_alt, color: AppColors.primary),
            title: const Text('My Orders'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen()));
            },
          ),

          ListTile(
            leading: const Icon(Icons.location_on, color: Colors.red),
            title: const Text('GPS Tracking'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const GpsTrackingScreen()));
            },
          ),

          ListTile(
            leading: const Icon(Icons.assessment, color: Colors.green),
            title: const Text('Monthly Closing'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyClosingScreen()));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.fingerprint, color: Colors.grey),
            title: const Text('Attendance'),
            onTap: () {
              Navigator.pop(context);
              _checkLocationAndNavigateToAttendance(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.track_changes, color: Colors.grey),
            title: const Text('Targets'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const TargetTrackingScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long, color: Colors.indigo),
            title: const Text('TA/DA Bill'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AllowanceBillScreen()));
            },
          ),
          if (isSuperUser)
            ListTile(
              leading: const Icon(Icons.inventory, color: Colors.teal),
              title: const Text('Product & Stock Master'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductStockMasterScreen()));
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Logout'),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSuperUser = _checkIsSuperUser();

    return WillPopScope(
      onWillPop: _showExitConfirmation,
      child: Scaffold(
        backgroundColor: AppColors.background,
        drawer: _buildDrawer(context, isSuperUser),
        appBar: AppBar(
          title: const Text('Marketing Dashboard'),
          centerTitle: true,
          elevation: 0,
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.account_circle, size: 28),
              tooltip: 'My Profile',
              onPressed: () => Navigator.pushNamed(context, '/profile'),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            if (mounted) {
              setState(() {
                _isSuperUser = _checkIsSuperUser();
              });
            }
            await Future.wait([
              getLiveSalesRx.fetchSalesAndCommission(),
              getOrdersCountRx.fetchCount().catchError((_) {}),
            ]);
          },
          child: Consumer<MarketingProvider>(
            builder: (context, provider, child) {
              final fallbackSeller = provider.currentSeller;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primary,
                            AppColors.primaryDark,
                          ],
                        ),
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                      ),
                      child: StreamBuilder<LiveSalesCommissionModel>(
                          stream: getLiveSalesRx.getSalesData,
                          builder: (context, snapshot) {
                            final data = snapshot.data;
                            final totalSales = double.tryParse(data?.totalAchievedRevenue ?? '') ?? fallbackSeller.totalSales;
                            final commission = double.tryParse(data?.totalEarnedCommission ?? '') ?? fallbackSeller.commissionEarned;
                            final mpoName = data?.employeeName ?? fallbackSeller.name;
                            final mpoId = data?.employeeId ?? fallbackSeller.id;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 30,
                                      backgroundColor: Colors.white,
                                      child: Icon(
                                        Icons.person,
                                        size: 40,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                    const SizedBox(width: 15),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Welcome, $mpoName',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'Seller ID: $mpoId',
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.8),
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 25),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildStatItem('Total Sales', '৳${totalSales.toStringAsFixed(2)}'),
                                    _buildStatItem('Commission', '৳${commission.toStringAsFixed(2)}'),
                                  ],
                                ),
                              ],
                            );
                          }
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                        childAspectRatio: 0.9,
                      ),
                      delegate: SliverChildListDelegate([
                        _buildDashboardCard(
                          context: context,
                          title: 'POS & Billing',
                          icon: Icons.point_of_sale,
                          color: Colors.blue,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PosScreen())),
                        ),
                        StreamBuilder<int>(
                          stream: getOrdersCountRx.getOrdersCount,
                          builder: (context, countSnap) {
                            final orderCount = countSnap.data;
                            return _buildDashboardCard(
                              context: context,
                              title: 'My Orders',
                              subtitle: orderCount != null
                                  ? '$orderCount Orders'
                                  : null,
                              icon: Icons.list_alt,
                              color: AppColors.primary,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MyOrdersScreen(),
                                ),
                              ),
                            );
                          },
                        ),

                        _buildDashboardCard(
                          context: context,
                          title: 'GPS Tracking',
                          icon: Icons.location_on,
                          color: Colors.red,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GpsTrackingScreen())),
                        ),
                        _buildDashboardCard(
                          context: context,
                          title: 'Monthly Closing',
                          icon: Icons.assessment,
                          color: Colors.green,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyClosingScreen())),
                        ),
                        _buildDashboardCard(
                          context: context,
                          title: 'Attendance',
                          icon: Icons.fingerprint,
                          color: Colors.grey,
                          onTap: () => _checkLocationAndNavigateToAttendance(context),
                        ),
                        _buildDashboardCard(
                          context: context,
                          title: 'TA/DA Bill',
                          icon: Icons.receipt_long,
                          color: Colors.indigo,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllowanceBillScreen())),
                        ),
                        _buildDashboardCard(
                          context: context,
                          title: 'Targets',
                          icon: Icons.track_changes,
                          color: Colors.grey,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TargetTrackingScreen())),
                        ),
                        if (isSuperUser)
                          _buildDashboardCard(
                            context: context,
                            title: 'Product & Stock Master',
                            icon: Icons.inventory,
                            color: Colors.teal,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductStockMasterScreen())),
                          ),
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
