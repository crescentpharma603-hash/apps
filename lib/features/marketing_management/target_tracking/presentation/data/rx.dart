import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../common_wigdets/app_toast.dart';
import '../../../../../constants/app_constants.dart';
import '../../../../../helpers/di.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';

class PostTargetRx extends RxResponseInt<dynamic> {
  PostTargetRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getTargetResult => dataFetcher.stream;

  Future<void> assignAmountTarget(String title, double amount) async {
    try {
      final userId = appData.read(kKeyUserID);
      if (userId == null) {
        handleErrorWithReturn('User not logged in');
        return;
      }

      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, 1).toIso8601String().split('T')[0];
      final endDate = DateTime(now.year, now.month + 1, 0).toIso8601String().split('T')[0];

      // Try ALL possible target_type values (lowercase, uppercase, with/without _BASED)
      final possibleTypes = [
        'amount', 'AMOUNT', 'Amount',
        'quantity', 'QUANTITY', 'Quantity',
        'revenue', 'REVENUE', 'Revenue',
        'sales', 'SALES', 'Sales',
        'monetary', 'MONETARY', 'Monetary',
        'amount_based', 'AMOUNT_BASED', 'Amount_Based',
        'quantity_based', 'QUANTITY_BASED', 'Quantity_Based',
        'revenue_based', 'REVENUE_BASED', 'Revenue_Based',
        'target_amount', 'TARGET_AMOUNT',
        'target_quantity', 'TARGET_QUANTITY',
        'financial', 'FINANCIAL',
        'units', 'UNITS',
      ];

      Response? response;
      String? workingType;
      String lastError = '';

      for (var type in possibleTypes) {
        final data = {
          "assignedToId": userId,
          "title": title,
          "target_type": type,
          "target_amount": amount.toStringAsFixed(2),
          "start_date": startDate,
          "end_date": endDate,
          "product_items": []
        };

        try {
          response = await postHttp(Endpoints.createTarget(), data);
          if (response.statusCode == 201 || response.statusCode == 200) {
            workingType = type;
            break;
          }
        } catch (e) {
          // Extract error message to see what's invalid
          if (e is DioException && e.response?.data != null) {
            final errorData = e.response!.data;
            if (errorData is Map && errorData['targetType'] != null) {
              lastError = errorData['targetType'].toString();
            }
          }
          continue;
        }
      }

      if (response != null && (response.statusCode == 201 || response.statusCode == 200)) {
        handleSuccessWithReturn(response.data);
        appData.write('working_target_type', workingType);
        AppToast.success('Target created with type: $workingType');
      } else {
        // Show the actual error from backend
        handleErrorWithReturn('Invalid target_type. Last error: $lastError. Please check backend model choices.');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }

  // ✅ ADD THIS METHOD
  Future<void> assignProductTarget(Map<String, dynamic> targetData) async {
    try {
      Response response = await postHttp(Endpoints.createTarget(), targetData);
      if (response.statusCode == 201 || response.statusCode == 200) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to create product target');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}