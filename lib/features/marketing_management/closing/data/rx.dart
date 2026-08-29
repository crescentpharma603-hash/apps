import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/closing_model.dart';

class GetMonthlyClosingRx extends RxResponseInt<MonthlyClosingModel> {
  GetMonthlyClosingRx({required super.empty, required super.dataFetcher});

  ValueStream<MonthlyClosingModel> get getClosingData => dataFetcher.stream;

  Future<void> fetchMonthlyClosing(int month, int year) async {
    try {
      String path = "${Endpoints.monthlyClosingSheet()}?month=$month&year=$year";
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final parsed = MonthlyClosingModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch monthly closing');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
