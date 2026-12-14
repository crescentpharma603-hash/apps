import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/product_stock_models.dart';
import '../data/product_stock_service.dart';

class ProductStockLocationsScreen extends StatefulWidget {
  final ProductMasterModel product;
  final List<BatchStockLevelModel> stockLevels;
  final String movementType;
  final Future<void> Function()? onStockDeleted;

  const ProductStockLocationsScreen({
    super.key,
    required this.product,
    required this.stockLevels,
    required this.movementType,
    this.onStockDeleted,
  });

  @override
  State<ProductStockLocationsScreen> createState() =>
      _ProductStockLocationsScreenState();
}

class _ProductStockLocationsScreenState
    extends State<ProductStockLocationsScreen> {
  final ProductStockService _service = ProductStockService();
  late List<BatchStockLevelModel> _stockLevels;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _stockLevels = List.of(widget.stockLevels);
  }

  bool get _isStockOut => widget.movementType == 'OUT';

  int get _totalStock => _stockLevels.fold<int>(
    0,
    (total, stock) =>
        total + (_isStockOut ? stock.availableQuantity : stock.quantity),
  );

  Future<void> _deleteBatch(BatchStockLevelModel stock) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Stock Batch'),
        content: Text(
          'Delete batch "${stock.batchNumber}" for ${widget.product.name}? '
          'Remaining stock will be recorded as a write-off. Reserved stock '
          'cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete Batch'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || _isDeleting) return;

    setState(() => _isDeleting = true);
    EasyLoading.show(status: 'Deleting batch...');
    try {
      await _service.deleteStockLevel(stock.id);
      EasyLoading.dismiss();
      if (!mounted) return;
      setState(() {
        _stockLevels.removeWhere((item) => item.id == stock.id);
      });
      await widget.onStockDeleted?.call();
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Batch deleted');
    } catch (error) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to delete batch: $error');
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isStockOut ? 'Stock Out' : 'Edit Stock')),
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
                  widget.product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_isStockOut ? 'Available' : 'Total'} across locations: '
                  '$_totalStock ${widget.product.unit}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  _isStockOut
                      ? 'Choose a location to record stock going out.'
                      : 'Choose a location to edit only that batch stock.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _stockLevels.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final stock = _stockLevels[index];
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
                      '$quantity ${widget.product.unit}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, stock),
                          child: Text(_isStockOut ? 'Stock Out' : 'Edit'),
                        ),
                        IconButton(
                          tooltip: 'Delete batch',
                          onPressed: _isDeleting
                              ? null
                              : () => _deleteBatch(stock),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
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
