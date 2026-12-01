import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

class ClientDiscountScreen extends StatefulWidget {
  const ClientDiscountScreen({super.key});

  @override
  State<ClientDiscountScreen> createState() => _ClientDiscountScreenState();
}

class _ClientDiscountScreenState extends State<ClientDiscountScreen> {
  final _clientController = TextEditingController();
  final _valueController = TextEditingController();
  String _discountType = 'Percentage';

  @override
  void dispose() {
    _clientController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = context.watch<MarketingProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Client Discount')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildDiscountForm(primaryColor, provider),
            const SizedBox(height: 24),
            const Text(
              'Recent Discounts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildDiscountHistory(primaryColor, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscountForm(Color primaryColor, MarketingProvider provider) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Apply New Discount',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _clientController,
              decoration: InputDecoration(
                labelText: 'Client Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _discountType,
              decoration: InputDecoration(
                labelText: 'Discount Type',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Percentage',
                  child: Text('Percentage (%)'),
                ),
                DropdownMenuItem(
                  value: 'Flat Amount',
                  child: Text('Flat Amount'),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _discountType = val);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _valueController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Discount Value',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (_clientController.text.isNotEmpty &&
                    _valueController.text.isNotEmpty) {
                  provider.applyDiscount(
                    _clientController.text,
                    _discountType,
                    double.tryParse(_valueController.text) ?? 0.0,
                  );
                  _clientController.clear();
                  _valueController.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Discount Applied Successfully'),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Apply Discount',
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscountHistory(Color primaryColor, MarketingProvider provider) {
    if (provider.recentDiscounts.isEmpty) {
      return const Center(child: Text('No recent discounts'));
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: provider.recentDiscounts.length,
      itemBuilder: (context, index) {
        final record = provider.recentDiscounts[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: primaryColor.withValues(alpha: 0.1),
              child: Icon(Icons.local_offer, color: primaryColor),
            ),
            title: Text(
              record.clientName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${record.discountType}: ${record.discountType == 'Percentage' ? '${record.value}%' : '৳${record.value}'}',
            ),
            trailing: Text(
              '${record.date.day}/${record.date.month}/${record.date.year}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
        );
      },
    );
  }
}
