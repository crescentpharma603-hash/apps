import 'package:get/get.dart';
import '../data/rx.dart';

class AllowanceController extends GetxController {
  var isLoading = false.obs;
  var isSaving = false.obs;
  var lines = [].obs;
  var myBills = [].obs;
  var notes = "".obs;
  
  Future<void> fetchMonthlyGrid(int month, int year) async {
    isLoading.value = true;
    try {
      var response = await AllowanceBillsRx.getMonthlyGrid(month, year);
      if (response.statusCode == 200) {
        lines.value = response.data['lines'] ?? [];
      }
    } catch (e) {
      Get.snackbar("Error", e.toString());
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> saveDraft(int month, int year) async {
    isSaving.value = true;
    try {
      var data = {
        "month": month,
        "year": year,
        "submit": false,
        "notes": notes.value,
        "lines": lines.toList(),
      };
      var response = await AllowanceBillsRx.saveSheet(data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        Get.snackbar("Success", "Draft saved successfully");
      }
    } catch (e) {
      Get.snackbar("Error", e.toString());
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> submitBill(int month, int year) async {
    isSaving.value = true;
    try {
      var data = {
        "month": month,
        "year": year,
        "submit": true,
        "notes": notes.value,
        "lines": lines.toList(),
      };
      var response = await AllowanceBillsRx.saveSheet(data);
      if (response.statusCode == 200 || response.statusCode == 201) {
        Get.snackbar("Success", "Bill submitted successfully");
        Get.back();
      }
    } catch (e) {
      Get.snackbar("Error", e.toString());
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
      Get.snackbar("Error", e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
