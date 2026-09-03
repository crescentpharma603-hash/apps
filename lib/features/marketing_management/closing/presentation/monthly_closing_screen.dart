import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../networks/api_acess.dart';
import 'model/closing_model.dart';

class MonthlyClosingScreen extends StatefulWidget {
  const MonthlyClosingScreen({super.key});

  @override
  State<MonthlyClosingScreen> createState() => _MonthlyClosingScreenState();
}

class _MonthlyClosingScreenState extends State<MonthlyClosingScreen> {
  late int _selectedMonth;
  late int _selectedYear;

  bool _isLoading = true;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear = now.year;
    _fetchClosing();
  }

  List<int> get _years {
    final currentYear = DateTime.now().year;
    return List.generate(6, (i) => currentYear - 2 + i);
  }

  Future<void> _fetchClosing() async {
    setState(() => _isLoading = true);
    EasyLoading.show(status: 'Loading Closing...');
    try {
      await getMonthlyClosingRx
          .fetchMonthlyClosing(_selectedMonth, _selectedYear);
    } catch (e) {
      // Error already handled by handleErrorWithReturn
    } finally {
      EasyLoading.dismiss();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Closing Sheet'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Month / Year Selector ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildMonthDropdown(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _buildYearDropdown(),
                ),
              ],
            ),
          ),
          // ── Content ──
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _fetchClosing,
                    child: StreamBuilder<MonthlyClosingModel>(
                      stream: getMonthlyClosingRx.getClosingData,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text(
                              'Failed to load closing data.\n'
                              'Please try again or select another month.',
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        final data = snapshot.data;
                        if (data == null ||
                            data.summary == null ||
                            data.period == null) {
                          return const Center(
                            child: Text('No data found for the selected month.'),
                          );
                        }
                        return _buildContent(data);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(MonthlyClosingModel data) {
    return Column(
      children: [
        // ── Summary Section ──
        _buildSummarySection(data),
        // ── Running Balance Indicator ──
        _buildRunningBalance(data),
        // ── Timeline Tabs ──
        Expanded(
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                const TabBar(
                  labelColor: Colors.black,
                  labelStyle: TextStyle(fontWeight: FontWeight.bold),
                  tabs: [
                    Tab(text: 'Daily Sales'),
                    Tab(text: 'Collections'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildSalesTimeline(data.timeline),
                      _buildCollectionsTimeline(data.timeline),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────── Summary ─────────────────────

  Widget _buildSummarySection(MonthlyClosingModel data) {
    final mpo = data.mpo;
    final period = data.period;
    final summary = data.summary!;

    final totalSales = summary.totalMonthlySales ?? '0';
    final totalCollections = summary.totalMonthlyCollections ?? '0';
    final totalDue = summary.totalMarketDue ?? '0';

    return Container(
      padding: const EdgeInsets.all(20),
      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
      child: Column(
        children: [
          Text(
            'Closing for: ${mpo?.name ?? 'MPO'} (${mpo?.employeeId ?? ''})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${mpo?.territory ?? ''} • ${period?.monthName ?? ''} ${period?.year ?? ''}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSummaryBox('Total Sales', '\$$totalSales', Colors.blue),
              _buildSummaryBox(
                'Total Collections',
                '\$$totalCollections',
                Colors.green,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Remaining Dues: \$$totalDue',
            style: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBox(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(color: Colors.grey[700], fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Text(
            amount,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRunningBalance(MonthlyClosingModel data) {
    final timeline = data.timeline ?? [];
    String outstanding = data.summary?.totalMarketDue ?? '0';

    if (timeline.isNotEmpty) {
      final lastDay = timeline.last;
      outstanding =
          lastDay.runningOutstandingBalance ?? outstanding;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Running Outstanding',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Text(
            '\$$outstanding',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── Timeline ─────────────────────

  Widget _buildSalesTimeline(List<TimelineDay>? timeline) {
    final days = timeline ?? [];

    if (days.isEmpty) {
      return const Center(child: Text('No sales records for this period.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        final hasSales =
            (double.tryParse(day.dailySalesAmount ?? '0') ?? 0) > 0 ||
                (day.invoicesCount ?? 0) > 0;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ExpansionTile(
            leading: Icon(
              hasSales ? Icons.receipt : Icons.event_busy,
              color: hasSales ? Colors.blue : Colors.grey.shade400,
            ),
            title: Text(
              '${day.dayName ?? ''}, ${day.date ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Sales: \$${day.dailySalesAmount ?? '0'}'
              '  •  Invoices: ${day.invoicesCount ?? 0}'
              '  •  Cumulative: \$${day.cumulativeSalesAmount ?? '0'}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            children: [
              if (day.invoices != null && day.invoices!.isNotEmpty)
                ...day.invoices!.map((inv) {
                  final invoice =
                      inv is Map<String, dynamic> ? inv : const <String, dynamic>{};
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.receipt_long, size: 18),
                    title: Text(
                      invoice['orderNumber']?.toString() ?? 'Invoice',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Customer: ${invoice['customerName']?.toString() ?? 'N/A'}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Text(
                      '\$${invoice['totalAmount']?.toString() ?? '0'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  );
                }).toList()
              else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No invoice details available.'),
                ),
              if (day.invoicesCount != null && day.invoicesCount! > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Cumulative Sales: \$${day.cumulativeSalesAmount ?? '0'}',
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCollectionsTimeline(List<TimelineDay>? timeline) {
    final days = timeline ?? [];

    if (days.isEmpty) {
      return const Center(child: Text('No collections for this period.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        final hasCollections =
            (double.tryParse(day.dailyCollectionsAmount ?? '0') ?? 0) > 0 ||
                (day.receiptsCount ?? 0) > 0;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ExpansionTile(
            leading: Icon(
              hasCollections ? Icons.money : Icons.event_busy,
              color: hasCollections ? Colors.green : Colors.grey.shade400,
            ),
            title: Text(
              '${day.dayName ?? ''}, ${day.date ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Collections: \$${day.dailyCollectionsAmount ?? '0'}'
              '  •  Receipts: ${day.receiptsCount ?? 0}'
              '  •  Cumulative: \$${day.cumulativeCollectionsAmount ?? '0'}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            children: [
              if (day.collections != null && day.collections!.isNotEmpty)
                ...day.collections!.map((col) {
                  final collection =
                      col is Map<String, dynamic> ? col : const <String, dynamic>{};
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.payments, size: 18),
                    title: Text(
                      collection['customerName']?.toString() ??
                          collection['receivedFrom']?.toString() ??
                          'Collection',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Receipt: ${collection['receiptNumber']?.toString() ?? 'N/A'}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Text(
                      '\$${collection['amount']?.toString() ?? '0'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  );
                }).toList()
              else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No collection details available.'),
                ),
              if (day.receiptsCount != null && day.receiptsCount! > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Cumulative Collections: \$${day.cumulativeCollectionsAmount ?? '0'}',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ───────────────────── Dropdowns ─────────────────────

  Widget _buildMonthDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedMonth,
      isDense: true,  // ✅ ADD THIS
      decoration: const InputDecoration(
        labelText: 'Month',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.calendar_month),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),  // ✅ ADD THIS
      ),
      // ... rest stays the same
      items: List.generate(12, (i) => i + 1)
          .map((m) => DropdownMenuItem(
                value: m,
                child: Text(_monthNames[m - 1]),
              ))
          .toList(),
      onChanged: (val) {
        if (val != null && val != _selectedMonth) {
          setState(() => _selectedMonth = val);
          _fetchClosing();
        }
      },
    );
  }

  Widget _buildYearDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedYear,
      isDense: true,  // ✅ ADD THIS
      decoration: const InputDecoration(
        labelText: 'Year',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.date_range),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),  // ✅ ADD THIS
      ),
      // ... rest stays the same
      items: _years
          .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
          .toList(),
      onChanged: (val) {
        if (val != null && val != _selectedYear) {
          setState(() => _selectedYear = val);
          _fetchClosing();
        }
      },
    );
  }
}
