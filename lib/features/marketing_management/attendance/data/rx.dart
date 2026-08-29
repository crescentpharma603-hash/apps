import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/attendance_models.dart';

class PostCheckInRx extends RxResponseInt<CheckInResponseModel> {
  PostCheckInRx({required super.empty, required super.dataFetcher});

  ValueStream<CheckInResponseModel> get getCheckIn => dataFetcher.stream;

  Future<void> checkIn(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.shiftCheckIn(), data);
      if (response.statusCode == 201) {
        final parsed = CheckInResponseModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to check in');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostCheckOutRx extends RxResponseInt<dynamic> {
  PostCheckOutRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getCheckOut => dataFetcher.stream;

  Future<void> checkOut(int attendanceId, Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.shiftCheckOut(attendanceId), data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to check out');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
