import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'common_wigdets/custom_theme.dart';
import 'provider/marketing_provider.dart';
import 'route/app_pages.dart';
import 'helpers/di.dart';
import 'services/background_location_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await diSetup();
  await initializeBackgroundService();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
            initialRoute: AppPages.INITIAL,
            getPages: AppPages.routes,
            builder: EasyLoading.init(),
          );
        },
      ),
    );
  }
}
