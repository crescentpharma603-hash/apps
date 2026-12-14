import 'package:material_ui/material_ui.dart';
import '../../stock_transfer/data/models/stock_transfer_models.dart';
import '../../stock_transfer/presentation/data/stock_transfer_service.dart';
import '../data/models/product_stock_models.dart';
import '../data/product_stock_service.dart';

class OfficeStockScreen extends StatefulWidget {
  final Future<void> Function(BatchStockLevelModel stock)? onEditStockLevel;
  final Future<void> Function(BatchStockLevelModel stock, String movementType)?
  onStockMovement;
  final Future<void> Function(BatchStockLevelModel stock)? onDeleteStockLevel;

  const OfficeStockScreen({
    super.key,
    this.onEditStockLevel,
    this.onStockMovement,
    this.onDeleteStockLevel,
  });

  @override
  State<OfficeStockScreen> createState() => _OfficeStockScreenState();
}

class _OfficeStockScreenState extends State<OfficeStockScreen>
    with SingleTickerProviderStateMixin {
  final ProductStockService _stockService = ProductStockService();
  final StockTransferService _transferService = StockTransferService();
  final TextEditingController _searchController = TextEditingController();
  late final TabController _tabController;

  List<StockWarehouseModel> _warehouses = [];
  List<BatchStockLevelModel> _stockLevels = [];
  List<StockTransferModel> _transfers = [];
  int? _selectedWarehouseId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _stockService.getWarehouses(),
      _stockService.getStockLevels(pageSize: 100),
      _transferService.getStockTransfers(),
    ]);
    if (!mounted) return;

    final allWarehouses = results[0] as List<StockWarehouseModel>;
    setState(() {
      _warehouses = allWarehouses;
      _stockLevels = results[1] as List<BatchStockLevelModel>;
      _transfers = results[2] as List<StockTransferModel>;
      if (_selectedWarehouseId != null &&
          !_warehouses.any((item) => item.id == _selectedWarehouseId)) {
        _selectedWarehouseId = null;
      }
      _isLoading = false;
    });
  }

  bool _matchesSearch(Iterable<String?> values) {
    final query = _searchController.text.trim().toLowerCase();
    return query.isEmpty ||
        values.any((value) => value?.toLowerCase().contains(query) ?? false);
  }

  List<BatchStockLevelModel> get _visibleStockLevels =>
      _stockLevels.where((stock) {
        final matchesWarehouse =
            _selectedWarehouseId == null ||
            stock.warehouse?.id == _selectedWarehouseId;
        return matchesWarehouse &&
            _matchesSearch([
              stock.product?.name,
              stock.product?.genericName,
              stock.product?.uniqueId,
              stock.batchNumber,
              stock.warehouse?.name,
            ]);
      }).toList();

  List<StockTransferModel> get _visibleTransfers =>
      _transfers.where((transfer) {
        final matchesWarehouse =
            _selectedWarehouseId == null ||
            transfer.fromWarehouse.id == _selectedWarehouseId ||
            transfer.toWarehouse.id == _selectedWarehouseId;
        return matchesWarehouse &&
            _matchesSearch([
              transfer.transferNumber,
              transfer.fromWarehouse.name,
              transfer.toWarehouse.name,
              ...transfer.items.map((item) => item.productName),
              ...transfer.items.map((item) => item.batchNumber),
            ]);
      }).toList();

  int get _physicalUnits =>
      _visibleStockLevels.fold(0, (total, stock) => total + stock.quantity);

  int get _reservedUnits => _visibleStockLevels.fold(
    0,
    (total, stock) => total + stock.reservedQuantity,
  );

  int get _availableUnits => _visibleStockLevels.fold(
    0,
    (total, stock) => total + stock.availableQuantity,
  );

  int get _productCount =>
      _visibleStockLevels.map((stock) => stock.product?.id).toSet().length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Master & Transfers'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.inventory_2_outlined),
              text: 'Main & Office Stock',
            ),
            Tab(icon: Icon(Icons.swap_horiz_rounded), text: 'Transfers'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search product, batch, warehouse...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  initialValue: _selectedWarehouseId,
                  decoration: InputDecoration(
                    labelText: 'Warehouse',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All warehouses'),
                    ),
                    ..._warehouses.map(
                      (warehouse) => DropdownMenuItem<int?>(
                        value: warehouse.id,
                        child: Text(
                          warehouse.isOwnerWarehouse
                              ? '${warehouse.name} (Main Stock)'
                              : warehouse.name,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (warehouseId) =>
                      setState(() => _selectedWarehouseId = warehouseId),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [_buildStockTab(), _buildTransfersTab()],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockTab() {
    final stockLevels = _visibleStockLevels;
    if (stockLevels.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: Text('No stock found')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 16,
                runSpacing: 12,
                children: [
                  _summaryValue('Products', '$_productCount'),
                  _summaryValue('Physical', '$_physicalUnits'),
                  _summaryValue('Reserved', '$_reservedUnits'),
                  _summaryValue('Sellable', '$_availableUnits'),
                ],
              ),
            ),
          ),
          ...stockLevels.map(_buildStockCard),
        ],
      ),
    );
  }

  Widget _summaryValue(String label, String value) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
      Text(label, style: const TextStyle(fontSize: 11)),
    ],
  );

  Widget _buildStockCard(BatchStockLevelModel stock) {
    final product = stock.product;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
        title: Text(
          product?.name ?? 'Unknown product',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Warehouse: ${stock.warehouse?.name ?? "N/A"}'
          '${stock.warehouse?.isOwnerWarehouse == true ? " (Main Stock)" : ""}\n'
          'Batch: ${stock.batchNumber} · '
          'Physical: ${stock.quantity} · Reserved: ${stock.reservedQuantity}',
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${stock.availableQuantity}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('Available', style: TextStyle(fontSize: 10)),
              ],
            ),
            if (widget.onEditStockLevel != null ||
                widget.onStockMovement != null ||
                widget.onDeleteStockLevel != null)
              PopupMenuButton<String>(
                tooltip: 'Stock actions',
                onSelected: (action) async {
                  if (action == 'edit') {
                    await widget.onEditStockLevel?.call(stock);
                  } else if (action == 'in') {
                    await widget.onStockMovement?.call(stock, 'IN');
                  } else if (action == 'out') {
                    await widget.onStockMovement?.call(stock, 'OUT');
                  } else if (action == 'adjust') {
                    await widget.onStockMovement?.call(stock, 'ADJUSTMENT');
                  } else if (action == 'delete') {
                    await widget.onDeleteStockLevel?.call(stock);
                  }
                  await _loadData();
                },
                itemBuilder: (context) => [
                  if (widget.onEditStockLevel != null)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Batch'),
                    ),
                  if (widget.onStockMovement != null) ...[
                    const PopupMenuItem(value: 'in', child: Text('Stock In')),
                    const PopupMenuItem(value: 'out', child: Text('Stock Out')),
                    const PopupMenuItem(
                      value: 'adjust',
                      child: Text('Adjust Stock'),
                    ),
                  ],
                  if (widget.onDeleteStockLevel != null)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Batch'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransfersTab() {
    final transfers = _visibleTransfers;
    if (transfers.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: Text('No transfers found')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: transfers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final transfer = transfers[index];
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
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(transfer.status.replaceAll('_', ' ')),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${transfer.fromWarehouse.name} → ${transfer.toWarehouse.name}',
                  ),
                  Text(
                    'Date: ${transfer.transferDate} · By: ${transfer.transferredBy}',
                  ),
                  const Divider(),
                  ...transfer.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${item.productName} · Batch ${item.batchNumber} · '
                        '${item.quantity} units',
                      ),
                    ),
                  ),
                  if ((transfer.notes ?? '').trim().isNotEmpty)
                    Text('Notes: ${transfer.notes}'),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
