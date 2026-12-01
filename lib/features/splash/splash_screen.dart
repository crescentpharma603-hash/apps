import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../helpers/di.dart';
import '../../networks/dio/dio.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../route/app_pages.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  void _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 2));

    final isLoggedIn = appData.read(kKeyIsLoggedIn) ?? false;
    final accessToken = appData.read(kKeyAccessToken);

    if (isLoggedIn && accessToken != null) {
      DioSingleton.instance.update(accessToken);
      Get.offAllNamed(Routes.MARKETING_DASHBOARD);
    } else {
      Get.offAllNamed(Routes.LOGIN);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.rocket_launch, size: 100, color: AppColors.primary),
            SizedBox(height: 24),
            Text(
              'Crescent Pharma',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 16),
            CircularProgressIndicator(color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
