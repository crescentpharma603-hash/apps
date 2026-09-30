import 'package:dio/dio.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../networks/endpoints.dart';

class AllowanceBillsRx {
  static Future<Response> getMonthlyGrid(int month, int year) async {
    return await DioSingleton.instance.dio.get(Endpoints.allowanceBillGrid(month, year));
  }

  static Future<Response> saveSheet(Map<String, dynamic> data) async {
    return await DioSingleton.instance.dio.post(Endpoints.saveAllowanceSheet(), data: data);
  }

  static Future<Response> getMyBills() async {
    return await DioSingleton.instance.dio.get(Endpoints.allowanceBillHistory());
  }
}
