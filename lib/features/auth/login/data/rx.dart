import 'dart:developer';
import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/login_model.dart';
import '../../../../../helpers/di.dart';
import '../../../../../constants/app_constants.dart';
import '../../../../../networks/firebase/firebase_notification_service.dart';

class PostLoginRx extends RxResponseInt<LoginResponseModel> {
  PostLoginRx({required super.empty, required super.dataFetcher});

  ValueStream<LoginResponseModel> get getLoginData => dataFetcher.stream;

  Future<void> login(String username, String password) async {
    try {
      final data = {
        "username": username,
        "password": password
      };

      Response response = await postHttp(Endpoints.mpoLogin(), data);

      if (response.statusCode == 200) {
        log("=================== [LOGIN API RAW RESPONSE] ===================");
        log("Response Data: ${response.data}");
        log("===============================================================");

        final parsed = LoginResponseModel.fromJson(response.data);

        if (parsed.access != null) {
          // ✅ GET SharedPreferences instance (isolate-safe for background services)
          final prefs = await SharedPreferences.getInstance();

          // 1. Save Access Token to BOTH storage systems
          appData.write(kKeyAccessToken, parsed.access);
          await prefs.setString('access_token', parsed.access!);  // ✅ For background
          appData.write(kKeyIsLoggedIn, true);
          await prefs.setBool('is_logged_in', true);
          await appData.remove('tracking_manually_stopped');
          await prefs.remove('tracking_manually_stopped');

          // 2. Save Refresh Token to BOTH
          if (parsed.refresh != null) {
            appData.write('refresh_token', parsed.refresh);
            await prefs.setString('refresh_token', parsed.refresh!);  // ✅ For background
          }

          // 3. Save User ID to BOTH
          if (parsed.user != null) {
            final user = parsed.user!;
            final roleName = user.roleStr ?? user.roleObj?.roleName ?? '';
            final isSuper = user.isSuperuser ?? false;
            final isStaff = user.isStaff ?? false;

            appData.write(kKeyUserID, user.id);
            appData.write(kKeyUserName, user.username ?? '');
            appData.write('is_superuser', isSuper);
            appData.write('is_staff', isStaff);
            appData.write('role', roleName);
            appData.write('role_type', roleName);
            appData.write('role_name', roleName);

            if (user.id != null) await prefs.setInt('user_id', user.id!);
            await prefs.setString('username', user.username ?? '');
            await prefs.setBool('is_superuser', isSuper);
            await prefs.setBool('is_staff', isStaff);
            await prefs.setString('role', roleName);
            await prefs.setString('role_name', roleName);

            final bool hasSuperAdminPrivilege = isSuper ||
                isStaff ||
                roleName.toLowerCase().contains('super') ||
                roleName.toLowerCase().contains('admin');

            log("=================== [LOGIN USER & ROLE CHECK] ===================");
            log("User ID               : ${user.id}");
            log("Username              : ${user.username}");
            log("Employee ID           : ${user.employeeId}");
            log("Role Name             : $roleName");
            log("is_superuser (flag)   : $isSuper");
            log("is_staff (flag)       : $isStaff");
            log("Super Admin Access?   : ${hasSuperAdminPrivilege ? '✅ YES (SUPER ADMIN)' : '❌ NO (REGULAR USER)'}");
            log("Saved in appData      -> is_superuser: ${appData.read('is_superuser')}, role: ${appData.read('role')}");
            log("=================================================================");
          }

          // Update Dio headers for subsequent API calls
          DioSingleton.instance.update(parsed.access!);

          // Register device FCM token & connect order notification stream.
          FirebaseNotificationService.startForAuthenticatedUser();
        }

        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Login failed');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetProfileRx extends RxResponseInt<UserModel> {
  GetProfileRx({required super.empty, required super.dataFetcher});

  ValueStream<UserModel> get getProfileData => dataFetcher.stream;

  Future<void> fetchProfile() async {
    try {
      Response response = await getHttp(Endpoints.mpoProfile());
      if (response.statusCode == 200) {
        final parsed = UserModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch profile');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
