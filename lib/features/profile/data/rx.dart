import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../networks/dio/dio.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/rx_base.dart';
import '../../../helpers/di.dart';
import '../../../constants/app_constants.dart';
import '../../auth/login/presentation/model/login_model.dart';

class PatchProfileRx extends RxResponseInt<UserModel> {
  PatchProfileRx({required super.empty, required super.dataFetcher});

  ValueStream<UserModel> get getUpdatedProfile => dataFetcher.stream;

  Future<void> updateProfile(Map<String, dynamic> data) async {
    try {
      final userId = appData.read(kKeyUserID);
      if (userId == null) {
        handleErrorWithReturn('User ID not found');
        return;
      }
      final path = Endpoints.updateProfile().replaceAll('{id}', '$userId');
      Response response = await patchHttp(path, data);
      if (response.statusCode == 200) {
        final parsed = UserModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to update profile');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostChangePasswordRx extends RxResponseInt<dynamic> {
  PostChangePasswordRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getChangePasswordResult => dataFetcher.stream;

  Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      final data = {
        "current_password": currentPassword,
        "new_password": newPassword,
      };
      Response response = await postHttp(Endpoints.changePassword(), data);
      if (response.statusCode == 200) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to change password');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
