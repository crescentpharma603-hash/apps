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
              stock.warehouse?.name,
            ]);
      }).toList();

  List<_AggregatedWarehouseStock> get _aggregatedStockLevels {
    final grouped = <String, List<BatchStockLevelModel>>{};
    for (final stock in _visibleStockLevels) {
      final productKey = stock.product?.id != null && stock.product!.id > 0
          ? 'p:${stock.product!.id}'
          : 'pn:${stock.product?.name ?? stock.id}';
      final warehouseKey =
          stock.warehouse?.id != null && stock.warehouse!.id > 0
          ? 'w:${stock.warehouse!.id}'
          : 'wn:${stock.warehouse?.name ?? ''}';
      grouped.putIfAbsent('$productKey|$warehouseKey', () => []).add(stock);
    }
    return grouped.values
        .map((batches) => _AggregatedWarehouseStock(batches: batches))
        .toList();
  }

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
            ]);
      }).toList();

  int get _physicalUnits =>
      _visibleStockLevels.fold(0, (total, stock) => total + stock.quantity);

  int get _productCount => _visibleStockLevels
      .map(
        (stock) => stock.product?.id != null && stock.product!.id > 0
            ? stock.product!.id
            : stock.product?.name ?? stock.id,
      )
      .toSet()
      .length;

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
                    hintText: 'Search product, warehouse...',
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
                  key: ValueKey(_selectedWarehouseId),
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
    final stockGroups = _aggregatedStockLevels;
    if (stockGroups.isEmpty) {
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
                  _summaryValue('Total Stock', '$_physicalUnits'),
                ],
              ),
            ),
          ),
          ...stockGroups.map(_buildStockCard),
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

  Widget _buildStockCard(_AggregatedWarehouseStock item) {
    final product = item.product;
    final warehouse = item.warehouse;
    final primaryStock = item.primaryStock;
    final canEditSingleEntry = item.batches.length == 1;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
        title: Text(
          product?.name ?? 'Unknown product',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Warehouse: ${warehouse?.name ?? "N/A"}'
          '${warehouse?.isOwnerWarehouse == true ? " (Main Stock)" : ""}',
        ),
        isThreeLine: false,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${item.totalQuantity}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  product?.unit ?? 'Stock',
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
            if ((canEditSingleEntry &&
                    (widget.onEditStockLevel != null ||
                        widget.onDeleteStockLevel != null)) ||
                widget.onStockMovement != null)
              PopupMenuButton<String>(
                tooltip: 'Stock actions',
                onSelected: (action) async {
                  if (action == 'edit') {
                    await widget.onEditStockLevel?.call(primaryStock);
                  } else if (action == 'in') {
                    await widget.onStockMovement?.call(primaryStock, 'IN');
                  } else if (action == 'out') {
                    await widget.onStockMovement?.call(
                      item.primaryAvailableStock,
                      'OUT',
                    );
                  } else if (action == 'adjust') {
                    await widget.onStockMovement?.call(
                      primaryStock,
                      'ADJUSTMENT',
                    );
                  } else if (action == 'delete') {
                    await widget.onDeleteStockLevel?.call(primaryStock);
                  }
                  await _loadData();
                },
                itemBuilder: (context) => [
                  if (canEditSingleEntry && widget.onEditStockLevel != null)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Stock'),
                    ),
                  if (widget.onStockMovement != null) ...[
                    const PopupMenuItem(value: 'in', child: Text('Stock In')),
                    const PopupMenuItem(value: 'out', child: Text('Stock Out')),
                    const PopupMenuItem(
                      value: 'adjust',
                      child: Text('Adjust Stock'),
                    ),
                  ],
                  if (canEditSingleEntry && widget.onDeleteStockLevel != null)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Stock'),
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
                        '${item.productName} · ${item.quantity} units',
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

/// Aggregates all batch rows for the same product and warehouse so Office Stock
/// shows a single total quantity regardless of batch numbers.
class _AggregatedWarehouseStock {
  final List<BatchStockLevelModel> batches;

  _AggregatedWarehouseStock({required this.batches});

  ProductMasterModel? get product => batches.first.product;

  StockWarehouseModel? get warehouse => batches.first.warehouse;

  int get totalQuantity =>
      batches.fold(0, (total, stock) => total + stock.quantity);

  BatchStockLevelModel get primaryStock => batches.reduce(
    (best, current) => current.quantity > best.quantity ? current : best,
  );

  BatchStockLevelModel get primaryAvailableStock => batches.reduce(
    (best, current) =>
        current.availableQuantity > best.availableQuantity ? current : best,
  );
}
