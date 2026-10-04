import 'package:dio/dio.dart';
import 'package:marketing_apps/common_wigdets/app_toast.dart';
import 'package:marketing_apps/networks/dio/dio.dart';
import 'package:marketing_apps/networks/endpoints.dart';
import 'package:marketing_apps/features/marketing_management/stock_transfer/data/models/stock_transfer_models.dart';

class StockTransferService {
  Future<List<WarehouseModel>> getWarehouses() async {
    try {
      Response response = await getHttp(Endpoints.listWarehouses());
      if (response.statusCode == 200) {
        List data = response.data['data'] ?? [];
        return data.map((e) => WarehouseModel.fromJson(e)).toList();
      }
    } catch (e) {
      AppToast.error('Failed to load warehouses');
    }
    return [];
  }

  Future<List<StockLevelModel>> getStockLevels(int warehouseId) async {
    try {
      Response response = await getHttp('${Endpoints.stockLevels()}?warehouse=$warehouseId&page_size=100');
      if (response.statusCode == 200) {
        List data = response.data['data'] ?? [];
        return data.map((e) => StockLevelModel.fromJson(e)).toList();
      }
    } catch (e) {
      AppToast.error('Failed to load stock levels');
    }
    return [];
  }

  Future<bool> createStockTransfer(CreateTransferRequest request) async {
    try {
      Response response = await postHttp(Endpoints.stockTransfers(), request.toJson());
      if (response.statusCode == 201 || response.statusCode == 200) {
        AppToast.success('Stock transfer completed successfully');
        return true;
      }
    } on DioException catch (e) {
      String errorMessage = "Failed to create transfer";
      if (e.response?.data != null && e.response!.data is Map) {
        if (e.response!.data['error'] != null) {
          errorMessage = e.response!.data['error'].toString();
        } else {
          errorMessage = e.response!.data.toString();
        }
      }
      AppToast.error(errorMessage);
    } catch (e) {
      AppToast.error(e.toString());
    }
    return false;
  }
}
