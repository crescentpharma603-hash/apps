import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';  // ✅ ADD
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/login_model.dart';
import '../../../../../helpers/di.dart';
import '../../../../../constants/app_constants.dart';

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
        final parsed = LoginResponseModel.fromJson(response.data);

        if (parsed.access != null) {
          // ✅ GET SharedPreferences instance (isolate-safe for background services)
          final prefs = await SharedPreferences.getInstance();

          // 1. Save Access Token to BOTH storage systems
          appData.write(kKeyAccessToken, parsed.access);
          await prefs.setString('access_token', parsed.access!);  // ✅ For background
          appData.write(kKeyIsLoggedIn, true);
          await prefs.setBool('is_logged_in', true);

          // 2. Save Refresh Token to BOTH
          if (parsed.refresh != null) {
            appData.write('refresh_token', parsed.refresh);
            await prefs.setString('refresh_token', parsed.refresh!);  // ✅ For background
          }

          // 3. Save User ID to BOTH
          if (parsed.user?.id != null) {
            appData.write(kKeyUserID, parsed.user!.id);
            appData.write(kKeyUserName, parsed.user!.username ?? '');
            appData.write('is_superuser', parsed.user!.isSuperuser ?? false);
            await prefs.setInt('user_id', parsed.user!.id!);  // ✅ For background
            await prefs.setString('username', parsed.user!.username ?? '');
            await prefs.setBool('is_superuser', parsed.user!.isSuperuser ?? false);
          }

          // Update Dio headers for subsequent API calls
          DioSingleton.instance.update(parsed.access!);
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