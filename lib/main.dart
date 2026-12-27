import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter;
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:provider/provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'common_wigdets/custom_theme.dart';
import 'constants/app_colors.dart';
import 'constants/app_constants.dart';
import 'provider/marketing_provider.dart';
import 'route/app_pages.dart';
import 'helpers/di.dart';
import 'networks/firebase/firebase_notification_service.dart';
import 'services/background_location_service.dart';
import 'networks/internet_checker/internet_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init skipped: $e');
  }

  // 1. Initialize Storage FIRST
  await GetStorage.init();

  // 2. Initialize GetIt (appData)
  await diSetup();
  Get.put(InternetController());

  // 3. Initialize notifications & background location service
  await FirebaseNotificationService.initialize();
  await initializeBackgroundService();

  final bool isLoggedIn = appData.read(kKeyIsLoggedIn) ?? false;
  final String initialRoute = isLoggedIn ? Routes.MARKETING_DASHBOARD : Routes.LOGIN;

  if (isLoggedIn) {
    FirebaseNotificationService.startForAuthenticatedUser();
  }
  await FirebaseNotificationService.handleInitialMessage();

  runApp(MyApp(initialRoute: initialRoute));
}

class MyApp extends StatefulWidget {
  final String initialRoute;

  const MyApp({super.key, required this.initialRoute});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FirebaseNotificationService.ensureNotificationPermission();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      FirebaseNotificationService.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final customTheme = CustomThemeProvider();
    final uiTheme = customTheme.currentTheme;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => customTheme),
        ChangeNotifierProvider(create: (_) => MarketingProvider()),
      ],
      child: Theme(
        data: uiTheme,
        child: GetMaterialApp(
          title: 'Crescent Pharma',
          debugShowCheckedModeBanner: false,
          theme: flutter.ThemeData(
            brightness: uiTheme.brightness,
            primaryColor: uiTheme.primaryColor,
            scaffoldBackgroundColor: uiTheme.scaffoldBackgroundColor,
            colorScheme: flutter.ColorScheme.fromSeed(
              seedColor: uiTheme.primaryColor,
              primary: uiTheme.primaryColor,
              secondary: AppColors.primaryLight,
              surface: AppColors.surface,
              brightness: uiTheme.brightness,
            ),
            progressIndicatorTheme: flutter.ProgressIndicatorThemeData(
              color: uiTheme.primaryColor,
            ),
            textSelectionTheme: flutter.TextSelectionThemeData(
              cursorColor: uiTheme.primaryColor,
              selectionColor: uiTheme.primaryColor.withValues(alpha: 0.2),
              selectionHandleColor: uiTheme.primaryColor,
            ),
          ),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          initialRoute: widget.initialRoute,
          getPages: AppPages.routes,
          builder: EasyLoading.init(),
        ),
      ),
    );
  }
}