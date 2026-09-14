import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/pos_models.dart';

class GetCustomersRx extends RxResponseInt<List<CustomerModel>> {
  GetCustomersRx({required super.empty, required super.dataFetcher});

  ValueStream<List<CustomerModel>> get getCustomersData => dataFetcher.stream;

  Future<void> fetchCustomers({String? searchQuery}) async {
    try {
      String path = Endpoints.searchCustomers();
      if (searchQuery != null && searchQuery.isNotEmpty) {
        path += "?search=$searchQuery";
      }
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? response.data['data'] ?? [];
        final parsed = results.map((e) => CustomerModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch customers');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
class GetStockLevelsRx extends RxResponseInt<List<StockLevelModel>> {
GetStockLevelsRx({required super.empty, required super.dataFetcher});

ValueStream<List<StockLevelModel>> get getStockLevels => dataFetcher.stream;

Future<void> fetchStockLevels({int? productId}) async {
  try {
    String path = Endpoints.stockLevels();
    if (productId != null) {
      path += '?product=$productId';
    }

    Response response = await getHttp(path);
    if (response.statusCode == 200) {
      final data = response.data;
      List<dynamic> results = [];

      // Handle paginated response
      if (data is Map) {
        if (data.containsKey('results') && data['results'] is List) {
          results = data['results'];
        } else if (data.containsKey('data') && data['data'] is List) {
          results = data['data'];
        }
      } else if (data is List) {
        results = data;
      }

      final parsed = results.map((e) => StockLevelModel.fromJson(e)).toList();
      handleSuccessWithReturn(parsed);
    } else {
      handleErrorWithReturn('Failed to fetch stock levels');
    }
  } catch (e) {
    handleErrorWithReturn(e);
  }
}
}
class PostCustomerRx extends RxResponseInt<CustomerModel> {
  PostCustomerRx({required super.empty, required super.dataFetcher});

  ValueStream<CustomerModel> get getCustomer => dataFetcher.stream;

  Future<void> addCustomer(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.addPharmacy(), data);
      if (response.statusCode == 201) {
        final parsed = CustomerModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to add customer');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetProductsRx extends RxResponseInt<List<ProductModel>> {
  GetProductsRx({required super.empty, required super.dataFetcher});

  ValueStream<List<ProductModel>> get getProductsData => dataFetcher.stream;

  Future<void> fetchProducts({String? searchQuery}) async {
    try {
      String path = Endpoints.listProducts();
      if (searchQuery != null && searchQuery.isNotEmpty) {
        path += "?search=$searchQuery";
      }
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? response.data['data'] ?? [];
        final parsed = results.map((e) => ProductModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch products');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetWarehousesRx extends RxResponseInt<List<WarehouseModel>> {
  GetWarehousesRx({required super.empty, required super.dataFetcher});

  ValueStream<List<WarehouseModel>> get getWarehousesData => dataFetcher.stream;

  Future<void> fetchWarehouses() async {
    try {
      Response response = await getHttp(Endpoints.listWarehouses());
      if (response.statusCode == 200) {
        List<dynamic> results = [];

        // Handle multiple possible response formats
        if (response.data is List) {
          // Plain array: [{id: 1, name: "..."}, ...]
          results = response.data;
        } else if (response.data is Map) {
          // Paginated: {count: 2, data: [...]} OR {results: [...]}
          results = response.data['data'] ?? response.data['results'] ?? [];
        }

        final parsed = results.map((e) => WarehouseModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch warehouses');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}