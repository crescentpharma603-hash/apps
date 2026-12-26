import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../helpers/di.dart';
import '../data/models/product_stock_models.dart';
import '../data/product_stock_service.dart';
import 'adjust_stock_screen.dart';
import 'office_stock_screen.dart';
import '../../stock_transfer/presentation/stock_transfer_screen.dart';

enum _ProductAction { edit, stockIn, editStock, stockOut, delete }

enum _BatchEditAction { save, delete }

class ProductStockMasterScreen extends StatefulWidget {
  const ProductStockMasterScreen({super.key});

  @override
  State<ProductStockMasterScreen> createState() =>
      _ProductStockMasterScreenState();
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
  String? _stockLoadError;

  final TextEditingController _searchController = TextEditingController();

  bool _matchesSearch(Iterable<String?> values) {
    final query = _searchController.text.trim().toLowerCase();
    return query.isEmpty ||
        values.any((value) => value?.toLowerCase().contains(query) ?? false);
  }

  List<ProductMasterModel> get _visibleProducts => _products
      .where(
        (product) => _matchesSearch([
          product.name,
          product.genericName,
          product.uniqueId,
        ]),
      )
      .toList();

  List<BatchStockLevelModel> get _visibleStockLevels => _stockLevels
      .where(
        (stock) => _matchesSearch([
          stock.product?.name,
          stock.product?.genericName,
          stock.product?.uniqueId,
          stock.batchNumber,
        ]),
      )
      .toList();

  List<BatchStockLevelModel> _officeBatchesForProduct(int productId) => _stockLevels
      .where(
        (stock) =>
            stock.product?.id == productId &&
            stock.warehouse?.isOwnerWarehouse != true,
      )
      .toList();

  int _officeStockForProduct(int productId) =>
      _officeBatchesForProduct(
        productId,
      ).fold(0, (total, stock) => total + stock.quantity);

  List<LowStockProductModel> get _visibleLowStockProducts => _lowStockProducts
      .where(
        (product) => _matchesSearch([
          product.name,
          product.genericName,
          product.uniqueId,
        ]),
      )
      .toList();

