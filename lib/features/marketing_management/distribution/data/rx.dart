import 'package:dio/dio.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../../pos/presentation/model/pos_models.dart';
import '../presentation/model/distribution_models.dart';

class GetDoctorsRx extends RxResponseInt<List<DoctorModel>> {
  GetDoctorsRx({required super.empty, required super.dataFetcher});

  ValueStream<List<DoctorModel>> get getDoctorsData => dataFetcher.stream;

  Future<void> fetchDoctors({String? searchQuery, String? visitingShift}) async {
    try {
      String path = Endpoints.searchDoctors();
      List<String> queryParams = [];
      if (searchQuery != null && searchQuery.isNotEmpty) queryParams.add("search=$searchQuery");
      if (visitingShift != null && visitingShift.isNotEmpty) queryParams.add("visiting_shift=$visitingShift");

      if (queryParams.isNotEmpty) {
        path += "?${queryParams.join('&')}";
      }

      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? response.data['data'] ?? [];
        final parsed = results.map((e) => DoctorModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch doctors');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostDoctorRx extends RxResponseInt<DoctorModel> {
  PostDoctorRx({required super.empty, required super.dataFetcher});

  ValueStream<DoctorModel> get getDoctor => dataFetcher.stream;

  Future<void> addDoctor(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.addDoctor(), data);
      if (response.statusCode == 201) {
        final parsed = DoctorModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to add doctor');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class PostDoctorSampleRx extends RxResponseInt<DoctorSampleModel> {
  PostDoctorSampleRx({required super.empty, required super.dataFetcher});

  ValueStream<DoctorSampleModel> get getSample => dataFetcher.stream;

  Future<void> issueSample(Map<String, dynamic> data) async {
    try {
      Response response = await postHttp(Endpoints.issueDoctorSample(), data);
      if (response.statusCode == 201) {
        final parsed = DoctorSampleModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to issue sample');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

class GetDoctorSamplesRx extends RxResponseInt<List<DoctorSampleModel>> {
  GetDoctorSamplesRx({required super.empty, required super.dataFetcher});

  ValueStream<List<DoctorSampleModel>> get getSamplesData => dataFetcher.stream;

  Future<void> fetchMySamples() async {
    try {
      Response response = await getHttp(Endpoints.mySampleDistribution());
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> results = [];

        // ✅ Handle ALL possible response formats
        if (data is Map) {
          // Try 'data' key first (most common in this API)
          if (data.containsKey('data') && data['data'] is List) {
            results = data['data'];
          } else if (data.containsKey('results') && data['results'] is List) {
            results = data['results'];
          } else if (data.containsKey('items') && data['items'] is List) {
            results = data['items'];
          }
        } else if (data is List) {
          results = data;
        }

        if (results.isEmpty) {
          print('⚠️ Warning: No samples found in response. Response: $data');
        }

        final parsed = results.map((e) => DoctorSampleModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch samples history');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}
