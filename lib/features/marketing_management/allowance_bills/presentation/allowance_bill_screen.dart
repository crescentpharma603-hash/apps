import 'package:flutter/material.dart';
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
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5)),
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
            // Header: Date & Station Type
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
                const SizedBox(width: 8),
                // Station Type Dropdown
                SizedBox(
                  width: 135,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: ['HQ', 'Ex-HQ', 'Outstation', 'OFF_DAY'].contains(line['stationType'] ?? line['station_type']) 
                        ? (line['stationType'] ?? line['station_type']) 
                        : 'HQ',
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                      border: OutlineInputBorder(),
                    ),
                    items: ['HQ', 'Ex-HQ', 'Outstation', 'OFF_DAY']
                        .map((type) => DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: isLocked
                        ? null
                        : (val) {
                            line['stationType'] = val;
                            line['station_type'] = val;
                            controller.lines[index] = line;
                          },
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
                    initialValue: line['fromLocation'] ?? line['from_location'],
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
                    initialValue: line['toLocation'] ?? line['to_location'],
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
                    initialValue: line['modeOfJourney'] ?? line['mode_of_journey'],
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
                    initialValue: (line['taAmount'] ?? line['ta_amount'])?.toString(),
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['taAmount'] = val;
                      line['ta_amount'] = val;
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
                    initialValue: (line['daAmount'] ?? line['da_amount'])?.toString(),
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['daAmount'] = val;
                      line['da_amount'] = val;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    label: "Other Expenses",
                    initialValue: (line['otherAmount'] ?? line['other_amount'])?.toString(),
                    isNumeric: true,
                    isLocked: isLocked,
                    onChanged: (val) {
                      line['otherAmount'] = val;
                      line['other_amount'] = val;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Description
            _buildTextField(
              label: "Remarks / Description",
              initialValue: line['description'],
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

