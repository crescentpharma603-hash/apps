import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';

class GetTrackingStatusRx extends RxResponseInt<dynamic> {
  GetTrackingStatusRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getStatusData => dataFetcher.stream;

  Future<void> fetchStatus() async {
    try {
      Response response = await getHttp(Endpoints.myTrackingStatus());
      if (response.statusCode == 200) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to fetch tracking status');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostToggleTrackingRx extends RxResponseInt<dynamic> {
  PostToggleTrackingRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getToggleResult => dataFetcher.stream;

  Future<void> toggleTracking() async {
    try {
      Response response = await postHttp(Endpoints.toggleTracking(), {});
      if (response.statusCode == 200 || response.statusCode == 201) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to toggle tracking');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostPingRx extends RxResponseInt<dynamic> {
  PostPingRx({required super.empty, required super.dataFetcher});

  Future<void> sendPing(Map<String, dynamic> data) async {
    try {
      await postHttp(Endpoints.sendGpsPing(), data);
    } catch (e) {
      // Background pings typically fail silently or log without UI blocking
    }
  }
}

class PostBatchSyncRx extends RxResponseInt<dynamic> {
  PostBatchSyncRx({required super.empty, required super.dataFetcher});

  Future<void> syncOfflinePoints(List<Map<String, dynamic>> points) async {
    try {
      await postHttp(Endpoints.batchSyncTracking(), {"points": points});
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetRouteHistoryRx extends RxResponseInt<dynamic> {
  GetRouteHistoryRx({required super.empty, required super.dataFetcher});

  ValueStream<dynamic> get getRouteData => dataFetcher.stream;

  Future<void> fetchRouteHistory(int myUserId, {String? date}) async {
    try {
      String path = Endpoints.routeHistory(myUserId);
      if (date != null) {
        path += "?date=$date";
      }
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        handleSuccessWithReturn(response.data);
      } else {
        handleErrorWithReturn('Failed to fetch route history');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
