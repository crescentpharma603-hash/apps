import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../data/rx.dart';
import 'dart:convert';

class AllowanceController extends GetxController {
  var isLoading = false.obs;
  var isSaving = false.obs;
  var lines = [].obs;
  var myBills = [].obs;
  var notes = "".obs;
  
  @override
  void onInit() {
    super.onInit();
    isSaving.value = false;
  }

  void _showMessage(String title, String message, {bool isSuccess = false}) {
    Get.snackbar(
      title,
      message,
      backgroundColor: isSuccess ? Colors.green.shade100 : Colors.red.shade100,
      colorText: Colors.black87,
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.all(10),
      snackPosition: SnackPosition.TOP,
    );
  }

  Future<void> fetchMonthlyGrid(int month, int year) async {
    isLoading.value = true;
    try {
      print("Fetching monthly grid...");
      var response = await AllowanceBillsRx.getMonthlyGrid(month, year);
      if (response.statusCode == 200) {
        lines.value = response.data['lines'] ?? [];
      }
    } catch (e) {
      if (e is DioException) {
        _showMessage("Fetch Error", e.response?.data?.toString() ?? e.toString());
      } else {
        _showMessage("Error", e.toString());
      }
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> saveDraft(int month, int year) async {
    print("Save Draft Clicked");
    isSaving.value = true;
    try {
      var data = {
        "month": month,
        "year": year,
        "submit": false,
        "notes": notes.value,
        "lines": lines.toList(),
      };
      print("Sending Data: ${jsonEncode(data)}");
      var response = await AllowanceBillsRx.saveSheet(data);
      print("Response: ${response.statusCode}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage("Success", "Draft saved successfully!", isSuccess: true);
      }
    } catch (e) {
      print("Error in Save Draft: $e");
      if (e is DioException) {
        String msg = e.response?.data?.toString() ?? e.toString();
        print("Dio Error Body: $msg");
        _showMessage("Save Error", msg);
      } else {
        _showMessage("Error", e.toString());
      }
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> submitBill(int month, int year) async {
    print("Submit Bill Clicked");
    isSaving.value = true;
    try {
      var data = {
        "month": month,
        "year": year,
        "submit": true,
        "notes": notes.value,
        "lines": lines.toList(),
      };
      print("Sending Data: ${jsonEncode(data)}");
      var response = await AllowanceBillsRx.saveSheet(data);
      print("Response: ${response.statusCode}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage("Success", "Bill submitted successfully!", isSuccess: true);
      }
    } catch (e) {
      print("Error in Submit Bill: $e");
      if (e is DioException) {
        String msg = e.response?.data?.toString() ?? e.toString();
        print("Dio Error Body: $msg");
        _showMessage("Submit Error", msg);
      } else {
        _showMessage("Error", e.toString());
      }
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> fetchMyBills() async {
    isLoading.value = true;
    try {
      var response = await AllowanceBillsRx.getMyBills();
      if (response.statusCode == 200) {
        myBills.value = response.data ?? [];
      }
    } catch (e) {
      _showMessage("Error", e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
