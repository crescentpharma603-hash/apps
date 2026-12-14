import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import '../data/models/stock_transfer_models.dart';
import 'data/stock_transfer_service.dart';

class StockTransferScreen extends StatefulWidget {
  const StockTransferScreen({super.key});

  @override
  State<StockTransferScreen> createState() => _StockTransferScreenState();
}

class _StockTransferScreenState extends State<StockTransferScreen>
    with SingleTickerProviderStateMixin {
  final StockTransferService _service = StockTransferService();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  late final TabController _tabController;

  List<WarehouseModel> _warehouses = [];
  List<StockTransferModel> _transfers = [];
  WarehouseModel? _selectedSourceWarehouse;
  WarehouseModel? _selectedDestinationWarehouse;

  List<StockLevelModel> _sourceStockLevels = [];

  // Transfer Rows
  final List<_TransferRowData> _transferRows = [];

  bool _isLoadingWarehouses = true;
  bool _isLoadingStocks = false;
  bool _isLoadingTransfers = true;
  bool _hasChanges = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _dateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _loadWarehouses();
    _loadTransferHistory();
    _addNewRow();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notesController.dispose();
    _dateController.dispose();
    for (final row in _transferRows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadWarehouses() async {
    setState(() => _isLoadingWarehouses = true);
    final warehouses = await _service.getWarehouses();
    if (!mounted) return;
    setState(() {
      _warehouses = warehouses;
      _isLoadingWarehouses = false;
    });
  }

  Future<void> _loadTransferHistory() async {
    setState(() => _isLoadingTransfers = true);
    final transfers = await _service.getStockTransfers();
    if (!mounted) return;
    setState(() {
      _transfers = transfers;
      _isLoadingTransfers = false;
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
      if (!mounted) return;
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
      late final _TransferRowData removed;
      setState(() {
        removed = _transferRows.removeAt(index);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
  }

  int get _totalUnits {
    return _transferRows.fold(0, (sum, row) {
      final q = int.tryParse(row.quantityController.text) ?? 0;
      return sum + q;
    });
  }

  Future<void> _submitTransfer() async {
    if (_isSubmitting) return;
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

    setState(() => _isSubmitting = true);
    EasyLoading.show(status: 'Processing...');
    final success = await _service.createStockTransfer(request);
    EasyLoading.dismiss();

    if (success) {
      _hasChanges = true;
      await _loadTransferHistory();
      if (mounted) _tabController.animateTo(1);
    }
    if (mounted) setState(() => _isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfer'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(_hasChanges),
        ),
        actions: [
          if (_hasChanges)
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Done'),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.swap_horiz), text: 'New Transfer'),
            Tab(icon: Icon(Icons.history), text: 'Transfer History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _isLoadingWarehouses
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
                    onPressed: _isSubmitting ? null : _submitTransfer,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Complete Transfer', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          _buildTransferHistory(),
        ],
      ),
    );
  }

  Widget _buildTransferHistory() {
    if (_isLoadingTransfers) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_transfers.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadTransferHistory,
        child: ListView(
          children: const [
            SizedBox(height: 180),
            Center(child: Text('No stock transfers found')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadTransferHistory,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _transfers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final transfer = _transfers[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          transfer.transferNumber.isEmpty
                              ? 'Transfer #${transfer.id}'
                              : transfer.transferNumber,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Text(transfer.status.replaceAll('_', ' ')),
                      PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'edit') _editTransfer(transfer);
                          if (action == 'delete') _confirmDeleteTransfer(transfer);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit transfer')),
                          PopupMenuItem(value: 'delete', child: Text('Delete transfer')),
                        ],
                      ),
                    ],
                  ),
                  Text('${transfer.fromWarehouse.name}  →  ${transfer.toWarehouse.name}'),
                  const SizedBox(height: 2),
                  Text('Date: ${transfer.transferDate} · By: ${transfer.transferredBy}'),
                  const Divider(height: 16),
                  ...transfer.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${item.productName} · ${item.batchNumber} · Qty ${item.quantity}',
                        ),
                      )),
                  if ((transfer.notes ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Notes: ${transfer.notes}'),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editTransfer(StockTransferModel transfer) async {
    final dateController = TextEditingController(text: transfer.transferDate);
    final notesController = TextEditingController(text: transfer.notes ?? '');
    final quantityControllers = transfer.items
        .map((item) => TextEditingController(text: item.quantity.toString()))
        .toList();
    final dialogWarehouses = [..._warehouses];
    if (!dialogWarehouses.any((w) => w.id == transfer.fromWarehouse.id)) {
      dialogWarehouses.add(transfer.fromWarehouse);
    }
    if (!dialogWarehouses.any((w) => w.id == transfer.toWarehouse.id)) {
      dialogWarehouses.add(transfer.toWarehouse);
    }
    WarehouseModel? source = dialogWarehouses
        .where((w) => w.id == transfer.fromWarehouse.id)
        .first;
    WarehouseModel? destination = dialogWarehouses
        .where((w) => w.id == transfer.toWarehouse.id)
        .first;
    final formKey = GlobalKey<FormState>();
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${transfer.transferNumber}'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<WarehouseModel>(
                      initialValue: source,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Source warehouse'),
                      items: dialogWarehouses
                          .map((warehouse) => DropdownMenuItem(
                                value: warehouse,
                                child: Text(warehouse.name, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      validator: (value) => value == null ? 'Select source warehouse' : null,
                      onChanged: (value) => setDialogState(() {
                        source = value;
                        if (destination?.id == value?.id) destination = null;
                      }),
                    ),
                    DropdownButtonFormField<WarehouseModel>(
                      key: ValueKey(source?.id),
                      initialValue: destination,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Destination warehouse'),
                      items: dialogWarehouses
                          .where((warehouse) => warehouse.id != source?.id)
                          .map((warehouse) => DropdownMenuItem(
                                value: warehouse,
                                child: Text(warehouse.name, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      validator: (value) => value == null ? 'Select destination warehouse' : null,
                      onChanged: (value) => setDialogState(() => destination = value),
                    ),
                    TextFormField(
                      controller: dateController,
                      readOnly: true,
                      decoration: const InputDecoration(labelText: 'Transfer date'),
                      validator: (value) => value == null || value.isEmpty ? 'Date is required' : null,
                      onTap: () async {
                        final initial = DateTime.tryParse(dateController.text) ?? DateTime.now();
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: initial,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                        );
                        if (picked != null) {
                          dateController.text = DateFormat('yyyy-MM-dd').format(picked);
                        }
                      },
                    ),
                    TextFormField(
                      controller: notesController,
                      decoration: const InputDecoration(labelText: 'Notes'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < transfer.items.length; i++) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${transfer.items[i].productName} · ${transfer.items[i].batchNumber}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextFormField(
                        controller: quantityControllers[i],
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Quantity'),
                        validator: (value) {
                          final quantity = int.tryParse(value ?? '');
                          return quantity == null || quantity < 1
                              ? 'Enter a quantity greater than zero'
                              : null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, formKey.currentState!.validate()),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (shouldSave == true && mounted) {
      final success = await _service.updateStockTransfer(
        id: transfer.id,
        request: CreateTransferRequest(
          fromWarehouseId: source!.id,
          toWarehouseId: destination!.id,
          transferDate: dateController.text,
          notes: notesController.text,
          items: [
            for (var i = 0; i < transfer.items.length; i++)
              TransferItemPayload(
                productId: transfer.items[i].productId,
                batchNumber: transfer.items[i].batchNumber,
                quantity: int.parse(quantityControllers[i].text),
              ),
          ],
        ),
      );
      if (success) {
        _hasChanges = true;
        await _loadTransferHistory();
      }
    }
    dateController.dispose();
    notesController.dispose();
    for (final controller in quantityControllers) {
      controller.dispose();
    }
  }

  Future<void> _confirmDeleteTransfer(StockTransferModel transfer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete stock transfer?'),
        content: Text('Delete ${transfer.transferNumber}? This will remove the transfer record.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final success = await _service.deleteStockTransfer(transfer.id);
      if (success) {
        _hasChanges = true;
        await _loadTransferHistory();
      }
    }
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
              initialValue: _selectedSourceWarehouse,
              items: _warehouses.map((w) {
                return DropdownMenuItem(value: w, child: Text(w.name));
              }).toList(),
              onChanged: _onSourceWarehouseChanged,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<WarehouseModel>(
              decoration: const InputDecoration(labelText: 'Destination Warehouse'),
              initialValue: _selectedDestinationWarehouse,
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

  Future<void> _openProductPicker(_TransferRowData row) async {
    if (_selectedSourceWarehouse == null) {
      EasyLoading.showToast('Please select source warehouse first');
      return;
    }
    if (_isLoadingStocks) {
      EasyLoading.showToast('Loading warehouse stock...');
      return;
    }
    if (_sourceStockLevels.isEmpty) {
      EasyLoading.showToast('No stock available in this warehouse');
      return;
    }

    final picked = await showModalBottomSheet<StockLevelModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ProductBatchPickerSheet(
        stockLevels: _sourceStockLevels,
        selectedStockId: row.selectedStock?.id,
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        row.selectedStock = picked;
        row.quantityController.clear();
      });
    }
  }

  Widget _buildProductList() {
    final primaryColor = Theme.of(context).primaryColor;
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
            const SizedBox(height: 12),
            if (_isLoadingStocks) const Center(child: LinearProgressIndicator()),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _transferRows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final row = _transferRows[index];

                // Ensure selectedStock still exists in _sourceStockLevels
                if (row.selectedStock != null && !_sourceStockLevels.any((s) => s.id == row.selectedStock!.id)) {
                  row.selectedStock = null;
                }

                final selected = row.selectedStock;
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _openProductPicker(row),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected != null
                                    ? primaryColor.withValues(alpha: 0.45)
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: selected == null
                                      ? Text(
                                          _selectedSourceWarehouse == null
                                              ? 'Select source warehouse first'
                                              : 'Select Product & Batch',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade600,
                                          ),
                                        )
                                      : Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              selected.productName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Batch: ${selected.batchNumber} · Avail: ${selected.availableQuantity}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.green.shade800,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.search,
                                  size: 18,
                                  color: Colors.grey.shade600,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 78,
                        child: TextField(
                          controller: row.quantityController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: 'Qty',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onChanged: (val) {
                            final inputQty = int.tryParse(val) ?? 0;
                            if (row.selectedStock != null &&
                                inputQty >
                                    row.selectedStock!.availableQuantity) {
                              EasyLoading.showToast(
                                'Exceeds available quantity',
                              );
                              final maxText = row
                                  .selectedStock!
                                  .availableQuantity
                                  .toString();
                              row.quantityController.value = TextEditingValue(
                                text: maxText,
                                selection: TextSelection.collapsed(
                                  offset: maxText.length,
                                ),
                              );
                            }
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _removeRow(index),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductBatchPickerSheet extends StatefulWidget {
  final List<StockLevelModel> stockLevels;
  final int? selectedStockId;

  const _ProductBatchPickerSheet({
    required this.stockLevels,
    this.selectedStockId,
  });

  @override
  State<_ProductBatchPickerSheet> createState() =>
      _ProductBatchPickerSheetState();
}

class _ProductBatchPickerSheetState extends State<_ProductBatchPickerSheet> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top - 24;
    final sheetHeight = availableHeight
        .clamp(0.0, media.size.height * 0.78)
        .toDouble();

    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.stockLevels.where((stock) {
      if (query.isEmpty) return true;
      return stock.productName.toLowerCase().contains(query) ||
          stock.batchNumber.toLowerCase().contains(query);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select Product & Batch',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${filtered.length} items',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search product name or batch...',
                  prefixIcon: Icon(Icons.search, color: primaryColor),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No matching products found',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final stock = filtered[index];
                        final isSelected = widget.selectedStockId == stock.id;
                        final hasStock = stock.availableQuantity > 0;
                        final badgeBg = hasStock
                            ? const Color(0xFFDCFCE7)
                            : Colors.grey.shade200;
                        final badgeText = hasStock
                            ? const Color(0xFF14532D)
                            : Colors.grey.shade700;

                        return Material(
                          color: isSelected
                              ? primaryColor.withValues(alpha: 0.08)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.pop(context, stock),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? primaryColor
                                      : Colors.grey.shade200,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: primaryColor.withValues(
                                      alpha: 0.12,
                                    ),
                                    child: Icon(
                                      Icons.medication_outlined,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stock.productName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? primaryColor
                                                : Colors.grey.shade900,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.blue.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                'Batch: ${stock.batchNumber}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.blue.shade800,
                                                ),
                                              ),
                                            ),
                                            if ((stock.expiryDate ?? '')
                                                .trim()
                                                .isNotEmpty)
                                              Text(
                                                'Exp: ${stock.expiryDate}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${stock.availableQuantity}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: badgeText,
                                          ),
                                        ),
                                        Text(
                                          'Avail',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: badgeText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.check_circle,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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

  void dispose() => quantityController.dispose();
}
