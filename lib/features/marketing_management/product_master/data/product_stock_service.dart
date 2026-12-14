import '../../../../networks/dio/dio.dart';
import '../../../../networks/endpoints.dart';
import 'models/product_stock_models.dart';

class ProductStockService {
  final DioSingleton _dioClient = DioSingleton.instance;
  int? totalProductCount;
  String? lastStockError;

  Future<List<ProductMasterModel>> getProducts({
    int page = 1,
    int pageSize = 100,
    String? search,
    int? categoryId,
  }) async {
    final products = <ProductMasterModel>[];
    final seenIds = <int>{};
    try {
      var currentPage = page;
      var hasNextPage = true;

      while (hasNextPage) {
        final queryParams = <String, dynamic>{
          'page': currentPage,
          'page_size': pageSize,
        };
        if (search != null && search.isNotEmpty) {
          queryParams['search'] = search;
        }
        if (categoryId != null) {
          queryParams['category'] = categoryId;
        }

        final response = await _dioClient.dio.get(
          Endpoints.listProducts(),
          queryParameters: queryParams,
        );

        final data = response.data;
        final nestedData = data is Map ? data['data'] : null;
        final pageData = nestedData is Map ? nestedData : data;
        final rawItems = pageData is Map
            ? (pageData['results'] ?? pageData['data'] ?? const [])
            : pageData;
        final items = rawItems is List ? rawItems : const [];

        final rawCount = data is Map
            ? (data['count'] ??
                  data['total'] ??
                  data['total_count'] ??
                  (nestedData is Map
                      ? (nestedData['count'] ?? nestedData['total'])
                      : null))
            : null;
        totalProductCount =
            int.tryParse(rawCount?.toString() ?? '') ?? totalProductCount;

        var addedCount = 0;
        for (final item in items) {
          if (item is! Map) continue;
          final parsed = ProductMasterModel.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id == 0 || seenIds.add(parsed.id)) {
            products.add(parsed);
            addedCount++;
          }
        }

        hasNextPage = _hasMorePages(
          pageData: pageData,
          itemsCount: items.length,
          addedCount: addedCount,
          loadedCount: products.length,
          totalCount: totalProductCount,
          pageSize: pageSize,
        );
        currentPage++;
      }

      return products;
    } catch (e) {
      return products;
    }
  }

  Future<List<BatchStockLevelModel>> getStockLevels({
    int page = 1,
    int pageSize = 100,
    String? search,
  }) async {
    final stockLevels = <BatchStockLevelModel>[];
    final seenIds = <int>{};
    lastStockError = null;
    try {
      var currentPage = page;
      var hasNextPage = true;

      while (hasNextPage) {
        final queryParams = <String, dynamic>{
          'page': currentPage,
          'page_size': pageSize,
        };
        if (search != null && search.isNotEmpty) {
          queryParams['search'] = search;
        }

        final response = await _dioClient.dio.get(
          Endpoints.stockLevels(),
          queryParameters: queryParams,
        );

        final data = response.data;
        final nestedData = data is Map ? data['data'] : null;
        final pageData = nestedData is Map ? nestedData : data;
        final rawItems = pageData is Map
            ? (pageData['results'] ?? pageData['data'] ?? const [])
            : pageData;
        final items = rawItems is List ? rawItems : const [];

        final rawCount = pageData is Map
            ? (pageData['count'] ??
                  pageData['total'] ??
                  pageData['total_count'])
            : (data is Map ? (data['count'] ?? data['total']) : null);
        final totalCount = int.tryParse(rawCount?.toString() ?? '');

        var addedCount = 0;
        for (final item in items) {
          if (item is! Map) continue;
          final parsed = BatchStockLevelModel.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id == 0 || seenIds.add(parsed.id)) {
            stockLevels.add(parsed);
            addedCount++;
          }
        }

        hasNextPage = _hasMorePages(
          pageData: pageData,
          itemsCount: items.length,
          addedCount: addedCount,
          loadedCount: stockLevels.length,
          totalCount: totalCount,
          pageSize: pageSize,
        );
        currentPage++;
      }

      return stockLevels;
    } catch (e) {
      lastStockError = e.toString();
      return stockLevels;
    }
  }

  bool _hasMorePages({
    required dynamic pageData,
    required int itemsCount,
    required int addedCount,
    required int loadedCount,
    required int? totalCount,
    required int pageSize,
  }) {
    if (itemsCount == 0 || addedCount == 0 || pageData is! Map) {
      return false;
    }
    if (pageData.containsKey('next')) {
      return pageData['next'] != null;
    }
    if (totalCount != null) {
      return loadedCount < totalCount;
    }
    return itemsCount >= pageSize;
  }

  Future<List<LowStockProductModel>> getLowStockProducts() async {
    try {
      final response = await _dioClient.dio.get('/api/products/low-stock/');
      final data = response.data;
      final List items = data is Map && data.containsKey('results')
          ? data['results']
          : (data is Map && data.containsKey('data')
                ? data['data']
                : (data is List ? data : []));

      return items.map((e) => LowStockProductModel.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<BatchStockLevelModel>> getExpiringBatches({int days = 90}) async {
    try {
      final response = await _dioClient.dio.get(
        '/api/products/expiring/',
        queryParameters: {'days': days},
      );
      final data = response.data;
      final List items = data is Map && data.containsKey('results')
          ? data['results']
          : (data is Map && data.containsKey('data')
                ? data['data']
                : (data is List ? data : []));

      return items.map((e) => BatchStockLevelModel.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<StockWarehouseModel>> getWarehouses() async {
    try {
      final response = await _dioClient.dio.get(
        Endpoints.listWarehouses(),
        queryParameters: {'is_active': true},
      );
      final data = response.data;
      final List items = data is Map && data.containsKey('data')
          ? data['data']
          : (data is Map && data.containsKey('results')
                ? data['results']
                : (data is List ? data : []));

      return items.map((e) => StockWarehouseModel.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> submitAdjustment(
    Map<String, dynamic> body,
  ) async {
    final response = await _dioClient.dio.post(
      Endpoints.adjustStock(),
      data: body,
    );
    return response.data is Map<String, dynamic>
        ? response.data
        : {'message': 'Adjustment successful'};
  }

  Future<Map<String, dynamic>> submitRecordMovement(
    Map<String, dynamic> body,
  ) async {
    final response = await _dioClient.dio.post(
      Endpoints.recordMovement(),
      data: body,
    );
    return response.data is Map<String, dynamic>
        ? response.data
        : {'message': 'Movement recorded successful'};
  }

  Future<void> updateStockLevel(int id, Map<String, dynamic> body) async {
    await _dioClient.dio.patch('${Endpoints.stockLevels()}$id/', data: body);
  }

  Future<void> deleteStockLevel(int id) async {
    await _dioClient.dio.delete('${Endpoints.stockLevels()}$id/');
  }

  Future<ProductMasterModel> createProduct(Map<String, dynamic> body) async {
    final response = await _dioClient.dio.post(
      Endpoints.listProducts(),
      data: body,
    );
    final data = response.data;
    final item = data is Map && data.containsKey('data')
        ? data['data']
        : response.data;
    return ProductMasterModel.fromJson(item);
  }

  Future<void> updateProduct(int id, Map<String, dynamic> body) async {
    await _dioClient.dio.patch(Endpoints.productDetail(id), data: body);
  }

  Future<void> deleteProduct(int id) async {
    await _dioClient.dio.delete(Endpoints.productDetail(id));
  }

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await _dioClient.dio.get('/api/categories/');
      final data = response.data;
      final List items = data is Map && data.containsKey('data')
          ? data['data']
          : (data is Map && data.containsKey('results')
                ? data['results']
                : (data is List ? data : []));
      return items.map((e) => CategoryModel.fromJson(e)).toList();
    } catch (e) {
      try {
        final response = await _dioClient.dio.get('/products/categories/');
        final data = response.data;
        final List items = data is Map && data.containsKey('data')
            ? data['data']
            : (data is Map && data.containsKey('results')
                  ? data['results']
                  : (data is List ? data : []));
        return items.map((e) => CategoryModel.fromJson(e)).toList();
      } catch (_) {
        return [];
      }
    }
  }
}
