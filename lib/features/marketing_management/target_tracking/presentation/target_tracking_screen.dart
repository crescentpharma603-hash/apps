import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../dashboard/presentation/model/report_models.dart';
import '../../../../provider/marketing_provider.dart';
import 'package:provider/provider.dart';
import '../../../../helpers/di.dart';
import '../../../../constants/app_constants.dart';

class TargetTrackingScreen extends StatefulWidget {
  const TargetTrackingScreen({super.key});

  @override
  State<TargetTrackingScreen> createState() => _TargetTrackingScreenState();
}

class _TargetTrackingScreenState extends State<TargetTrackingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _amountController = TextEditingController();
  final _productNameController = TextEditingController();
  final _productTargetController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTargets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _productNameController.dispose();
    _productTargetController.dispose();
    super.dispose();
  }

  Future<void> _loadTargets() async {
    EasyLoading.show(status: 'Loading targets...');
    try {
      await getTargetAchievementRx.fetchTargetAchievement();
    } catch (e) {
      // Error handled by Rx
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Target Tracking'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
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
                Tab(text: 'Tracking'),
                Tab(text: 'Setup'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTrackingTab(primaryColor),
                _buildSetupTab(primaryColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _loadTargets,
      child: StreamBuilder<TargetAchievementModel>(
        stream: getTargetAchievementRx.getTargetData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data;

          if (data == null) {
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: const [
                SizedBox(height: 100),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.track_changes, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No targets assigned yet',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Use the Setup tab to create targets',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          final overallTarget =
              double.tryParse(data.overallTargetAmount ?? '0') ?? 0.0;
          final overallAchieved =
              double.tryParse(data.overallActualSales ?? '0') ?? 0.0;
          final overallPercentage = data.overallAchievementPercentage ?? 0.0;

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Overall Target Card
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
                          'Overall Sales Target',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: (overallPercentage / 100).clamp(0.0, 1.0),
                          minHeight: 12,
                          backgroundColor: Colors.grey.shade200,
                          color: primaryColor,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Achieved: \$${overallAchieved.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Target: \$${overallTarget.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${overallPercentage.toStringAsFixed(1)}% Complete',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Product-wise Targets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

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
                    return Column(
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
                        if (target.productBreakdown != null)
                          ...target.productBreakdown!.map((prod) {
                            final prodPercentage =
                                (prod.quantityAchievementPercentage ?? 0) /
                                    100.0;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          prod.productName ?? 'Product',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${(prodPercentage * 100).toStringAsFixed(0)}%',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value: prodPercentage.clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey.shade200,
                                      color: prodPercentage >= 1.0
                                          ? Colors.green
                                          : primaryColor,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${prod.actualQuantitySold ?? 0} / ${prod.targetQuantity ?? 0} Units',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                      ],
                    );
                  }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSetupTab(Color primaryColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Icon(Icons.info_outline, size: 48, color: Colors.blue.shade700),
                  const SizedBox(height: 16),
                  const Text(
                    'Target Assignment',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sales targets are assigned by your manager or admin from the backend system.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      children: [
                        _infoRow('📊', 'Track your progress in the Tracking tab'),
                        const SizedBox(height: 8),
                        _infoRow('🎯', 'Contact your manager to get new targets'),
                        const SizedBox(height: 8),
                        _infoRow('📱', 'Pull down to refresh target data'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String icon, String text) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  Widget _buildAmountTargetForm(Color primaryColor) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assign Amount-wise Target',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Sales Amount Target (\$)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                if (_amountController.text.isEmpty) {
                  AppToast.error('Please enter an amount');
                  return;
                }

                final amount = double.tryParse(_amountController.text) ?? 0.0;
                final userId = appData.read(kKeyUserID);

                if (userId == null) {
                  AppToast.error('User not logged in');
                  return;
                }

                EasyLoading.show(status: 'Creating target...');

                final now = DateTime.now();
                final data = {
                  "assignedToId": userId,
                  "title": "Sales Target ${now.month}/${now.year}",
                  "target_type": "REVENUE",
                  "target_amount": amount.toStringAsFixed(2),
                  "start_date":
                  "${now.year}-${now.month.toString().padLeft(2, '0')}-01",
                  "end_date":
                  "${now.year}-${(now.month + 1).toString().padLeft(2, '0')}-01",
                  "product_items": []
                };

                try {
                  await postTargetRx.assignAmountTarget(
                    data['title'],
                    amount,
                  );
                  AppToast.success('Target created successfully!');
                  _amountController.clear();
                  _loadTargets();
                  _tabController.animateTo(0);
                } catch (e) {
                  // Error already shown by Rx
                } finally {
                  EasyLoading.dismiss();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text(
                'Assign Target',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductTargetForm(Color primaryColor) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assign Product-wise Target',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _productNameController,
              decoration: InputDecoration(
                labelText: 'Product Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _productTargetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Target Quantity',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                if (_productNameController.text.isEmpty ||
                    _productTargetController.text.isEmpty) {
                  AppToast.error('Please fill all fields');
                  return;
                }

                final userId = appData.read(kKeyUserID);
                if (userId == null) {
                  AppToast.error('User not logged in');
                  return;
                }

                EasyLoading.show(status: 'Creating target...');

                final now = DateTime.now();
                final data = {
                  "assignedToId": userId,
                  "title":
                  "${_productNameController.text} Target ${now.month}/${now.year}",
                  "target_type": "QUANTITY",
                  "target_amount": _productTargetController.text,
                  "start_date":
                  "${now.year}-${now.month.toString().padLeft(2, '0')}-01",
                  "end_date":
                  "${now.year}-${(now.month + 1).toString().padLeft(2, '0')}-01",
                  "product_items": [
                    {
                      "productName": _productNameController.text,
                      "targetQuantity":
                      int.tryParse(_productTargetController.text) ?? 0
                    }
                  ]
                };

                try {
                  await postTargetRx.assignProductTarget(data);
                  AppToast.success('Product target created!');
                  _productNameController.clear();
                  _productTargetController.clear();
                  _loadTargets();
                  _tabController.animateTo(0);
                } catch (e) {
                  // Error already shown by Rx
                } finally {
                  EasyLoading.dismiss();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text(
                'Assign Product Target',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}