import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../model/reporting_model.dart';

class GetConsolidatedReportRx extends RxResponseInt<ConsolidatedReportModel> {
  GetConsolidatedReportRx({required super.empty, required super.dataFetcher});

  ValueStream<ConsolidatedReportModel> get getConsolidatedReport => dataFetcher.stream;

  Future<void> fetchReport({String? startDate, String? endDate}) async {
    try {
      String path = Endpoints.consolidatedReport();
      final queryParams = <String, String>{};
      if (startDate != null) queryParams['start_date'] = startDate;
      if (endDate != null) queryParams['end_date'] = endDate;

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final parsed = ConsolidatedReportModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch consolidated report');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class ReportingRx {
  // Rx subjects
}
