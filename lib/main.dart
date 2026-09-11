import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:provider/provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'common_wigdets/custom_theme.dart';
import 'constants/app_constants.dart';
import 'provider/marketing_provider.dart';
import 'route/app_pages.dart';
import 'helpers/di.dart';
import 'services/background_location_service.dart';
import 'networks/internet_checker/internet_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Storage FIRST
  await GetStorage.init();

  // 2. Initialize GetIt (appData)
  await diSetup();
  Get.put(InternetController());

  // 3. Initialize background service
  await initializeBackgroundService();

  // ✅ FIX: Check persistent login state BEFORE runApp
  final bool isLoggedIn = appData.read(kKeyIsLoggedIn) ?? false;
  final String initialRoute = isLoggedIn ? Routes.MARKETING_DASHBOARD : Routes.LOGIN;

  runApp(MyApp(initialRoute: initialRoute));
}

class MyApp extends StatelessWidget {
  final String initialRoute; // ✅ Add this parameter

  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CustomThemeProvider()),
        ChangeNotifierProvider(create: (_) => MarketingProvider()),
      ],
      child: Consumer<CustomThemeProvider>(
        builder: (context, themeProvider, child) {
          return GetMaterialApp(
            title: 'Crescent Pharma',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.currentTheme,
            initialRoute: initialRoute, // ✅ Use the dynamic route
            getPages: AppPages.routes,
            builder: EasyLoading.init(),
          );
        },
      ),
    );
  }
}