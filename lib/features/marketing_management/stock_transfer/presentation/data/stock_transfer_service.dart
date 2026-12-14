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
        final body = response.data;
        final List data = body is Map
            ? (body['data'] is List
                ? body['data']
                : (body['results'] as List? ?? []))
            : (body is List ? body : []);
        return data.map((e) => WarehouseModel.fromJson(e)).toList();
      }
    } catch (e) {
      AppToast.error('Failed to load warehouses');
    }
    return [];
  }

  Future<List<StockLevelModel>> getStockLevels(int warehouseId) async {
    final stockLevels = <StockLevelModel>[];
    final seenIds = <int>{};
    try {
      var page = 1;
      var hasNext = true;
      while (hasNext) {
        final response = await getHttp(
          '${Endpoints.stockLevels()}?warehouse=$warehouseId&page=$page&page_size=100',
        );
        if (response.statusCode != 200) break;
        final body = response.data;
        final nested = body is Map ? body['data'] : null;
        final pageData = nested is Map ? nested : body;
        final rawItems = pageData is Map
            ? (pageData['results'] ??
                  (pageData['data'] is List ? pageData['data'] : const []))
            : pageData;
        final items = rawItems is List ? rawItems : const [];
        var added = 0;
        for (final item in items) {
          if (item is! Map) continue;
          final parsed = StockLevelModel.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id == 0 || seenIds.add(parsed.id)) {
            stockLevels.add(parsed);
            added++;
          }
        }
        hasNext =
            pageData is Map &&
            pageData['next'] != null &&
            items.isNotEmpty &&
            added > 0;
        page++;
      }
      return stockLevels;
    } catch (e) {
      AppToast.error('Failed to load stock levels');
    }
    return stockLevels;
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

  Future<List<StockTransferModel>> getStockTransfers() async {
    final transfers = <StockTransferModel>[];
    try {
      var page = 1;
      var hasNext = true;
      while (hasNext) {
        final response = await getHttp(
          '${Endpoints.stockTransfers()}?page=$page&page_size=100',
        );
        final body = response.data;
        final List items = body is Map
            ? (body['results'] as List? ??
                (body['data'] is List ? body['data'] as List : []))
            : (body is List ? body : []);
        transfers.addAll(items.map((item) => StockTransferModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            )));
        hasNext = body is Map && body['next'] != null && items.isNotEmpty;
        page++;
      }
    } on DioException catch (e) {
      AppToast.error(_errorMessage(e, 'Failed to load stock transfers'));
    } catch (_) {
      AppToast.error('Failed to load stock transfers');
    }
    return transfers;
  }

  Future<bool> updateStockTransfer({
    required int id,
    required CreateTransferRequest request,
  }) async {
    try {
      final response = await putHttp(
        Endpoints.stockTransferDetail(id),
        request.toJson(),
      );
      if (response.statusCode == 200) {
        AppToast.success('Stock transfer updated successfully');
        return true;
      }
    } on DioException catch (e) {
      AppToast.error(_errorMessage(e, 'Failed to update stock transfer'));
    } catch (_) {
      AppToast.error('Failed to update stock transfer');
    }
    return false;
  }

  Future<bool> deleteStockTransfer(int id) async {
    try {
      final response = await deleteHttp(Endpoints.stockTransferDetail(id));
      if (response.statusCode == 204 || response.statusCode == 200) {
        AppToast.success('Stock transfer deleted successfully');
        return true;
      }
    } on DioException catch (e) {
      AppToast.error(_errorMessage(e, 'Failed to delete stock transfer'));
    } catch (_) {
      AppToast.error('Failed to delete stock transfer');
    }
    return false;
  }

  String _errorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    if (data is Map) {
      return (data['detail'] ?? data['error'] ?? data['message'] ?? fallback).toString();
    }
    return fallback;
  }
}
