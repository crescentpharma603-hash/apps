import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _clientNameController = TextEditingController();

  void _showAddItemDialog(BuildContext context, MarketingProvider provider) {
    String name = '';
    double price = 0.0;
    int qty = 1;
    double discount = 0.0;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Product Name'),
                  onChanged: (val) => name = val,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Unit Price'),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => price = double.tryParse(val) ?? 0.0,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => qty = int.tryParse(val) ?? 1,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Discount'),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => discount = double.tryParse(val) ?? 0.0,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (name.isNotEmpty && price > 0) {
                  provider.addToCart(
                    InvoiceItem(
                      productId: DateTime.now().millisecondsSinceEpoch
                          .toString(),
                      productName: name,
                      unitPrice: price,
                      quantity: qty,
                      discount: discount,
                      tax:
                          (price * qty - discount) *
                          0.15, // 15% flat tax for example
                    ),
                  );
                }
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('POS & Billing'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_shopping_cart),
            onPressed: () {
              _showAddItemDialog(
                context,
                Provider.of<MarketingProvider>(context, listen: false),
              );
            },
          ),
        ],
      ),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _clientNameController,
                  decoration: const InputDecoration(
                    labelText: 'Client Name (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) => provider.currentPosClientId = val,
                ),
              ),
              Expanded(
                child: provider.currentPosCart.isEmpty
                    ? const Center(child: Text('Cart is empty.'))
                    : ListView.builder(
                        itemCount: provider.currentPosCart.length,
                        itemBuilder: (context, index) {
                          final item = provider.currentPosCart[index];
                          return ListTile(
                            title: Text(item.productName),
                            subtitle: Text(
                              'Qty: ${item.quantity} | Tax: \$${item.tax.toStringAsFixed(2)} | Disc: \$${item.discount.toStringAsFixed(2)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '\$${item.totalPrice.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle,
                                    color: Colors.red,
                                  ),
                                  onPressed: () =>
                                      provider.removeFromCart(item),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Amount:',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '\$${provider.cartTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: provider.currentPosCart.isEmpty
                                ? null
                                : () {
                                    provider.saveDraft();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Bill saved to Drafts!'),
                                      ),
                                    );
                                    Navigator.pop(context);
                                  },
                            child: const Text('Save Draft'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: provider.currentPosCart.isEmpty
                                ? null
                                : () {
                                    provider.finalizeInvoice();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Invoice Finalized & Generated!',
                                        ),
                                      ),
                                    );
                                    Navigator.pop(context);
                                  },
                            child: const Text('Generate Invoice'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
