import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class TextFontStyle {
  //Initialising Constractor
  TextFontStyle._();

  // Custom Text  Style
  static final textStyleMontserrarTegular = TextStyle(
    fontFamily: 'Montserrat Regular',
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.50,
  );

  ///
  ///
  ///
  static final textStyle20PoppinsW400 = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 20.sp,
    fontWeight: FontWeight.w400,
  );
  static final textStyle18PoppinsW500 = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 18.sp,
    fontWeight: FontWeight.w500,
  );

  static var textStyle16PoppinsColorColorLight;
  static final textStyle16Poppins500494953 = TextStyle(
    color: const Color(0xFF494953),
    fontSize: 16.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: 0, // 0%
  );

  static final textStyle18Poppins6000 = TextStyle(
    color: const Color(0xFF222222),
    fontSize: 18.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle16Poppins500 = TextStyle(
    color: const Color(0xFFFFFFFF),
    fontSize: 16.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle12FFFFFFPoppins500 = TextStyle(
    color: const Color(0xFFFFFFFF),
    fontSize: 12.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w400,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle121C1C28Poppins400 = TextStyle(
    color: const Color(0xFF1C1C28),
    fontSize: 12.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w400,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle14Poppins300494953 = TextStyle(
    color: const Color(0xFF494953),
    fontSize: 14.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w500,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle12Poppins300494953 = TextStyle(
    color: const Color(0xFF494953),
    fontSize: 12.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w300,
    height: 1.50,
    letterSpacing: 0.30,
  );
  static final textStyle12Poppins400494953 = TextStyle(
    color: const Color(0xFF494953),
    fontSize: 12.sp,
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
  );
}



// import 'package:flutter/material.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:brand_bridge/constants/app_colors.dart';

// class TextFontStyle {
//   //Initialising Constractor
//   TextFontStyle._();

  
//   // Custom Text  Style

//   static final textStyle7Poppins4000cB5B5B5 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cB5B5B5,
//     fontSize: 8.sp,
//     fontWeight: FontWeight.w400,
//     height: 1.22,
//   );

//   static final textStyle10Poppins5000c6B6B6B = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.c6B6B6B,
//     fontSize: 10.h,
//     fontWeight: FontWeight.w500,
//   );

//   static final textStyle10Poppins4000c000000 = TextStyle(
//     color: Colors.black,
//     fontSize: 10.h,
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle11Poppins4000cFF8717 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cFF8717,
//     fontSize: 11.h,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle12Poppins400cFFFFFF = TextStyle(
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w700,
//     color: Colors.white,
//     fontSize: 12.h,
//     height: 1.50,
//   );

//   static final textStyle12Poppins500cB5B5B5 = TextStyle(
//     color: Color(0xFFB5B5B5),
//     fontSize: 12.sp,
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w500,
//     height: 1.83,
//   );

//   static final textStyle12Poppins6000c000000 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.c000000,
//     fontSize: 12.sp,
//     fontWeight: FontWeight.w600,
//   );

//   static final textStyle14Poppins4000c222222 = TextStyle(
//     color: Color(0xFF222222),
//     fontSize: 14.sp,
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w400,
//     height: 1.57,
//   );

//   static final textStyle14Poppins5000c222222 = TextStyle(
//     color: Color(0xFF222222),
//     fontSize: 14.sp,
//     fontFamily: 'Poppins Bold',
//     fontWeight: FontWeight.w500,
//     height: 1.57,
//   );

//   static final textStyle14Inter400c222222 = TextStyle(
//     fontFamily: 'Inter',
//     color: AppColors.c222222,
//     fontSize: 14.sp,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle14Poppins6000c000000 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.c000000,
//     fontSize: 14,
//     fontWeight: FontWeight.w600,
//   );

//   static final textStyle14PoppinsBold700 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cFFFFFF,
//     fontSize: 14.sp,
//     fontWeight: FontWeight.w700,
//   );



//   static final textStyle16Poppins = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.c000000,
//     fontSize: 16,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyleItalic16Poppins = TextStyle(
//     color: Colors.black,
//     fontSize: 24,
//     fontFamily: 'Poor Regular',
//     fontWeight: FontWeight.w400,
//     height: 1,
//   );

//   static final textStyle18BoldPoppins = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: Color(0xff3F414E),
//     fontSize: 17.sp,
//     fontWeight: FontWeight.w700,
//   );

//   static const textStyle16PoppinsBold500 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.c222222,
//     fontSize: 16,
//     fontWeight: FontWeight.w500,
//     height: 1.38,
//   );

//   static final textStyle16PoppinsBold600 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.c222222,
//     fontSize: 16.sp,
//     fontWeight: FontWeight.w600,
//     height: 1.38,
//   );
//   static final textStyle16w400cFFFFFF = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cFFFFFF,
//     fontSize: 16.sp,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle16Poppins7000cFFFFFF = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cFFFFFF,
//     fontSize: 16.sp,
//     fontWeight: FontWeight.w600,
//   );

//   static final textStyle16PoppinsColorColorLight = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cBABABA,
//     fontSize: 16.sp,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle18Poppins500c222222 = TextStyle(
//     color: Color(0xFF222222),
//     fontSize: 18.sp,
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w500,
//     height: 1.22,
//   );

//   static final textStyle20PoppinsW400 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cBABABA,
//     fontSize: 20.sp,
//     fontWeight: FontWeight.w400,
//   );

//   static final textStyle24PoppinsW500 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cFFFFFF,
//     fontSize: 24.sp,
//     fontWeight: FontWeight.w500,
//   );

//   static final textStyle24PoppinsBoldW600 = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cFFFFFF,
//     fontSize: 24.sp,
//     fontWeight: FontWeight.w600,
//     height: 1,
//     letterSpacing: 0.20,
//   );

//   static final textStyle20Poppins500c262626 = TextStyle(
//     color: Color(0xFF262626),
//     fontSize: 20.sp,
//     fontFamily: 'Poppins',
//     fontWeight: FontWeight.w500,
//     height: 1,
//   );

//   static final textStyle20PoppinsBoldW700cFFFFFF = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cFFFFFF,
//     fontSize: 20.sp,
//     fontWeight: FontWeight.w700,
//   );
//   static final textStyle20PoppinsBoldW400cFFFFFF = TextStyle(
//     fontFamily: 'Poppins Bold',
//     color: AppColors.cFFFFFF,
//     fontSize: 20.sp,
//     fontWeight: FontWeight.w300,
//   );

//   static final textStyle38RobotoW700 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.allPrimaryColor,
//     fontSize: 38.sp,
//     fontWeight: FontWeight.w700,
//   );

//   static final textStyle18PoppinsW500 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.c6B6B6B,
//     fontSize: 18.sp,
//     fontWeight: FontWeight.w500,
//   );
//   static final textStyle18PoppinsW700 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.c3F414E,
//     fontSize: 18.sp,
//     fontWeight: FontWeight.w700,
//   );

//   static final textStyle38PoppinsW600 = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.allPrimaryColor,
//     fontSize: 38.sp,
//     fontWeight: FontWeight.w600,
//   );

//   static final textStyle40Poppins700cFFFFFF = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cFFFFFF,
//     fontSize: 48.sp,
//     height: 1.31,
//     letterSpacing: 0.40,
//     fontWeight: FontWeight.w700,
//   );

//   static final textStyle50Poppins700cFFFFFF = TextStyle(
//     fontFamily: 'Poppins',
//     color: AppColors.cFFFFFF,
//     fontSize: 50.sp,
//     height: 1.50.h,
//     fontWeight: FontWeight.w700,
//   );

//   static final textStyle18Orbitron5000c77CFFF = TextStyle(
//     color: Color(0xff77CFFF),
//     fontSize: 60.sp,
//     fontFamily: 'Orbitron',
//     fontWeight: FontWeight.bold,
//   );

// }
