import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

class SampleDistributionScreen extends StatefulWidget {
  const SampleDistributionScreen({super.key});

  @override
  State<SampleDistributionScreen> createState() =>
      _SampleDistributionScreenState();
}

class _SampleDistributionScreenState extends State<SampleDistributionScreen> {
  final _recipientController = TextEditingController();
  final _professionController = TextEditingController();
  final _productController = TextEditingController();
  final _qtyController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sample Distribution')),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _recipientController,
                      decoration: const InputDecoration(
                        labelText: 'Recipient Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _professionController,
                      decoration: const InputDecoration(
                        labelText: 'Profession (e.g., Doctor)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _productController,
                      decoration: const InputDecoration(
                        labelText: 'Sample Product Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final recipient = _recipientController.text.trim();
                          final profession = _professionController.text.trim();
                          final product = _productController.text.trim();
                          final qty =
                              int.tryParse(_qtyController.text.trim()) ?? 0;

                          if (recipient.isNotEmpty &&
                              profession.isNotEmpty &&
                              product.isNotEmpty &&
                              qty > 0) {
                            provider.addSampleDistribution(
                              SampleDistribution(
                                id: 'SD-${DateTime.now().millisecondsSinceEpoch}',
                                recipientName: recipient,
                                profession: profession,
                                productName: product,
                                quantity: qty,
                                distributionDate: DateTime.now(),
                              ),
                            );
                            _recipientController.clear();
                            _professionController.clear();
                            _productController.clear();
                            _qtyController.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Sample Distribution Logged!'),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please fill all fields correctly.',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text('Log Sample Given'),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: provider.sampleDistributions.isEmpty
                    ? const Center(child: Text('No samples distributed yet.'))
                    : ListView.builder(
                        itemCount: provider.sampleDistributions.length,
                        itemBuilder: (context, index) {
                          final sample = provider.sampleDistributions[index];
                          return ListTile(
                            leading: const CircleAvatar(
                              child: Icon(
                                Icons.medical_services,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              '${sample.recipientName} (${sample.profession})',
                            ),
                            subtitle: Text(
                              'Product: ${sample.productName} | Qty: ${sample.quantity}\nDate: ${sample.distributionDate.toString().substring(0, 16)}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
