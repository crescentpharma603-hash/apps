import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import '../../../../constants/app_colors.dart';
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

  bool _isCustomRange = false;
  DateTime? _startDateValue;
  DateTime? _endDateValue;

  DateTime get _startDate {
    final now = DateTime.now();
    return _startDateValue ??= DateTime(now.year, now.month, 1);
  }

  set _startDate(DateTime value) => _startDateValue = value;

  DateTime get _endDate {
    final now = DateTime.now();
    return _endDateValue ??= DateTime(now.year, now.month, now.day);
  }

  set _endDate(DateTime value) => _endDateValue = value;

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
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day);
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
      if (_isCustomRange) {
        await getMonthlyClosingRx.fetchMonthlyClosingRange(
          _startDate,
          _endDate,
        );
      } else {
        await getMonthlyClosingRx
            .fetchMonthlyClosing(_selectedMonth, _selectedYear);
      }
    } catch (e) {
      // Error already handled by handleErrorWithReturn
    } finally {
      EasyLoading.dismiss();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickSingleDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
        if (_startDate.isAfter(_endDate)) {
          _startDate = _endDate;
        }
      }
    });
    _fetchClosing();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    setState(() {
      _startDate = picked.start;
      _endDate = picked.end;
    });
    _fetchClosing();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Monthly Closing Sheet',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // ── Period Selector Card ──
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              children: [
                // Mode Toggle: Calendar Month vs Custom Closing Dates
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildModeTab(
                          label: 'By Month',
                          icon: Icons.calendar_month_outlined,
                          selected: !_isCustomRange,
                          primaryColor: primaryColor,
                          onTap: () {
                            if (!_isCustomRange) return;
                            setState(() => _isCustomRange = false);
                            _fetchClosing();
                          },
                        ),
                      ),
                      Expanded(
                        child: _buildModeTab(
                          label: 'Custom Dates',
                          icon: Icons.date_range_outlined,
                          selected: _isCustomRange,
                          primaryColor: primaryColor,
                          onTap: () {
                            if (_isCustomRange) return;
                            setState(() => _isCustomRange = true);
                            _fetchClosing();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (!_isCustomRange)
                  Row(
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
                  )
                else
                  _buildCustomRangeSelector(primaryColor),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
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
                              'Please try again or select another period.',
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        final data = snapshot.data;
                        if (data == null ||
                            data.summary == null ||
                            data.period == null) {
                          return const Center(
                            child: Text('No data found for the selected period.'),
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

  Widget _buildModeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color primaryColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: selected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomRangeSelector(Color primaryColor) {
    final fmt = DateFormat('dd MMM yyyy');
    return Row(
      children: [
        Expanded(
          child: _buildDateButton(
            label: 'From Date',
            value: fmt.format(_startDate),
            primaryColor: primaryColor,
            onTap: () => _pickSingleDate(isStart: true),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildDateButton(
            label: 'To Date',
            value: fmt.format(_endDate),
            primaryColor: primaryColor,
            onTap: () => _pickSingleDate(isStart: false),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: _pickDateRange,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.mintTint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(Icons.date_range, size: 20, color: primaryColor),
          ),
        ),
      ],
    );
  }

  Widget _buildDateButton({
    required String label,
    required String value,
    required Color primaryColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 12.5, color: primaryColor),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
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
    final periodLabel = period?.rangeLabel ??
        '${period?.monthName ?? ''} ${period?.year ?? ''}'.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: AppColors.mintTint,
      child: Column(
        children: [
          Text(
            'Closing for: ${mpo?.name ?? 'MPO'} (${mpo?.employeeId ?? ''})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 3),
          Text(
            '${mpo?.territory ?? ''} • $periodLabel',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSummaryBox(
                  'Total Sales',
                  '৳$totalSales',
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSummaryBox(
                  'Total Collections',
                  '৳$totalCollections',
                  AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Remaining Dues: ৳$totalDue',
            style: const TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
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
            '৳$outstanding',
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
              'Sales: ৳${day.dailySalesAmount ?? '0'}'
              '  •  Invoices: ${day.invoicesCount ?? 0}'
              '  •  Cumulative: ৳${day.cumulativeSalesAmount ?? '0'}',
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
                      '৳${invoice['totalAmount']?.toString() ?? '0'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  );
                })
              else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No invoice details available.'),
                ),
              if (day.invoicesCount != null && day.invoicesCount! > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Cumulative Sales: ৳${day.cumulativeSalesAmount ?? '0'}',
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
              'Collections: ৳${day.dailyCollectionsAmount ?? '0'}'
              '  •  Receipts: ${day.receiptsCount ?? 0}'
              '  •  Cumulative: ৳${day.cumulativeCollectionsAmount ?? '0'}',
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
                      '৳${collection['amount']?.toString() ?? '0'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  );
                })
              else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No collection details available.'),
                ),
              if (day.receiptsCount != null && day.receiptsCount! > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Cumulative Collections: ৳${day.cumulativeCollectionsAmount ?? '0'}',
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
      initialValue: _selectedMonth,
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
      initialValue: _selectedYear,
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
