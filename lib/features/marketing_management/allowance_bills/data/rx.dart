import 'package:dio/dio.dart';
import '../../../../../networks/dio/dio.dart';

class AllowanceBillsRx {
  static Future<Response> getMonthlyGrid(int month, int year) async {
    return await DioSingleton.instance.dio.get('/api/allowance-bills/monthly-grid/', queryParameters: {'month': month, 'year': year});
  }

  static Future<Response> saveSheet(Map<String, dynamic> data) async {
    return await DioSingleton.instance.dio.post('/api/allowance-bills/save-sheet/', data: data);
  }

  static Future<Response> getMyBills() async {
    return await DioSingleton.instance.dio.get('/api/allowance-bills/my-bills/');
  }
}
