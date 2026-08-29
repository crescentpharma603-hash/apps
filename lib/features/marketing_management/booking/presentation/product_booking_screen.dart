import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../provider/marketing_provider.dart';

class ProductBookingScreen extends StatefulWidget {
  const ProductBookingScreen({super.key});

  @override
  State<ProductBookingScreen> createState() => _ProductBookingScreenState();
}

class _ProductBookingScreenState extends State<ProductBookingScreen> {
  final _branchController = TextEditingController();
  final _productController = TextEditingController();
  final _qtyController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Booking')),
      body: Consumer<MarketingProvider>(
        builder: (context, provider, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _branchController,
                      decoration: const InputDecoration(
                        labelText: 'Branch/Office Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _productController,
                      decoration: const InputDecoration(
                        labelText: 'Product Name',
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
                          final branch = _branchController.text.trim();
                          final product = _productController.text.trim();
                          final qty =
                              int.tryParse(_qtyController.text.trim()) ?? 0;

                          if (branch.isNotEmpty &&
                              product.isNotEmpty &&
                              qty > 0) {
                            provider.addBooking(
                              ProductBooking(
                                id: 'BK-${DateTime.now().millisecondsSinceEpoch}',
                                branchName: branch,
                                productName: product,
                                quantity: qty,
                                bookingDate: DateTime.now(),
                              ),
                            );
                            _branchController.clear();
                            _productController.clear();
                            _qtyController.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Booking Confirmed!'),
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
                        child: const Text('Submit Booking Request'),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: provider.bookings.isEmpty
                    ? const Center(child: Text('No bookings found.'))
                    : ListView.builder(
                        itemCount: provider.bookings.length,
                        itemBuilder: (context, index) {
                          final booking = provider.bookings[index];
                          return ListTile(
                            leading: const Icon(
                              Icons.local_shipping,
                              color: Colors.teal,
                            ),
                            title: Text('To: ${booking.branchName}'),
                            subtitle: Text(
                              'Product: ${booking.productName} | Qty: ${booking.quantity}\nDate: ${booking.bookingDate.toString().substring(0, 16)}',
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