  List<BatchStockLevelModel> get _visibleExpiringBatches => _expiringBatches
      .where(
        (batch) => _matchesSearch([
          batch.product?.name,
          batch.product?.genericName,
          batch.product?.uniqueId,
          batch.batchNumber,
        ]),
      )
      .toList();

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
    final items = await _service.getProducts();
    if (!mounted) return;
    setState(() {
      _products = items;
      _totalProductCount = _service.totalProductCount;
      _isLoadingProducts = false;
    });
  }

  Future<void> _fetchStockLevels() async {
    setState(() {
      _isLoadingStocks = true;
      _stockLoadError = null;
    });
    final items = await _service.getStockLevels();
    if (!mounted) return;
    setState(() {
      if (_service.lastStockError == null || items.isNotEmpty) {
        _stockLevels = items;
      }
      _stockLoadError = _service.lastStockError;
      _isLoadingStocks = false;
    });
  }

  Future<void> _refreshProductsAndStocks() =>
      Future.wait([_fetchProducts(), _fetchStockLevels()]);

  Future<void> _fetchLowStock() async {
    setState(() => _isLoadingLowStock = true);
    final items = await _service.getLowStockProducts();
    if (!mounted) return;
    setState(() {
      _lowStockProducts = items;
      _isLoadingLowStock = false;
    });
  }

  Future<void> _fetchExpiring() async {
    setState(() => _isLoadingExpiring = true);
    final items = await _service.getExpiringBatches(days: 90);
    if (!mounted) return;
    setState(() {
      _expiringBatches = items;
      _isLoadingExpiring = false;
    });
  }

  bool get _isSuperAdmin {
    final isSuper = appData.read('is_superuser') ?? false;
    final isStaff = appData.read('is_staff') ?? false;
    final role = (appData.read('role') ?? appData.read('role_type') ?? '')
        .toString()
        .toLowerCase();
    return isSuper ||
        isStaff ||
        role.contains('super') ||
        role.contains('admin');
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
    _service
        .getCategories()
        .then((cats) {
          categoryList = cats;
          if (cats.isNotEmpty) selectedCategory = cats.first;
          loadingCats = false;
        })
        .catchError((_) {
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: const [
                  Icon(Icons.add_box_rounded, color: Colors.blue),
                  SizedBox(width: 8),
                  Text(
                    'Create New Product',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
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
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Product name required'
                            : null,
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
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => selectedCategory = val);
                            }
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
                        items:
                            [
                                  'Box',
                                  'Strip',
                                  'Vial',
                                  'Bottle',
                                  'Piece',
                                  'Pack',
                                  'Ampoule',
                                ]
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedUnit = val);
                          }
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
                        'generic_name': genericCtrl.text.trim().isNotEmpty
                            ? genericCtrl.text.trim()
                            : null,
                        'unit': selectedUnit,
                        'category_id': catId,
                        'category': catId,
                        'tp_price': tpCtrl.text.trim().isNotEmpty
                            ? tpCtrl.text.trim()
                            : null,
                        'mrp_price': mrpCtrl.text.trim().isNotEmpty
                            ? mrpCtrl.text.trim()
                            : null,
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

  Future<void> _editProduct(ProductMasterModel product) async {
    final nameController = TextEditingController(text: product.name);
    final genericController = TextEditingController(
      text: product.genericName ?? '',
    );
    final unitController = TextEditingController(text: product.unit);
    final tpController = TextEditingController(text: product.tpPrice ?? '');
    final mrpController = TextEditingController(text: product.mrpPrice ?? '');
    final formKey = GlobalKey<FormState>();

    try {
      final shouldSave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Edit Product'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Product Name',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Product name is required'
                        : null,
                  ),
                  TextFormField(
                    controller: genericController,
                    decoration: const InputDecoration(
                      labelText: 'Generic Name',
                    ),
                  ),
                  TextFormField(
                    controller: unitController,
                    decoration: const InputDecoration(labelText: 'Unit'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Unit is required'
                        : null,
                  ),
                  TextFormField(
                    controller: tpController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'TP Price'),
                  ),
                  TextFormField(
                    controller: mrpController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'MRP Price'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );

      if (shouldSave != true) return;

      EasyLoading.show(status: 'Updating product...');
      await _service.updateProduct(product.id, {
        'name': nameController.text.trim(),
        'generic_name': genericController.text.trim().isEmpty
            ? null
            : genericController.text.trim(),
        'unit': unitController.text.trim(),
        'tp_price': tpController.text.trim().isEmpty
            ? null
            : tpController.text.trim(),
        'mrp_price': mrpController.text.trim().isEmpty
            ? null
            : mrpController.text.trim(),
      });
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Product updated');
      await _loadAllData();
    } catch (error) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to update product: $error');
    } finally {
      nameController.dispose();
      genericController.dispose();
      unitController.dispose();
      tpController.dispose();
      mrpController.dispose();
    }
  }

  Future<void> _confirmDeleteProduct(ProductMasterModel product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
          'Delete product "${product.name}"? To remove inventory only, use Stock Out instead. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      EasyLoading.show(status: 'Deleting product...');
      await _service.deleteProduct(product.id);
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Product deleted');
      await _loadAllData();
    } catch (error) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to delete product: $error');
    }
  }

  Future<void> _editStock(
    ProductMasterModel product, {
    String initialMovementType = 'ADJUSTMENT',
  }) async {
    if (_isLoadingStocks && initialMovementType != 'IN') {
      await _fetchStockLevels();
    }
    if (!mounted) return;

    BatchStockLevelModel? selectedStock;
    final officeBatches = _officeBatchesForProduct(product.id);
    if (initialMovementType != 'IN') {
      final allProductStocks = _stockLevels
          .where((stock) => stock.product?.id == product.id)
          .toList();
      final productStocks = initialMovementType == 'OUT'
          ? allProductStocks
                .where((stock) => stock.availableQuantity > 0)
                .toList()
          : allProductStocks;
      if (initialMovementType == 'OUT' && productStocks.isEmpty) {
        EasyLoading.showToast('No available stock to remove');
        return;
      }
      if (productStocks.isNotEmpty) {
        selectedStock = productStocks.firstWhere(
          (stock) =>
              stock.warehouse?.isOwnerWarehouse != true && stock.quantity > 0,
          orElse: () => productStocks.firstWhere(
            (stock) => stock.warehouse?.isOwnerWarehouse != true,
            orElse: () => productStocks.first,
          ),
        );
      }
    }

    if (!mounted) return;
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdjustStockScreen(
          initialProduct: product,
          initialStockLevel: selectedStock,
          initialOfficeBatches:
              initialMovementType != 'IN' && officeBatches.isNotEmpty
              ? officeBatches
              : null,
          initialMovementType: initialMovementType,
        ),
      ),
    );
    if (updated == true) {
      await _loadAllData();
    }
  }

  Future<void> _openBatchMovement(
    BatchStockLevelModel stock,
    String movementType,
  ) async {
    if (movementType == 'OUT' && stock.availableQuantity <= 0) {
      EasyLoading.showToast('No available stock to remove');
      return;
    }

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdjustStockScreen(
          initialProduct: stock.product,
          initialStockLevel: stock,
          initialMovementType: movementType,
        ),
      ),
    );
    if (updated == true) await _loadAllData();
  }

  Future<void> _editStockLevel(BatchStockLevelModel stock) async {
    final batchController = TextEditingController(text: stock.batchNumber);
    final quantityController = TextEditingController(
      text: stock.quantity.toString(),
    );
    final mfgDateController = TextEditingController(text: stock.mfgDate ?? '');
    final expiryDateController = TextEditingController(
      text: stock.expiryDate ?? '',
    );
    final rackController = TextEditingController(
      text: stock.rackLocation ?? '',
    );
    final formKey = GlobalKey<FormState>();

    try {
      final action = await showDialog<_BatchEditAction>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Edit Stock Batch'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: batchController,
                    decoration: const InputDecoration(
                      labelText: 'Batch Number',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Batch number is required'
                        : null,
                  ),
                  TextFormField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Physical Quantity',
                      helperText:
                          'Reserved quantity: ${stock.reservedQuantity}',
                    ),
                    validator: (value) {
                      final quantity = int.tryParse(value?.trim() ?? '');
                      if (quantity == null ||
                          quantity < stock.reservedQuantity) {
                        return 'Quantity cannot be less than reserved stock';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: mfgDateController,
                    decoration: const InputDecoration(
                      labelText: 'Manufacturing Date (YYYY-MM-DD)',
                    ),
                    validator: _validateOptionalDate,
                  ),
                  TextFormField(
                    controller: expiryDateController,
                    decoration: const InputDecoration(
                      labelText: 'Expiry Date (YYYY-MM-DD)',
                    ),
                    validator: _validateOptionalDate,
                  ),
                  TextFormField(
                    controller: rackController,
                    decoration: const InputDecoration(
                      labelText: 'Rack Location',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, _BatchEditAction.delete),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete Batch'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, _BatchEditAction.save);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );

      if (action == _BatchEditAction.delete) {
        await _confirmDeleteStockLevel(stock);
        return;
      }
      if (action != _BatchEditAction.save) return;
      EasyLoading.show(status: 'Updating stock batch...');
      await _service.updateStockLevel(stock.id, {
        'batch_number': batchController.text.trim(),
        'quantity': int.parse(quantityController.text.trim()),
        'mfg_date': _optionalDateValue(mfgDateController.text),
        'expiry_date': _optionalDateValue(expiryDateController.text),
        'rack_location': rackController.text.trim(),
        'notes': 'Stock batch details edited from Product & Stock Master',
      });
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Stock batch updated');
      await _loadAllData();
    } catch (error) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to update stock batch: $error');
    } finally {
      batchController.dispose();
      quantityController.dispose();
      mfgDateController.dispose();
      expiryDateController.dispose();
      rackController.dispose();
    }
  }

  String? _validateOptionalDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value.trim()) == null
        ? 'Use YYYY-MM-DD format'
        : null;
  }

  String? _optionalDateValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _confirmDeleteStockLevel(BatchStockLevelModel stock) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Stock Batch'),
        content: Text(
          'Remove batch "${stock.batchNumber}" for ${stock.product?.name ?? 'this product'}? '
          'Any remaining units will be recorded as a stock adjustment before removal.',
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
    if (shouldDelete != true) return;

    try {
      EasyLoading.show(status: 'Removing stock batch...');
      await _service.deleteStockLevel(stock.id);
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Stock batch removed');
      await _loadAllData();
    } catch (error) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to remove stock batch: $error');
    }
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
          IconButton(
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Stock Master & Transfers',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => OfficeStockScreen(
                    onEditStockLevel: _isSuperAdmin ? _editStockLevel : null,
                    onStockMovement: _isSuperAdmin ? _openBatchMovement : null,
                    onDeleteStockLevel: _isSuperAdmin
                        ? _confirmDeleteStockLevel
                        : null,
                  ),
                ),
              );
              _loadAllData();
            },
          ),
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
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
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
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search products or batches...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.blueGrey,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (_searchController.text.trim().isEmpty) ...[
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 2.5,
                    children: [
                      _buildKpiCard(
                        'Total Products',
                        '${_totalProductCount ?? _products.length}',
                        Colors.blue,
                      ),
                      _buildKpiCard(
                        'Active Batches',
                        '${_stockLevels.length}',
                        Colors.teal,
                      ),
                      _buildKpiCard(
                        'Low Stock',
                        '${_lowStockProducts.length}',
                        Colors.orange,
                      ),
                      _buildKpiCard(
                        'Expiring <90d',
                        '${_expiringBatches.length}',
                        Colors.red,
                      ),
                    ],
                  ),
                ],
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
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

  void _showProductBatchBreakdown(ProductMasterModel product) {
    final allBatches = _stockLevels
        .where((stock) => stock.product?.id == product.id)
        .toList();
    final officeBatches = allBatches
        .where((stock) => stock.warehouse?.isOwnerWarehouse != true)
        .toList();
    final officeAvailable = officeBatches.fold(
      0,
      (total, stock) => total + stock.availableQuantity,
    );
    final officePhysical = officeBatches.fold(
      0,
      (total, stock) => total + stock.quantity,
    );
    final officeReserved = officeBatches.fold(
      0,
      (total, stock) => total + stock.reservedQuantity,
    );

    final warehouseGroups = <String, List<BatchStockLevelModel>>{};
    for (final stock in allBatches) {
      final warehouseKey =
          stock.warehouse?.id != null && stock.warehouse!.id > 0
          ? 'w:${stock.warehouse!.id}'
          : 'wn:${stock.warehouse?.name ?? ''}';
      warehouseGroups.putIfAbsent(warehouseKey, () => []).add(stock);
    }
    final warehouseTotals = warehouseGroups.values.toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Office stock: $officePhysical ${product.unit} · '
                'Sellable: $officeAvailable · Reserved: $officeReserved',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF14532D),
                ),
              ),
              const Divider(height: 20),
              if (warehouseTotals.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: Text('No stock found')),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.45,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: warehouseTotals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final group = warehouseTotals[index];
                      final warehouse = group.first.warehouse;
                      final isMain = warehouse?.isOwnerWarehouse == true;
                      final totalPhysical = group.fold(
                        0,
                        (total, item) => total + item.quantity,
                      );
                      final totalReserved = group.fold(
                        0,
                        (total, item) => total + item.reservedQuantity,
                      );
                      final totalAvailable = group.fold(
                        0,
                        (total, item) => total + item.availableQuantity,
                      );
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isMain
                              ? Colors.grey.shade100
                              : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isMain
                                ? Colors.grey.shade300
                                : const Color(0xFF86EFAC),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${warehouse?.name ?? "N/A"}'
                                    '${isMain ? " (Main Stock)" : ""}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Sellable: $totalAvailable · Reserved: $totalReserved',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$totalPhysical ${product.unit}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: isMain
                                    ? Colors.grey.shade700
                                    : const Color(0xFF14532D),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductListTab() {
    if (_isLoadingProducts || (_isLoadingStocks && _stockLevels.isEmpty)) {
      return const Center(child: CircularProgressIndicator());
    }
    final products = _visibleProducts;
    if (products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshProductsAndStocks,
        child: ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: Text('No products found')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refreshProductsAndStocks,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: products.length + (_stockLoadError != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (_stockLoadError != null && index == 0) {
            return Card(
              color: Colors.orange.shade50,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.warning_amber, color: Colors.orange),
                title: const Text(
                  'Some stock batches failed to load. Totals may be incomplete.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                trailing: TextButton(
                  onPressed: _fetchStockLevels,
                  child: const Text('Retry'),
                ),
              ),
            );
          }
          final product = products[index - (_stockLoadError != null ? 1 : 0)];
          final officeStock = _officeStockForProduct(product.id);
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              onTap: () => _showProductBatchBreakdown(product),
              leading: CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).primaryColor.withValues(alpha: 0.1),
                child: Icon(
                  Icons.medication,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              title: Text(
                product.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              subtitle: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 15,
                        color: Color(0xFF14532D),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _isLoadingStocks
                              ? 'Office stock: ...'
                              : 'Office stock: $officeStock ${product.unit}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF14532D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              trailing: _isSuperAdmin
                  ? PopupMenuButton<_ProductAction>(
                      tooltip: 'Product actions',
                      onSelected: (action) async {
                        if (action == _ProductAction.edit) {
                          await _editProduct(product);
                        } else if (action == _ProductAction.stockIn) {
                          await _editStock(product, initialMovementType: 'IN');
                        } else if (action == _ProductAction.editStock) {
                          await _editStock(product);
                        } else if (action == _ProductAction.stockOut) {
                          await _editStock(product, initialMovementType: 'OUT');
                        } else if (action == _ProductAction.delete) {
                          await _confirmDeleteProduct(product);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: _ProductAction.edit,
                          child: Text('Edit'),
                        ),
                        PopupMenuItem(
                          value: _ProductAction.stockIn,
                          child: Text('Stock In'),
                        ),
                        PopupMenuItem(
                          value: _ProductAction.editStock,
                          child: Text('Adjust Stock'),
                        ),
                        PopupMenuItem(
                          value: _ProductAction.stockOut,
                          child: Text('Stock Out'),
                        ),
                        PopupMenuItem(
                          value: _ProductAction.delete,
                          child: Text('Delete Product'),
                        ),
                      ],
                    )
                  : null,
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
    final stockLevels = _visibleStockLevels;
    if (stockLevels.isEmpty) {
      return const Center(child: Text('No batch stocks found'));
    }
    return RefreshIndicator(
      onRefresh: _fetchStockLevels,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: stockLevels.length,
        itemBuilder: (context, index) {
          final stock = stockLevels[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Batch: ${stock.batchNumber}',
                              style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (_isSuperAdmin)
                            PopupMenuButton<String>(
                              tooltip: 'Batch stock actions',
                              onSelected: (action) async {
                                switch (action) {
                                  case 'edit':
                                    await _editStockLevel(stock);
                                    break;
                                  case 'in':
                                    await _openBatchMovement(stock, 'IN');
                                    break;
                                  case 'out':
                                    await _openBatchMovement(stock, 'OUT');
                                    break;
                                  case 'adjust':
                                    await _openBatchMovement(
                                      stock,
                                      'ADJUSTMENT',
                                    );
                                    break;
                                  case 'delete':
                                    await _confirmDeleteStockLevel(stock);
                                    break;
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit Batch'),
                                ),
                                PopupMenuItem(
                                  value: 'in',
                                  child: Text('Stock In'),
                                ),
                                PopupMenuItem(
                                  value: 'out',
                                  child: Text('Stock Out'),
                                ),
                                PopupMenuItem(
                                  value: 'adjust',
                                  child: Text('Adjust Stock'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete Batch'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Warehouse: ${stock.warehouse?.name ?? "N/A"}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 13),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available: ${stock.availableQuantity} ${stock.product?.unit ?? "Pcs"}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Expiry: ${stock.expiryDate ?? "N/A"}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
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
    final products = _visibleLowStockProducts;
    if (products.isEmpty) {
      return const Center(child: Text('No low stock alerts'));
    }
    return RefreshIndicator(
      onRefresh: _fetchLowStock,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final item = products[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.orangeAccent,
                child: Icon(Icons.warning, color: Colors.white),
              ),
              title: Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Current Stock: ${item.totalStock} | Min Required: ${item.minStockLevel} (Deficit: ${item.deficit})',
              ),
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
    final batches = _visibleExpiringBatches;
    if (batches.isEmpty) {
      return const Center(child: Text('No expiring batches found'));
    }
    return RefreshIndicator(
      onRefresh: _fetchExpiring,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: batches.length,
        itemBuilder: (context, index) {
          final batch = batches[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.redAccent,
                child: Icon(Icons.timer_off, color: Colors.white),
              ),
              title: Text(
                batch.product?.name ?? 'Product ${batch.batchNumber}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Batch: ${batch.batchNumber} | Expiry: ${batch.expiryDate ?? "N/A"}\nAvailable: ${batch.availableQuantity}',
              ),
            ),
          );
        },
      ),
    );
  }
}
