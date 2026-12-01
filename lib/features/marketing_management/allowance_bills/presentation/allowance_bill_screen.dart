import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'allowance_controller.dart';

class AllowanceBillScreen extends StatefulWidget {
  const AllowanceBillScreen({super.key});

  @override
  State<AllowanceBillScreen> createState() => _AllowanceBillScreenState();
}

class _AllowanceBillScreenState extends State<AllowanceBillScreen> {
  final AllowanceController controller = Get.put(AllowanceController());
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    controller.fetchMonthlyGrid(selectedMonth, selectedYear);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          "TA/DA Bill - ${DateFormat('MMMM yyyy').format(DateTime(selectedYear, selectedMonth))}",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.lines.isEmpty) {
          return const Center(child: Text("No bill data available for this month."));
        }

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: controller.lines.length,
                itemBuilder: (context, index) {
                  return _buildDailyExpenseCard(index);
                },
              ),
            ),
            if (controller.isSaving.value) const LinearProgressIndicator(),
            
            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5)),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: controller.isSaving.value ? null : () => controller.saveDraft(selectedMonth, selectedYear),
                        icon: const Icon(Icons.save_as, size: 18),
                        label: const Text("Save Draft"),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: Theme.of(context).primaryColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: controller.isSaving.value ? null : () => controller.submitBill(selectedMonth, selectedYear),
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: const Text("Submit Bill"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          ],
        );
      }),
    );
  }

  String _getEffectiveValue(dynamic value) {
    if (value == null) return '';
    String valStr = value.toString();
    if (valStr == 'Journey Mode' || valStr == '0.00' || valStr == '0.0' || valStr == '0' || valStr == 'HQ' || valStr == 'Local' || valStr == 'HQ: HQ to Local') {
      return '';
    }
    return valStr;
  }

  Widget _buildDailyExpenseCard(int index) {
    // We use a Map from the controller's observable list
    final line = controller.lines[index];
    final bool isLocked = line['is_locked'] ?? false; // Assuming backend might return a locked status

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${line['dayNumber'] ?? line['day_number'] ?? (index + 1)}",
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line['date'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            
            // Locations
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: "From",
                    initialValue: _getEffectiveValue(line['fromLocation'] ?? line['from_location']),
                    hint: "e.g. HQ",
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['fromLocation'] = val;
                      line['from_location'] = val;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    label: "To",
                    initialValue: _getEffectiveValue(line['toLocation'] ?? line['to_location']),
                    hint: "e.g. Local",
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['toLocation'] = val;
                      line['to_location'] = val;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Journey & TA
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: "Journey Mode",
                    initialValue: _getEffectiveValue(line['modeOfJourney'] ?? line['mode_of_journey']),
                    hint: "Bus, Rickshaw...",
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['modeOfJourney'] = val;
                      line['mode_of_journey'] = val;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    label: "TA Amount",
                    initialValue: _getEffectiveValue(line['taAmount'] ?? line['ta_amount']),
                    hint: "0.00",
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['taAmount'] = double.tryParse(val) ?? 0.0;
                      line['ta_amount'] = double.tryParse(val) ?? 0.0;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // DA & Other
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: "DA Amount",
                    initialValue: _getEffectiveValue(line['daAmount'] ?? line['da_amount']),
                    hint: "0.00",
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['daAmount'] = double.tryParse(val) ?? 0.0;
                      line['da_amount'] = double.tryParse(val) ?? 0.0;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    label: "Other Expenses",
                    initialValue: _getEffectiveValue(line['otherAmount'] ?? line['other_amount']),
                    hint: "0.00",
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['otherAmount'] = double.tryParse(val) ?? 0.0;
                      line['other_amount'] = double.tryParse(val) ?? 0.0;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Description
            _buildTextField(
              label: "Remarks / Description",
              initialValue: _getEffectiveValue(line['description']),
              hint: "Write remarks...",
              isLocked: isLocked,
              onChanged: (val) => line['description'] = val,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    String? initialValue,
    String? hint,
    bool isNumeric = false,
    bool isLocked = false,
    required Function(String) onChanged,
  }) {
    return TextFormField(
      initialValue: initialValue?.toString() ?? '',
      enabled: !isLocked,
      keyboardType: isNumeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: isLocked ? Colors.grey.shade100 : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      style: const TextStyle(fontSize: 14),
      onChanged: onChanged,
    );
  }
}

