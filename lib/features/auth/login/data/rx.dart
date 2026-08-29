import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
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
          appData.write(kKeyAccessToken, parsed.access);
          appData.write(kKeyIsLoggedIn, true);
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
