import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';
import '../../../../networks/api_acess.dart';
import '../../dashboard/presentation/model/report_models.dart';
import './model/reporting_model.dart';

class ReportingScreen extends StatefulWidget {
  const ReportingScreen({super.key});

  @override
  State<ReportingScreen> createState() => _ReportingScreenState();
}

class _ReportingScreenState extends State<ReportingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  ConsolidatedReportModel? _consolidatedReport;
  bool _isLoadingConsolidated = false;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        if (_tabController.index == 1) {
          _fetchConsolidatedReport();
        }
      }
    });
    // Fetch individual report data on init
    getTargetAchievementRx.fetchTargetAchievement();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchConsolidatedReport() async {
    setState(() => _isLoadingConsolidated = true);
    String? startDate =
    _selectedDateRange?.start.toIso8601String().split('T')[0];
    String? endDate = _selectedDateRange?.end.toIso8601String().split('T')[0];

    await getConsolidatedReportRx.fetchReport(
      startDate: startDate,
      endDate: endDate,
    );

    getConsolidatedReportRx.getConsolidatedReport.listen(
          (ConsolidatedReportModel report) {
        if (mounted) {
          setState(() {
            _consolidatedReport = report;
            _isLoadingConsolidated = false;
          });
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() => _isLoadingConsolidated = false);
        }
      },
    );
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Theme.of(context).primaryColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      _fetchConsolidatedReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporting'),
        actions: [
          IconButton(
            onPressed: _pickDateRange,
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter by date range',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: primaryColor,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: const [
                Tab(text: 'Individual Report'),
                Tab(text: 'Consolidated Report'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildIndividualReport(primaryColor),
                _buildConsolidatedReport(primaryColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ FIXED: Now uses real API data from getTargetAchievementRx
  Widget _buildIndividualReport(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: () => getTargetAchievementRx.fetchTargetAchievement(),
      child: StreamBuilder<TargetAchievementModel>(
        stream: getTargetAchievementRx.getTargetData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data;

          final target =
              double.tryParse(data?.overallTargetAmount ?? '0') ?? 0.0;
          final achieved =
              double.tryParse(data?.overallActualSales ?? '0') ?? 0.0;
          final percentage = data?.overallAchievementPercentage ?? 0.0;
          final normalizedPercentage = (percentage / 100).clamp(0.0, 1.0);

          if (data == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  'No performance data available.\nPull down to refresh.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          'My Performance',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 150,
                          width: 150,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                value: normalizedPercentage,
                                strokeWidth: 12,
                                backgroundColor: Colors.grey.shade200,
                                color: primaryColor,
                              ),
                              Center(
                                child: Text(
                                  '${percentage.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatColumn(
                              'Achieved',
                              '\$${achieved.toStringAsFixed(0)}',
                              Colors.green,
                            ),
                            _buildStatColumn(
                              'Target',
                              '\$${target.toStringAsFixed(0)}',
                              Colors.blue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Product Breakdown Section
                const Text(
                  'Product-wise Breakdown',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (data.targetsBreakdown == null ||
                    data.targetsBreakdown!.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Center(
                        child: Text('No product targets assigned yet.'),
                      ),
                    ),
                  )
                else
                  ...data.targetsBreakdown!.map((target) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              target.title ?? 'Target',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Amount: \$${target.actualSalesAmount ?? '0'} / \$${target.targetAmount ?? '0'}',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 12),
                            if (target.productBreakdown != null)
                              ...target.productBreakdown!.map((prod) {
                                final prodPct =
                                    prod.quantityAchievementPercentage ?? 0;
                                return Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          prod.productName ?? 'Product',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: LinearProgressIndicator(
                                          value: (prodPct / 100)
                                              .clamp(0.0, 1.0),
                                          minHeight: 6,
                                          backgroundColor: Colors.grey.shade200,
                                          color: prodPct >= 100
                                              ? Colors.green
                                              : primaryColor,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 50,
                                        child: Text(
                                          '${prod.actualQuantitySold ?? 0}/${prod.targetQuantity ?? 0}',
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildConsolidatedReport(Color primaryColor) {
    if (_isLoadingConsolidated) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    final report = _consolidatedReport;
    if (report == null ||
        report.leaderboard == null ||
        report.leaderboard!.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchConsolidatedReport,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: const [
            Center(child: Text('No consolidated report data available.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchConsolidatedReport,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (report.performance != null) ...[
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Text(
                        'Team Performance',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatColumn(
                            'Total Achieved',
                            '\$${(report.performance?.totalAchieved ?? 0).toStringAsFixed(0)}',
                            Colors.green,
                          ),
                          _buildStatColumn(
                            'Total Target',
                            '\$${(report.performance?.totalTarget ?? 0).toStringAsFixed(0)}',
                            Colors.blue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (report.performance?.totalTarget ?? 0) > 0
                            ? (report.performance?.totalAchieved ?? 0) /
                            (report.performance?.totalTarget ?? 1)
                            : 0.0,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        color: primaryColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(report.performance?.overallPercentage ?? 0).toStringAsFixed(1)}% achieved',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Team Leaderboard',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: report.leaderboard?.length ?? 0,
              itemBuilder: (context, index) {
                final item = report.leaderboard![index];
                return Card(
                  elevation: 1,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: primaryColor.withValues(alpha: 0.1),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      item.mpoName ?? item.name ?? 'Unknown',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Target: \$${(item.targetAmount ?? 0).toStringAsFixed(0)}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '\$${(item.achievedAmount ?? 0).toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${(item.percentage ?? 0).toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}