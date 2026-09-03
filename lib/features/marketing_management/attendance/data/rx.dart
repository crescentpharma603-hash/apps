import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/attendance_models.dart';

class PostCheckInRx extends RxResponseInt<CheckInResponseModel> {
  PostCheckInRx({required super.empty, required super.dataFetcher});

  ValueStream<CheckInResponseModel> get getCheckIn => dataFetcher.stream;

  Future<CheckInResponseModel?> checkIn(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.shiftCheckIn(), data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final parsed = CheckInResponseModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
        return parsed;
      } else {
        handleErrorWithReturn('Failed to check in');
        return null;
      }
    } catch (e) {
      handleErrorWithReturn(e);
      return null;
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

class GetTodayAttendanceRx extends RxResponseInt<TodayAttendanceModel> {
  GetTodayAttendanceRx({required super.empty, required super.dataFetcher});

  ValueStream<TodayAttendanceModel> get getTodayAttendance => dataFetcher.stream;

  Future<void> fetchToday() async {
    try {
      Response response = await getHttp(Endpoints.todayAttendance());
      if (response.statusCode == 200) {
        final parsed = TodayAttendanceModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch today\'s attendance');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetAttendanceSummaryRx extends RxResponseInt<AttendanceSummaryModel> {
  GetAttendanceSummaryRx({required super.empty, required super.dataFetcher});

  ValueStream<AttendanceSummaryModel> get getSummary => dataFetcher.stream;

  Future<void> fetchSummary(int month, int year) async {
    try {
      Response response = await getHttp(Endpoints.attendanceSummary(month, year));
      if (response.statusCode == 200) {
        final parsed = AttendanceSummaryModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch attendance summary');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetOfficeLocationsRx extends RxResponseInt<List<OfficeLocationModel>> {
  GetOfficeLocationsRx({required super.empty, required super.dataFetcher});

  ValueStream<List<OfficeLocationModel>> get getOfficeLocations => dataFetcher.stream;

  Future<void> fetchOfficeLocations() async {
    try {
      Response response = await getHttp(Endpoints.officeLocations());
      if (response.statusCode == 200) {
        final List<dynamic> jsonList = response.data is List ? response.data : [response.data];
        final parsed = jsonList.map((e) => OfficeLocationModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch office locations');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
