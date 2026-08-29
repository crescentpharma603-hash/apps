import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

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
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _productNameController.dispose();
    _productTargetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = context.watch<MarketingProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Target Tracking')),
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
                _buildTrackingTab(primaryColor, provider),
                _buildSetupTab(primaryColor, provider),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingTab(Color primaryColor, MarketingProvider provider) {
    double overallPercentage = provider.overallSalesTarget > 0
        ? (provider.overallSalesAchieved / provider.overallSalesTarget).clamp(
            0.0,
            1.0,
          )
        : 0;

    return SingleChildScrollView(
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
                    'Overall Sales Target',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: overallPercentage,
                    minHeight: 12,
                    backgroundColor: Colors.grey.shade200,
                    color: primaryColor,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Achieved: \$${provider.overallSalesAchieved.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Target: \$${provider.overallSalesTarget.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
          if (provider.productTargets.isEmpty)
            const Center(child: Text("No product targets assigned yet.")),
          ...provider.productTargets.map(
            (p) => _buildProductTargetItem(
              p.productName,
              p.achieved,
              p.target,
              primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductTargetItem(
    String name,
    double achieved,
    double target,
    Color primaryColor,
  ) {
    double percentage = target > 0 ? (achieved / target).clamp(0.0, 1.0) : 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${(percentage * 100).toStringAsFixed(0)}%'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey.shade200,
              color: percentage >= 1.0 ? Colors.green : primaryColor,
            ),
            const SizedBox(height: 8),
            Text(
              '$achieved / $target Units',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupTab(Color primaryColor, MarketingProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAmountTargetForm(primaryColor, provider),
          const SizedBox(height: 24),
          _buildProductTargetForm(primaryColor, provider),
        ],
      ),
    );
  }

  Widget _buildAmountTargetForm(
    Color primaryColor,
    MarketingProvider provider,
  ) {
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
              onPressed: () {
                if (_amountController.text.isNotEmpty) {
                  provider.assignAmountTarget(
                    double.tryParse(_amountController.text) ?? 0.0,
                  );
                  _amountController.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Target Assigned!")),
                  );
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

  Widget _buildProductTargetForm(
    Color primaryColor,
    MarketingProvider provider,
  ) {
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
              onPressed: () {
                if (_productNameController.text.isNotEmpty &&
                    _productTargetController.text.isNotEmpty) {
                  provider.assignProductTarget(
                    _productNameController.text,
                    double.tryParse(_productTargetController.text) ?? 0.0,
                  );
                  _productNameController.clear();
                  _productTargetController.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Product Target Assigned!")),
                  );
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
}
