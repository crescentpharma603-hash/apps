import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/attendance_models.dart';

class PostAttendanceRx extends RxResponseInt<CheckInResponseModel> {
  PostAttendanceRx({required super.empty, required super.dataFetcher});

  ValueStream<CheckInResponseModel> get getAttendanceResponse => dataFetcher.stream;

  /// Handles BOTH check-in and check-out via the same endpoint
  /// The backend automatically determines which action to perform
  Future<CheckInResponseModel?> toggleAttendance(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.checkIn(), data);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final parsed = CheckInResponseModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
        return parsed;
      } else {
        handleErrorWithReturn('Failed to record attendance');
        return null;
      }
    } catch (e) {
      handleErrorWithReturn(e);
      rethrow;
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
        final data = response.data;
        List<dynamic> jsonList = [];

        // ✅ Handle paginated response structure
        if (data is Map) {
          if (data.containsKey('data') && data['data'] is List) {
            jsonList = data['data'];
          } else if (data.containsKey('results') && data['results'] is List) {
            jsonList = data['results'];
          }
        } else if (data is List) {
          jsonList = data;
        }

        if (jsonList.isEmpty) {
          print('⚠️ Warning: No office locations found in response');
        }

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