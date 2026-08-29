import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/report_models.dart';

class GetLiveSalesRx extends RxResponseInt<LiveSalesCommissionModel> {
  GetLiveSalesRx({required super.empty, required super.dataFetcher});

  ValueStream<LiveSalesCommissionModel> get getSalesData => dataFetcher.stream;

  Future<void> fetchSalesAndCommission({String? startDate, String? endDate}) async {
    try {
      String path = Endpoints.liveSalesCommission();
      if (startDate != null && endDate != null) {
        path += "?start_date=$startDate&end_date=$endDate";
      }
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final parsed = LiveSalesCommissionModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch sales commission');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetTargetAchievementRx extends RxResponseInt<TargetAchievementModel> {
  GetTargetAchievementRx({required super.empty, required super.dataFetcher});

  ValueStream<TargetAchievementModel> get getTargetData => dataFetcher.stream;

  Future<void> fetchTargetAchievement() async {
    try {
      Response response = await getHttp(Endpoints.liveTargetBreakdown());
      if (response.statusCode == 200) {
        final parsed = TargetAchievementModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch target achievement');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
