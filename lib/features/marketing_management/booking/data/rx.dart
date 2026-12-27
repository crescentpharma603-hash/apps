import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/order_model.dart';

class OrdersPageResult {
  final List<OrderModel> orders;
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final bool hasNextPage;

  const OrdersPageResult({
    required this.orders,
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.hasNextPage,
  });
}

class GetOrdersRx extends RxResponseInt<List<OrderModel>> {
  GetOrdersRx({required super.empty, required super.dataFetcher});

  ValueStream<List<OrderModel>> get getOrdersData => dataFetcher.stream;

  Future<OrdersPageResult> fetchMyOrdersPage({
    int page = 1,
    int pageSize = 100,
    String? status,
  }) async {
    final queryParams = <String>[
      'page=$page',
      'page_size=$pageSize',
    ];
    if (status != null && status.isNotEmpty) {
      queryParams.add('status=$status');
    }

    final Response response = await getHttp(
      '${Endpoints.myOrders()}?${queryParams.join('&')}',
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to load orders (${response.statusCode})');
    }

    final body = response.data;
    List<dynamic> rawList = [];
    int totalCount = 0;
    int currentPage = page;
    int totalPages = 1;
    bool hasNextPage = false;

    if (body is List) {
      rawList = body;
      totalCount = body.length;
    } else if (body is Map) {
      final list = body['results'] ?? body['data'];
      if (list is List) rawList = list;
      totalCount = (body['count'] is int)
          ? body['count'] as int
          : int.tryParse(body['count']?.toString() ?? '') ?? rawList.length;
      currentPage = (body['current_page'] is int)
          ? body['current_page'] as int
          : int.tryParse(body['current_page']?.toString() ?? '') ?? page;
      totalPages = (body['total_pages'] is int)
          ? body['total_pages'] as int
          : int.tryParse(body['total_pages']?.toString() ?? '') ?? 1;
      hasNextPage = body['next'] != null || currentPage < totalPages;
    }

    final parsed = rawList
        .whereType<Map>()
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return OrdersPageResult(
      orders: parsed,
      totalCount: totalCount,
      currentPage: currentPage,
      totalPages: totalPages,
      hasNextPage: hasNextPage,
    );
  }

  Future<void> fetchOrders({String? status, String? paymentStatus, bool? isBranchBooking, String? startDate, String? endDate, int? page, int? pageSize}) async {
    try {
      String path = Endpoints.myOrders();
      List<String> queryParams = [];
      if (status != null) queryParams.add("status=$status");
      if (paymentStatus != null) queryParams.add("payment_status=$paymentStatus");
      if (isBranchBooking != null) queryParams.add("is_branch_booking=$isBranchBooking");
      if (startDate != null) queryParams.add("start_date=$startDate");
      if (endDate != null) queryParams.add("end_date=$endDate");
      if (page != null) queryParams.add("page=$page");
      if (pageSize != null) queryParams.add("page_size=$pageSize");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? response.data['data'] ?? [];
        final parsed = results.map((e) => OrderModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch orders');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }

  // ✅ NEW: Fetch drafts from dedicated endpoint
  Future<void> fetchDrafts() async {
    try {
      Response response = await getHttp(Endpoints.myDrafts());
      if (response.statusCode == 200) {
        // Handle both array response and paginated response
        final data = response.data;
        List<dynamic> results = [];

        if (data is List) {
          results = data;
        } else if (data is Map) {
          results = data['results'] ?? data['data'] ?? [];
        }

        final parsed = results.map((e) => OrderModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch drafts');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostOrderRx extends RxResponseInt<OrderModel> {
  PostOrderRx({required super.empty, required super.dataFetcher});

  ValueStream<OrderModel> get getOrder => dataFetcher.stream;

  Future<OrderModel?> createOrder(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.createOrder(), data);
      if (response.statusCode == 201 || response.statusCode == 200) {
        final rawBody = response.data;
        Map<String, dynamic> orderJson = {};
        if (rawBody is Map) {
          final inner = rawBody['data'] ?? rawBody['order'] ?? rawBody['result'];
          if (inner is Map) {
            orderJson = Map<String, dynamic>.from(inner);
          } else {
            orderJson = Map<String, dynamic>.from(rawBody);
          }
        }
        final parsed = OrderModel.fromJson(orderJson);
        handleSuccessWithReturn(parsed);
        return parsed;
      } else {
        handleErrorWithReturn('Failed to create order');
        return null;
      }
    } catch (e) {
      handleErrorWithReturn(e);
      rethrow;
    }
  }
}

class GetOrdersCountRx extends RxResponseInt<int> {
  GetOrdersCountRx({required super.empty, required super.dataFetcher});

  ValueStream<int> get getOrdersCount => dataFetcher.stream;

  Future<void> fetchCount({bool? isBranchBooking, String? startDate, String? endDate}) async {
    try {
      String path = Endpoints.myOrders();
      List<String> queryParams = [];
      if (isBranchBooking != null) queryParams.add("is_branch_booking=$isBranchBooking");
      if (startDate != null) queryParams.add("start_date=$startDate");
      if (endDate != null) queryParams.add("end_date=$endDate");
      queryParams.add("page=1");
      queryParams.add("page_size=1");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final count = response.data['count'] ?? 0;
        handleSuccessWithReturn(count);
      } else {
        handleErrorWithReturn('Failed to fetch orders count');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetSamplesCountRx extends RxResponseInt<int> {
  GetSamplesCountRx({required super.empty, required super.dataFetcher});

  ValueStream<int> get getSamplesCount => dataFetcher.stream;

  Future<void> fetchCount({String? startDate, String? endDate}) async {
    try {
      String path = Endpoints.mySampleDistribution();
      List<String> queryParams = [];
      if (startDate != null) queryParams.add("start_date=$startDate");
      if (endDate != null) queryParams.add("end_date=$endDate");
      queryParams.add("page=1");
      queryParams.add("page_size=1");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final count = response.data['count'] ?? response.data.length;
        if (count is int) {
          handleSuccessWithReturn(count);
        } else {
          handleSuccessWithReturn(0);
        }
      } else {
        handleErrorWithReturn('Failed to fetch samples count');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetBookingsCountRx extends RxResponseInt<int> {
  GetBookingsCountRx({required super.empty, required super.dataFetcher});

  ValueStream<int> get getBookingsCount => dataFetcher.stream;

  Future<void> fetchCount({String? startDate, String? endDate}) async {
    try {
      String path = Endpoints.myOrders();
      List<String> queryParams = [];
      queryParams.add("is_branch_booking=true");
      if (startDate != null) queryParams.add("start_date=$startDate");
      if (endDate != null) queryParams.add("end_date=$endDate");
      queryParams.add("page=1");
      queryParams.add("page_size=1");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final count = response.data['count'] ?? 0;
        handleSuccessWithReturn(count);
      } else {
        handleErrorWithReturn('Failed to fetch bookings count');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class DeleteOrderRx extends RxResponseInt<bool> {
  DeleteOrderRx({required super.empty, required super.dataFetcher});

  ValueStream<bool> get getDeleteStatus => dataFetcher.stream;

  Future<bool> deleteOrder(int orderId) async {
    try {
      Response response = await deleteHttp(Endpoints.deleteOrder(orderId));
      if (response.statusCode == 204 || response.statusCode == 200) {
        handleSuccessWithReturn(true);
        return true;
      } else {
        handleErrorWithReturn('Failed to delete order');
        return false;
      }
    } catch (e) {
      handleErrorWithReturn(e);
      return false;
    }
  }
}