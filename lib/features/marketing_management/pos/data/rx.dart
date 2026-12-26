import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../helpers/di.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/pos_models.dart';

class GetCustomersRx extends RxResponseInt<List<CustomerModel>> {
  GetCustomersRx({required super.empty, required super.dataFetcher});

  static const String _cacheStorageKey = 'cached_customers_v1';

  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(false);
  List<CustomerModel> _cachedCustomers = [];
  bool _cacheHydrated = false;
  Future<void>? _inFlightInitialFetch;
  CancelToken? _searchCancelToken;

  ValueStream<List<CustomerModel>> get getCustomersData => dataFetcher.stream;

  void _ensurePersistedCacheLoaded() {
    if (_cacheHydrated) return;
    _cacheHydrated = true;
    try {
      final raw = appData.read(_cacheStorageKey);
      if (raw is List && raw.isNotEmpty) {
        _cachedCustomers = raw
            .whereType<Map>()
            .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (_cachedCustomers.isNotEmpty &&
            (dataFetcher.valueOrNull == null ||
                dataFetcher.valueOrNull!.isEmpty)) {
          handleSuccessWithReturn(List<CustomerModel>.from(_cachedCustomers));
        }
      }
    } catch (_) {
      // Ignore corrupted local cache and fall back to network fetch.
    }
  }

  void _persistCache(List<CustomerModel> customers) {
    try {
      appData.write(
        _cacheStorageKey,
        customers.map((c) => c.toJson()).toList(),
      );
    } catch (_) {}
  }

  bool get hasCache {
    _ensurePersistedCacheLoaded();
    return _cachedCustomers.isNotEmpty;
  }

  void showCached() {
    _ensurePersistedCacheLoaded();
    if (_cachedCustomers.isNotEmpty) {
      handleSuccessWithReturn(List<CustomerModel>.from(_cachedCustomers));
    }
  }

  /// Immediately emits locally filtered customers from cache while a server
  /// search runs in parallel.
  void filterCached(String query) {
    _ensurePersistedCacheLoaded();
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      showCached();
      return;
    }
    if (_cachedCustomers.isEmpty) return;

    final matches = _cachedCustomers.where((customer) {
      final name = customer.name?.toLowerCase() ?? '';
      final phone = customer.phone?.toLowerCase() ?? '';
      final address = customer.address?.toLowerCase() ?? '';
      final code = customer.customerCode?.toLowerCase() ?? '';
      return name.contains(normalized) ||
          phone.contains(normalized) ||
          address.contains(normalized) ||
          code.contains(normalized);
    }).toList();

    handleSuccessWithReturn(matches);
  }

  List<CustomerModel> _parseCustomers(dynamic data) {
    final List<dynamic> results;
    if (data is Map) {
      final raw = data['results'] ?? data['data'] ?? const [];
      results = raw is List ? raw : const [];
    } else if (data is List) {
      results = data;
    } else {
      results = const [];
    }
    return results
        .whereType<Map>()
        .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> fetchCustomers({
    String? searchQuery,
    bool forceRefresh = false,
  }) async {
    _ensurePersistedCacheLoaded();
    final trimmedQuery = searchQuery?.trim() ?? '';

    if (trimmedQuery.isEmpty) {
      if (!forceRefresh && _cachedCustomers.isNotEmpty) {
        showCached();
        return;
      }
      if (_inFlightInitialFetch != null && !forceRefresh) {
        await _inFlightInitialFetch;
        return;
      }

      final future = _fetchInitialCustomers();
      _inFlightInitialFetch = future;
      try {
        await future;
      } finally {
        if (identical(_inFlightInitialFetch, future)) {
          _inFlightInitialFetch = null;
        }
      }
      return;
    }

    _searchCancelToken?.cancel('Superseded by newer customer search');
    final cancelToken = CancelToken();
    _searchCancelToken = cancelToken;

    isLoading.value = true;
    try {
      final response = await DioSingleton.instance.dio.get(
        Endpoints.searchCustomers(),
        queryParameters: {'search': trimmedQuery},
        cancelToken: cancelToken,
      );
      if (cancelToken.isCancelled) return;

      if (response.statusCode == 200) {
        final parsed = _parseCustomers(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch customers');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) return;
      handleErrorWithReturn(e);
    } catch (e) {
      handleErrorWithReturn(e);
    } finally {
      if (identical(_searchCancelToken, cancelToken)) {
        isLoading.value = false;
      }
    }
  }

  Future<void> _fetchInitialCustomers() async {
    isLoading.value = true;
    try {
      final response = await DioSingleton.instance.dio.get(
        Endpoints.searchCustomers(),
        queryParameters: {'page_size': 30},
        cancelToken: DioSingleton.cancelToken,
      );
      if (response.statusCode == 200) {
        final parsed = _parseCustomers(response.data);
        _cachedCustomers = parsed;
        _persistCache(parsed);
        handleSuccessWithReturn(List<CustomerModel>.from(parsed));
      } else if (_cachedCustomers.isEmpty) {
        handleErrorWithReturn('Failed to fetch customers');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) return;
      if (_cachedCustomers.isEmpty) {
        handleErrorWithReturn(e);
      }
    } catch (e) {
      if (_cachedCustomers.isEmpty) {
        handleErrorWithReturn(e);
      }
    } finally {
      isLoading.value = false;
    }
  }
}
class GetStockLevelsRx extends RxResponseInt<List<StockLevelModel>> {
GetStockLevelsRx({required super.empty, required super.dataFetcher});

ValueStream<List<StockLevelModel>> get getStockLevels => dataFetcher.stream;

Future<void> fetchStockLevels({int? productId}) async {
  try {
    String path = '${Endpoints.stockLevels()}?page_size=200';
    if (productId != null) {
      path += '&product=$productId';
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

  Future<CustomerModel?> addCustomer(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.addCustomer(), data);
      if (response.statusCode == 201 || response.statusCode == 200) {
        final parsed = CustomerModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
        return parsed;
      } else {
        throw 'Failed to add customer (Status ${response.statusCode})';
      }
    } on DioException catch (e) {
      String msg = 'Failed to add customer';
      if (e.response?.data != null) {
        final d = e.response!.data;
        if (d is Map) {
          final entries = d.entries.map((entry) {
            final val = entry.value is List ? (entry.value as List).join(", ") : entry.value;
            return '${entry.key}: $val';
          }).toList();
          msg = entries.join('\n');
        } else if (d is String) {
          msg = d;
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        msg = e.message!;
      }
      throw msg;
    } catch (e) {
      throw e.toString();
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
      Response response = await getHttp('${Endpoints.listWarehouses()}?page_size=100');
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