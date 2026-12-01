import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

final class CustomTheme {
  CustomTheme._();
  static const MaterialColor kToDark = MaterialColor(
    0xFF0D7A5F, // CrescentPharma Emerald Teal
    <int, Color>{
      50: Color(0xFFE6F4F0),
      100: Color(0xFFC0E3D9),
      200: Color(0xFF96D0C0),
      300: Color(0xFF6CBDA7),
      400: Color(0xFF4CAE94),
      500: Color(0xFF0D7A5F),
      600: Color(0xFF0B6E55),
      700: Color(0xFF085F49),
      800: Color(0xFF064E3B),
      900: Color(0xFF043528),
    },
  );
  static ThemeData get mainTheme {
    return ThemeData(
      primaryColor: AppColors.allPrimaryColor,
      primarySwatch: CustomTheme.kToDark,
      scaffoldBackgroundColor: AppColors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.allPrimaryColor,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.allPrimaryColor),
        actionsIconTheme: IconThemeData(color: AppColors.allPrimaryColor),
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: AppColors.allPrimaryColor,
        ),
      ),
    );
  }
}
