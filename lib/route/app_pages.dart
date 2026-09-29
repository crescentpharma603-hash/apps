import 'package:get/get.dart';

import '../features/auth/login/presentation/login_screen.dart';

import '../features/splash/splash_screen.dart';
import '../features/auth/register/register_screen.dart';
import '../features/home/buyer_home_screen.dart';
import '../features/wallet/wallet_screen.dart';
import '../features/profile/presentation/profile_screen.dart';

import '../features/marketing_management/dashboard/presentation/marketing_dashboard_screen.dart';
import '../features/marketing_management/target_tracking/presentation/target_tracking_screen.dart';
import '../features/marketing_management/attendance/presentation/attendance_screen.dart';
import '../features/marketing_management/reporting/presentation/reporting_screen.dart';
import '../features/marketing_management/allowance_bills/presentation/allowance_bill_screen.dart';
import '../features/marketing_management/allowance_bills/presentation/allowance_history_screen.dart';

part 'app_routes.dart';

class AppPages {
  static const INITIAL = Routes.LOGIN;

  static final routes = [
    GetPage(
      name: Routes.SPLASH,
      page: () => const SplashScreen(),
    ),
    GetPage(
      name: Routes.LOGIN,
      page: () => const LoginScreen(),
    ),
    GetPage(
      name: Routes.REGISTER,
      page: () => const RegisterScreen(),
    ),
    GetPage(
      name: Routes.CLIENT_HOME,
      page: () => const BuyerHomeScreen(),
    ),
    GetPage(
      name: Routes.WALLET,
      page: () => const WalletScreen(),
    ),
    GetPage(
      name: Routes.PROFILE,
      page: () => const ProfileScreen(),
    ),
    GetPage(
      name: Routes.MARKETING_DASHBOARD,
      page: () => const MarketingDashboardScreen(),
    ),
    GetPage(
      name: Routes.TARGET_TRACKING,
      page: () => const TargetTrackingScreen(),
    ),
    GetPage(
      name: Routes.ATTENDANCE,
      page: () => const AttendanceScreen(),
    ),
    GetPage(
      name: Routes.REPORTING,
      page: () => const ReportingScreen(),
    ),
    GetPage(
      name: Routes.ALLOWANCE_BILL,
      page: () => const AllowanceBillScreen(),
    ),
    GetPage(
      name: Routes.ALLOWANCE_HISTORY,
      page: () => const AllowanceHistoryScreen(),
    ),
  ];
}
