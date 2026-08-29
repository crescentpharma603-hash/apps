import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/order_model.dart';

class GetOrdersRx extends RxResponseInt<List<OrderModel>> {
  GetOrdersRx({required super.empty, required super.dataFetcher});

  ValueStream<List<OrderModel>> get getOrdersData => dataFetcher.stream;

  Future<void> fetchOrders({String? status, String? paymentStatus, bool? isBranchBooking}) async {
    try {
      String path = Endpoints.myOrders();
      List<String> queryParams = [];
      if (status != null) queryParams.add("status=$status");
      if (paymentStatus != null) queryParams.add("payment_status=$paymentStatus");
      if (isBranchBooking != null) queryParams.add("is_branch_booking=$isBranchBooking");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? [];
        final parsed = results.map((e) => OrderModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch orders');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostOrderRx extends RxResponseInt<OrderModel> {
  PostOrderRx({required super.empty, required super.dataFetcher});

  ValueStream<OrderModel> get getOrder => dataFetcher.stream;

  Future<void> createOrder(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.createOrder(), data);
      if (response.statusCode == 201) {
        final parsed = OrderModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to create order');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
