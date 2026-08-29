import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

class MonthlyClosingScreen extends StatelessWidget {
  const MonthlyClosingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Closing Sheet')),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          final seller = provider.currentSeller;
          final invoices = provider.completedInvoices;
          final collections = provider.collections;

          double totalSales = 0;
          for (var inv in invoices) {
            totalSales += inv.totalAmount;
          }

          double totalCollections = 0;
          for (var col in collections) {
            totalCollections += col.amount;
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                child: Column(
                  children: [
                    Text(
                      'Closing for: ${seller.name} (${seller.id})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildSummaryBox(
                          'Total Sales',
                          '\$${totalSales.toStringAsFixed(2)}',
                          Colors.blue,
                        ),
                        _buildSummaryBox(
                          'Total Collections',
                          '\$${totalCollections.toStringAsFixed(2)}',
                          Colors.green,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Remaining Dues: \$${(totalSales - totalCollections).toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      const TabBar(
                        labelColor: Colors.black,
                        tabs: [
                          Tab(text: 'Daily Sales'),
                          Tab(text: 'Collections'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // Sales List
                            invoices.isEmpty
                                ? const Center(child: Text('No sales records.'))
                                : ListView.builder(
                                    itemCount: invoices.length,
                                    itemBuilder: (context, index) {
                                      final inv = invoices[index];
                                      return ListTile(
                                        leading: const Icon(Icons.receipt),
                                        title: Text('Invoice: ${inv.id}'),
                                        subtitle: Text(
                                          'Date: ${inv.date.toString().substring(0, 10)} | Client: ${inv.clientId}',
                                        ),
                                        trailing: Text(
                                          '\$${inv.totalAmount.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                            // Collections List
                            collections.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('No collections recorded.'),
                                        const SizedBox(height: 10),
                                        ElevatedButton(
                                          onPressed: () {
                                            _showAddCollectionDialog(
                                              context,
                                              provider,
                                            );
                                          },
                                          child: const Text(
                                            'Add Test Collection',
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: ElevatedButton(
                                          onPressed: () =>
                                              _showAddCollectionDialog(
                                                context,
                                                provider,
                                              ),
                                          child: const Text('Add Collection'),
                                        ),
                                      ),
                                      Expanded(
                                        child: ListView.builder(
                                          itemCount: collections.length,
                                          itemBuilder: (context, index) {
                                            final col = collections[index];
                                            return ListTile(
                                              leading: const Icon(Icons.money),
                                              title: Text(
                                                'Amount: \$${col.amount.toStringAsFixed(2)}',
                                              ),
                                              subtitle: Text(
                                                'Date: ${col.date.toString().substring(0, 10)} | By: ${col.receivedBy}',
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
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
          Text(title, style: TextStyle(color: Colors.grey[700], fontSize: 14)),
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

  void _showAddCollectionDialog(
    BuildContext context,
    MarketingProvider provider,
  ) {
    double amount = 0;
    String receivedBy = '';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Collection'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: TextInputType.number,
                onChanged: (val) => amount = double.tryParse(val) ?? 0,
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Received By'),
                onChanged: (val) => receivedBy = val,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (amount > 0 && receivedBy.isNotEmpty) {
                  provider.addCollection(
                    DailyCollection(
                      date: DateTime.now(),
                      amount: amount,
                      receivedBy: receivedBy,
                    ),
                  );
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }
}
