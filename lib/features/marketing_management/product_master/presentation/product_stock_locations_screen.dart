import 'package:material_ui/material_ui.dart';

import '../data/models/product_stock_models.dart';

class ProductStockLocationsScreen extends StatelessWidget {
  final ProductMasterModel product;
  final List<BatchStockLevelModel> stockLevels;
  final String movementType;

  const ProductStockLocationsScreen({
    super.key,
    required this.product,
    required this.stockLevels,
    required this.movementType,
  });

  bool get _isStockOut => movementType == 'OUT';

  int get _totalStock => stockLevels.fold<int>(
        0,
        (total, stock) =>
            total + (_isStockOut ? stock.availableQuantity : stock.quantity),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isStockOut ? 'Stock Out' : 'Edit Stock'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_isStockOut ? 'Available' : 'Total'} across locations: '
                  '$_totalStock ${product.unit}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  _isStockOut
                      ? 'Choose a location to record stock going out.'
                      : 'Choose a location to edit only that batch stock.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: stockLevels.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final stock = stockLevels[index];
                final quantity = _isStockOut
                    ? stock.availableQuantity
                    : stock.quantity;

                return Card(
                  child: ListTile(
                    title: Text(
                      'Batch: ${stock.batchNumber}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Warehouse: ${stock.warehouse?.name ?? "N/A"}\n'
                      '${_isStockOut ? 'Available' : 'Current stock'}: '
                      '$quantity ${product.unit}',
                    ),
                    isThreeLine: true,
                    trailing: TextButton(
                      onPressed: () => Navigator.pop(context, stock),
                      child: Text(_isStockOut ? 'Stock Out' : 'Edit'),
                    ),
                    onTap: () => Navigator.pop(context, stock),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
