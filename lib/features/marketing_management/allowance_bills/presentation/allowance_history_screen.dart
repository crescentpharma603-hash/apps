import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'allowance_controller.dart';

class AllowanceHistoryScreen extends StatefulWidget {
  const AllowanceHistoryScreen({super.key});

  @override
  State<AllowanceHistoryScreen> createState() => _AllowanceHistoryScreenState();
}

class _AllowanceHistoryScreenState extends State<AllowanceHistoryScreen> {
  final AllowanceController controller = Get.put(AllowanceController());

  @override
  void initState() {
    super.initState();
    controller.fetchMyBills();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bill History")),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.builder(
          itemCount: controller.myBills.length,
          itemBuilder: (context, index) {
            var bill = controller.myBills[index];
            return ListTile(
              title: Text("Bill #${bill['id'] ?? index}"),
              subtitle: Text("Amount: ${bill['amount']} - Status: ${bill['status']}"),
            );
          },
        );
      }),
    );
  }
}
