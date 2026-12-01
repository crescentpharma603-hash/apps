import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';

class InternetController extends GetxController {
  final Connectivity connectivity = Connectivity();
  bool _isConnected = true;

  bool get isConnected => _isConnected;

  @override
  void onInit() {
    super.onInit();
    connectivity.onConnectivityChanged
        .listen((List<ConnectivityResult> resultList) {
      if (resultList.isNotEmpty) {
        internetStatus(resultList.first);
      } else {
        internetStatus(ConnectivityResult.none);
      }
    });
  }

  void internetStatus(ConnectivityResult result) async {
    final hasInternet = result != ConnectivityResult.none;
    _isConnected = hasInternet;

    if (!hasInternet) {
      _showNoInternetBanner();
    } else {
      _hideNoInternetBanner();
    }
  }

  void _showNoInternetBanner() {
    if (!Get.isSnackbarOpen) {
      Get.showSnackbar(
        GetSnackBar(
          title: 'No Internet Connection',
          message: 'Please check your connection and try again.',
          backgroundColor: Colors.red,
          duration: const Duration(days: 1),
          isDismissible: false,
          snackPosition: SnackPosition.TOP,
          margin: EdgeInsets.zero,
          borderRadius: 0,
        ),
      );
    }
  }

  void _hideNoInternetBanner() {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
  }

  Future<bool> checkConnectivity() async {
    final result = await connectivity.checkConnectivity();
    final hasInternet = result.any((r) => r != ConnectivityResult.none);
    _isConnected = hasInternet;
    if (!hasInternet) {
      _showNoInternetBanner();
    } else {
      _hideNoInternetBanner();
    }
    return hasInternet;
  }
}
