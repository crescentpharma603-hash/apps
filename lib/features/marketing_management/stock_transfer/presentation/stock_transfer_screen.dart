import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import '../data/models/stock_transfer_models.dart';
import 'data/stock_transfer_service.dart';

class StockTransferScreen extends StatefulWidget {
  const StockTransferScreen({Key? key}) : super(key: key);

  @override
  State<StockTransferScreen> createState() => _StockTransferScreenState();
}

class _StockTransferScreenState extends State<StockTransferScreen> {
  final StockTransferService _service = StockTransferService();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  List<WarehouseModel> _warehouses = [];
  WarehouseModel? _selectedSourceWarehouse;
  WarehouseModel? _selectedDestinationWarehouse;

  List<StockLevelModel> _sourceStockLevels = [];

  // Transfer Rows
  List<_TransferRowData> _transferRows = [];

  bool _isLoadingWarehouses = true;
  bool _isLoadingStocks = false;

  @override
  void initState() {
    super.initState();
    _dateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _loadWarehouses();
    _addNewRow();
  }

  Future<void> _loadWarehouses() async {
    setState(() => _isLoadingWarehouses = true);
    final warehouses = await _service.getWarehouses();
    setState(() {
      _warehouses = warehouses;
      _isLoadingWarehouses = false;
    });
  }

  Future<void> _onSourceWarehouseChanged(WarehouseModel? warehouse) async {
    setState(() {
      _selectedSourceWarehouse = warehouse;
      if (_selectedDestinationWarehouse?.id == warehouse?.id) {
        _selectedDestinationWarehouse = null;
      }
      _sourceStockLevels.clear();
      for (var row in _transferRows) {
        row.clearSelection();
      }
    });

    if (warehouse != null) {
      setState(() => _isLoadingStocks = true);
      final stocks = await _service.getStockLevels(warehouse.id);
      setState(() {
        _sourceStockLevels = stocks;
        _isLoadingStocks = false;
      });
    }
  }

  void _addNewRow() {
    setState(() {
      _transferRows.add(_TransferRowData());
    });
  }

  void _removeRow(int index) {
    if (_transferRows.length > 1) {
      setState(() {
        _transferRows.removeAt(index);
      });
    }
  }

  int get _totalUnits {
    return _transferRows.fold(0, (sum, row) {
      final q = int.tryParse(row.quantityController.text) ?? 0;
      return sum + q;
    });
  }

  Future<void> _submitTransfer() async {
    if (_selectedSourceWarehouse == null || _selectedDestinationWarehouse == null) {
      EasyLoading.showToast('Please select source and destination warehouses');
      return;
    }

    List<TransferItemPayload> items = [];
    for (var row in _transferRows) {
      if (row.selectedStock == null) continue;
      final q = int.tryParse(row.quantityController.text) ?? 0;
      if (q <= 0) continue;
      items.add(TransferItemPayload(
        productId: row.selectedStock!.productId,
        batchNumber: row.selectedStock!.batchNumber,
        quantity: q,
      ));
    }

    if (items.isEmpty) {
      EasyLoading.showToast('Please add at least one valid product to transfer');
      return;
    }

    final request = CreateTransferRequest(
      fromWarehouseId: _selectedSourceWarehouse!.id,
      toWarehouseId: _selectedDestinationWarehouse!.id,
      transferDate: _dateController.text,
      notes: _notesController.text,
      items: items,
    );

    EasyLoading.show(status: 'Processing...');
    final success = await _service.createStockTransfer(request);
    EasyLoading.dismiss();

    if (success) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfer'),
      ),
      body: _isLoadingWarehouses
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderInfo(),
                  const SizedBox(height: 16),
                  _buildProductList(),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _addNewRow,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Another Product'),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _submitTransfer,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Complete Transfer', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderInfo() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<WarehouseModel>(
              decoration: const InputDecoration(labelText: 'Source Warehouse'),
              value: _selectedSourceWarehouse,
              items: _warehouses.map((w) {
                return DropdownMenuItem(value: w, child: Text(w.name));
              }).toList(),
              onChanged: _onSourceWarehouseChanged,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<WarehouseModel>(
              decoration: const InputDecoration(labelText: 'Destination Warehouse'),
              value: _selectedDestinationWarehouse,
              items: _warehouses.where((w) => w.id != _selectedSourceWarehouse?.id).map((w) {
                return DropdownMenuItem(value: w, child: Text(w.name));
              }).toList(),
              onChanged: (w) => setState(() => _selectedDestinationWarehouse = w),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _dateController,
              decoration: const InputDecoration(labelText: 'Transfer Date'),
              readOnly: true,
              onTap: () async {
                DateTime? pickedDate = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2101),
                );
                if (pickedDate != null) {
                  setState(() {
                    _dateController.text = DateFormat('yyyy-MM-dd').format(pickedDate);
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes (Optional)'),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductList() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Products to Transfer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Total Units: $_totalUnits',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoadingStocks) const Center(child: LinearProgressIndicator()),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _transferRows.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final row = _transferRows[index];

                // Ensure selectedStock still exists in _sourceStockLevels
                if (row.selectedStock != null && !_sourceStockLevels.any((s) => s.id == row.selectedStock!.id)) {
                  row.selectedStock = null;
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<StockLevelModel>(
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Product & Batch',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        ),
                        value: row.selectedStock,
                        items: _sourceStockLevels.map((stock) {
                          return DropdownMenuItem(
                            value: stock,
                            child: Text('${stock.productName} (${stock.batchNumber}) - Avail: ${stock.availableQuantity}'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            row.selectedStock = val;
                            row.quantityController.text = ''; // Reset quantity on change
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: row.quantityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qty',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        ),
                        onChanged: (val) {
                          // Validation
                          final inputQty = int.tryParse(val) ?? 0;
                          if (row.selectedStock != null && inputQty > row.selectedStock!.availableQuantity) {
                            EasyLoading.showToast('Exceeds available quantity');
                            row.quantityController.text = row.selectedStock!.availableQuantity.toString();
                          }
                          setState(() {});
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeRow(index),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TransferRowData {
  StockLevelModel? selectedStock;
  final TextEditingController quantityController = TextEditingController();

  void clearSelection() {
    selectedStock = null;
    quantityController.clear();
  }
}
