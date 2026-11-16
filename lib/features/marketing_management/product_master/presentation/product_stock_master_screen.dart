import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../helpers/di.dart';
import '../data/models/product_stock_models.dart';
import '../data/product_stock_service.dart';
import 'adjust_stock_screen.dart';
import '../../stock_transfer/presentation/stock_transfer_screen.dart';

class ProductStockMasterScreen extends StatefulWidget {
  const ProductStockMasterScreen({super.key});

  @override
  State<ProductStockMasterScreen> createState() => _ProductStockMasterScreenState();
}

class _ProductStockMasterScreenState extends State<ProductStockMasterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ProductStockService _service = ProductStockService();

  List<ProductMasterModel> _products = [];
  int? _totalProductCount;
  List<BatchStockLevelModel> _stockLevels = [];
  List<LowStockProductModel> _lowStockProducts = [];
  List<BatchStockLevelModel> _expiringBatches = [];

  bool _isLoadingProducts = true;
  bool _isLoadingStocks = true;
  bool _isLoadingLowStock = true;
  bool _isLoadingExpiring = true;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    _fetchProducts();
    _fetchStockLevels();
    _fetchLowStock();
    _fetchExpiring();
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoadingProducts = true);
    final items = await _service.getProducts(search: _searchController.text);
    setState(() {
      _products = items;
      _totalProductCount = _service.totalProductCount;
      _isLoadingProducts = false;
    });
  }

  Future<void> _fetchStockLevels() async {
    setState(() => _isLoadingStocks = true);
    final items = await _service.getStockLevels(search: _searchController.text);
    setState(() {
      _stockLevels = items;
      _isLoadingStocks = false;
    });
  }

  Future<void> _fetchLowStock() async {
    setState(() => _isLoadingLowStock = true);
    final items = await _service.getLowStockProducts();
    setState(() {
      _lowStockProducts = items;
      _isLoadingLowStock = false;
    });
  }

  Future<void> _fetchExpiring() async {
    setState(() => _isLoadingExpiring = true);
    final items = await _service.getExpiringBatches(days: 90);
    setState(() {
      _expiringBatches = items;
      _isLoadingExpiring = false;
    });
  }

  bool get _isSuperAdmin {
    final isSuper = appData.read('is_superuser') ?? false;
    final isStaff = appData.read('is_staff') ?? false;
    final role = (appData.read('role') ?? appData.read('role_type') ?? '').toString().toLowerCase();
    return isSuper || isStaff || role.contains('super') || role.contains('admin');
  }

  void _showCreateProductDialog() {
    final nameCtrl = TextEditingController();
    final genericCtrl = TextEditingController();
    final tpCtrl = TextEditingController();
    final mrpCtrl = TextEditingController();
    String selectedUnit = 'Box';
    CategoryModel? selectedCategory;
    List<CategoryModel> categoryList = [];
    bool loadingCats = true;
    final formKey = GlobalKey<FormState>();

    // Fetch categories
    _service.getCategories().then((cats) {
      categoryList = cats;
      if (cats.isNotEmpty) selectedCategory = cats.first;
      loadingCats = false;
    }).catchError((_) {
      loadingCats = false;
    });

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (loadingCats && categoryList.isEmpty) {
              _service.getCategories().then((cats) {
                if (dialogCtx.mounted) {
                  setDialogState(() {
                    categoryList = cats;
                    if (cats.isNotEmpty) selectedCategory = cats.first;
                    loadingCats = false;
                  });
                }
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: const [
                  Icon(Icons.add_box_rounded, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Create New Product', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Product Name *',
                          hintText: 'e.g. Paracetamol 500mg',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Product name required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: genericCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Generic Name',
                          hintText: 'e.g. Acetaminophen',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Category Dropdown
                      if (categoryList.isNotEmpty) ...[
                        DropdownButtonFormField<CategoryModel>(
                          initialValue: selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category *',
                            border: OutlineInputBorder(),
                          ),
                          items: categoryList
                              .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setDialogState(() => selectedCategory = val);
                          },
                        ),
                        const SizedBox(height: 12),
                      ],

                      DropdownButtonFormField<String>(
                        initialValue: selectedUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit *',
                          border: OutlineInputBorder(),
                        ),
                        items: ['Box', 'Strip', 'Vial', 'Bottle', 'Piece', 'Pack', 'Ampoule']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedUnit = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: tpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'TP Price',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: mrpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'MRP Price',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(dialogCtx);
                    EasyLoading.show(status: 'Creating product...');
                    try {
                      final int catId = selectedCategory?.id ?? 1;
                      await _service.createProduct({
                        'name': nameCtrl.text.trim(),
                        'generic_name': genericCtrl.text.trim().isNotEmpty ? genericCtrl.text.trim() : null,
                        'unit': selectedUnit,
                        'category_id': catId,
                        'category': catId,
                        'tp_price': tpCtrl.text.trim().isNotEmpty ? tpCtrl.text.trim() : null,
                        'mrp_price': mrpCtrl.text.trim().isNotEmpty ? mrpCtrl.text.trim() : null,
                        'is_active': true,
                      });
                      EasyLoading.dismiss();
                      EasyLoading.showSuccess('Product created successfully!');
                      _loadAllData();
                    } catch (e) {
                      EasyLoading.dismiss();
                      EasyLoading.showError('Failed to create product');
                    }
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Product & Stock Master',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (_isSuperAdmin) ...[
            IconButton(
              icon: const Icon(Icons.swap_horiz_rounded),
              tooltip: 'Stock Transfer',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const StockTransferScreen(),
                  ),
                );
                _loadAllData();
              },
            ),
            IconButton(
              icon: const Icon(Icons.add_box_rounded),
              tooltip: 'Create New Product',
              onPressed: _showCreateProductDialog,
            ),
            IconButton(
              icon: const Icon(Icons.tune_rounded),
              tooltip: 'Adjust Stock / Movement',
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdjustStockScreen(),
                  ),
                );
                if (result == true) {
                  _loadAllData();
                }
              },
            ),
          ],
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.inventory_2, size: 20), text: 'Products'),
            Tab(icon: Icon(Icons.layers, size: 20), text: 'Batches'),
            Tab(icon: Icon(Icons.warning_amber, size: 20), text: 'Low Stock'),
            Tab(icon: Icon(Icons.timer, size: 20), text: 'Expiring'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search & Summary Header
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _loadAllData(),
                  decoration: InputDecoration(
                    hintText: 'Search product, generic, batch or unique ID...',
                    prefixIcon: const Icon(Icons.search, color: Colors.blueGrey),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _loadAllData();
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 2.5,
                  children: [
                    _buildKpiCard('Total Products', '${_totalProductCount ?? _products.length}', Colors.blue),
                    _buildKpiCard('Active Batches', '${_stockLevels.length}', Colors.teal),
                    _buildKpiCard('Low Stock', '${_lowStockProducts.length}', Colors.orange),
                    _buildKpiCard('Expiring <90d', '${_expiringBatches.length}', Colors.red),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProductListTab(),
                _buildStockLevelsTab(),
                _buildLowStockTab(),
                _buildExpiringTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _isSuperAdmin
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdjustStockScreen(),
                  ),
                );
                if (result == true) {
                  _loadAllData();
                }
              },
              backgroundColor: Theme.of(context).primaryColor,
              icon: const Icon(Icons.tune_rounded, color: Colors.white),
              label: const Text(
                'Adjust Stock',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }

  Widget _buildKpiCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[800],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductListTab() {
    if (_isLoadingProducts) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_products.isEmpty) {
      return const Center(child: Text('No products found'));
    }
    return RefreshIndicator(
      onRefresh: _fetchProducts,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                child: Icon(Icons.medication, color: Theme.of(context).primaryColor),
              ),
              title: Text(
                product.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              subtitle: Text(
                '${product.genericName ?? "No Generic Name"} • Unique ID: ${product.uniqueId ?? "N/A"}\n'
                'TP: ৳${product.tpPrice ?? "0.00"} | MRP: ৳${product.mrpPrice ?? "0.00"} | Stock: ${product.totalStock} ${product.unit}',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }

  Widget _buildStockLevelsTab() {
    if (_isLoadingStocks) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_stockLevels.isEmpty) {
      return const Center(child: Text('No batch stocks found'));
    }
    return RefreshIndicator(
      onRefresh: _fetchStockLevels,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _stockLevels.length,
        itemBuilder: (context, index) {
          final stock = _stockLevels[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        stock.product?.name ?? 'Unknown Product',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Batch: ${stock.batchNumber}',
                          style: const TextStyle(
                              color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Warehouse: ${stock.warehouse?.name ?? "N/A"}',
                      style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Available: ${stock.availableQuantity} ${stock.product?.unit ?? "Pcs"}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13)),
                      Text('Expiry: ${stock.expiryDate ?? "N/A"}',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLowStockTab() {
    if (_isLoadingLowStock) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_lowStockProducts.isEmpty) {
      return const Center(child: Text('No low stock alerts'));
    }
    return RefreshIndicator(
      onRefresh: _fetchLowStock,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _lowStockProducts.length,
        itemBuilder: (context, index) {
          final item = _lowStockProducts[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.orangeAccent,
                child: Icon(Icons.warning, color: Colors.white),
              ),
              title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  'Current Stock: ${item.totalStock} | Min Required: ${item.minStockLevel} (Deficit: ${item.deficit})'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpiringTab() {
    if (_isLoadingExpiring) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_expiringBatches.isEmpty) {
      return const Center(child: Text('No expiring batches found'));
    }
    return RefreshIndicator(
      onRefresh: _fetchExpiring,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _expiringBatches.length,
        itemBuilder: (context, index) {
          final batch = _expiringBatches[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.redAccent,
                child: Icon(Icons.timer_off, color: Colors.white),
              ),
              title: Text(batch.product?.name ?? 'Product ${batch.batchNumber}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  'Batch: ${batch.batchNumber} | Expiry: ${batch.expiryDate ?? "N/A"}\nAvailable: ${batch.availableQuantity}'),
            ),
          );
        },
      ),
    );
  }
}
