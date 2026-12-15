import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../constants/app_colors.dart';
import '../../../../helpers/di.dart';
import '../data/models/product_stock_models.dart';
import '../data/product_stock_service.dart';

class AdjustStockScreen extends StatefulWidget {
  final ProductMasterModel? initialProduct;
  final StockWarehouseModel? initialWarehouse;
  final BatchStockLevelModel? initialStockLevel;
  final List<BatchStockLevelModel>? initialOfficeBatches;
  final String initialMovementType;

  const AdjustStockScreen({
    super.key,
    this.initialProduct,
    this.initialWarehouse,
    this.initialStockLevel,
    this.initialOfficeBatches,
    this.initialMovementType = 'ADJUSTMENT',
  });

  @override
  State<AdjustStockScreen> createState() => _AdjustStockScreenState();
}

class _AdjustStockScreenState extends State<AdjustStockScreen> {
  final _formKey = GlobalKey<FormState>();
  final ProductStockService _service = ProductStockService();

  // Controllers
  final TextEditingController _batchController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _mfgDateController = TextEditingController();
  final TextEditingController _expiryDateController = TextEditingController();
  final TextEditingController _rackController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _productSearchController =
      TextEditingController();

  // Selected State
  ProductMasterModel? _selectedProduct;
  StockWarehouseModel? _selectedWarehouse;
  String _selectedMovementType = 'ADJUSTMENT';

  // Options Map
  final Map<String, Map<String, dynamic>> _movementTypes = {
    'ADJUSTMENT': {
      'label': 'Stock Adjustment',
      'icon': Icons.tune_rounded,
      'color': const Color(0xFF0EA5E9),
      'desc': 'Reconcile physical stock count after audit',
    },
    'IN': {
      'label': 'Stock In (Purchase/Prod)',
      'icon': Icons.add_circle_outline_rounded,
      'color': const Color(0xFF10B981),
      'desc': 'Inflow from production or vendor purchase',
    },
    'OUT': {
      'label': 'Stock Out (Sales/Transfer)',
      'icon': Icons.remove_circle_outline_rounded,
      'color': const Color(0xFFF59E0B),
      'desc': 'Outflow for dispatch or transfer',
    },
    'RETURN': {
      'label': 'Customer / Vendor Return',
      'icon': Icons.assignment_return_rounded,
      'color': const Color(0xFF6366F1),
      'desc': 'Returned inventory write-back',
    },
    'DAMAGE': {
      'label': 'Damage / Expired Write-off',
      'icon': Icons.warning_amber_rounded,
      'color': const Color(0xFFEF4444),
      'desc': 'Write-off broken or expired stock',
    },
  };

  List<ProductMasterModel> _products = [];
  List<StockWarehouseModel> _warehouses = [];
  bool _isLoadingInitial = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedProduct =
        widget.initialStockLevel?.product ?? widget.initialProduct;
    _selectedWarehouse =
        widget.initialStockLevel?.warehouse ?? widget.initialWarehouse;
    _selectedMovementType = widget.initialMovementType;
    _batchController.text = widget.initialStockLevel?.batchNumber ?? '';
    _mfgDateController.text = widget.initialStockLevel?.mfgDate ?? '';
    _expiryDateController.text = widget.initialStockLevel?.expiryDate ?? '';
    _rackController.text = widget.initialStockLevel?.rackLocation ?? '';
    _prefillQuantityForMovementType(widget.initialMovementType);
    _loadInitialData();
  }

  void _prefillQuantityForMovementType(String movementType) {
    final officeBatches = widget.initialOfficeBatches;
    if (officeBatches != null && officeBatches.isNotEmpty) {
      if (movementType == 'OUT') {
        final totalAvail = officeBatches.fold<int>(
          0,
          (sum, b) => sum + b.availableQuantity,
        );
        _quantityController.text = totalAvail.toString();
        return;
      }
      if (movementType == 'ADJUSTMENT') {
        final totalQty = officeBatches.fold<int>(
          0,
          (sum, b) => sum + b.quantity,
        );
        _quantityController.text = totalQty.toString();
        return;
      }
    }

    final stock = widget.initialStockLevel;
    if (stock == null) {
      _quantityController.clear();
    } else if (movementType == 'OUT') {
      _quantityController.text = stock.availableQuantity.toString();
    } else if (movementType == 'ADJUSTMENT') {
      _quantityController.text = stock.quantity.toString();
    } else {
      _quantityController.clear();
    }
  }

  @override
  void dispose() {
    _batchController.dispose();
    _quantityController.dispose();
    _mfgDateController.dispose();
    _expiryDateController.dispose();
    _rackController.dispose();
    _refController.dispose();
    _notesController.dispose();
    _productSearchController.dispose();
    super.dispose();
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

  Future<void> _loadInitialData() async {
    if (!_isSuperAdmin) {
      EasyLoading.showError('Access Denied: Super Admin only');
      if (mounted) Navigator.pop(context);
      return;
    }

    setState(() => _isLoadingInitial = true);
    try {
      final productsFuture = _service.getProducts(pageSize: 100);
      final warehousesFuture = _service.getWarehouses();

      final results = await Future.wait([productsFuture, warehousesFuture]);

      setState(() {
        _products = results[0] as List<ProductMasterModel>;
        _warehouses = results[1] as List<StockWarehouseModel>;

        final selectedWarehouseId = _selectedWarehouse?.id;
        if (selectedWarehouseId != null) {
          _selectedWarehouse = null;
          for (final warehouse in _warehouses) {
            if (warehouse.id == selectedWarehouseId) {
              _selectedWarehouse = warehouse;
              break;
            }
          }
        }
        // Set default warehouse if available
        if (_selectedWarehouse == null && _warehouses.isNotEmpty) {
          _selectedWarehouse = _warehouses.first;
        }
        // Set default product if available
        if (_selectedProduct == null && _products.isNotEmpty) {
          _selectedProduct = _products.first;
        }

        _isLoadingInitial = false;
      });
    } catch (e) {
      setState(() => _isLoadingInitial = false);
      EasyLoading.showError('Failed to load products and warehouses');
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final initialDate =
        DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selectedDate != null) {
      controller.text =
          '${selectedDate.year.toString().padLeft(4, '0')}-'
          '${selectedDate.month.toString().padLeft(2, '0')}-'
          '${selectedDate.day.toString().padLeft(2, '0')}';
    }
  }

  void _showCreateProductDialog({VoidCallback? onSuccess}) {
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
                  Icon(Icons.add_box_rounded, color: AppColors.primary),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(dialogCtx);
                    EasyLoading.show(status: 'Creating product...');
                    try {
                      final int catId = selectedCategory?.id ?? 1;
                      final newProduct = await _service.createProduct({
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
                      setState(() {
                        _products.insert(0, newProduct);
                        _selectedProduct = newProduct;
                      });
                      if (onSuccess != null) onSuccess();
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

  void _showProductSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            String query = _productSearchController.text.toLowerCase();
            final filtered = _products.where((p) {
              final nameMatch = p.name.toLowerCase().contains(query);
              final genMatch = (p.genericName ?? '').toLowerCase().contains(
                query,
              );
              final codeMatch = (p.uniqueId ?? '').toLowerCase().contains(
                query,
              );
              return nameMatch || genMatch || codeMatch;
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Product',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_isSuperAdmin)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showCreateProductDialog();
                          },
                          icon: const Icon(
                            Icons.add_circle_outline,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: const Text(
                            'New Product',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _productSearchController,
                    decoration: InputDecoration(
                      hintText: 'Search product name, generic, code...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.primary,
                      ),
                      suffixIcon: _productSearchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _productSearchController.clear();
                                setSheetState(() {});
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('No products found'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final isSelected =
                                  _selectedProduct?.id == item.id;
                              final stockColor = item.totalStock > 0
                                  ? const Color(0xFF168A68)
                                  : const Color(0xFFD97706);
                              return Material(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.06)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    setState(() {
                                      _selectedProduct = item;
                                    });
                                    Navigator.pop(context);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              color: const Color(0xFF25313C),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: stockColor.withValues(
                                              alpha: 0.10,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            '${item.totalStock} ${item.unit}',
                                            style: TextStyle(
                                              color: stockColor,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.check_circle,
                                            color: AppColors.primary,
                                            size: 18,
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
            );
          },
        );
      },
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProduct == null) {
      EasyLoading.showToast('Please select a Product');
      return;
    }
    if (_selectedWarehouse == null) {
      EasyLoading.showToast('Please select a Warehouse');
      return;
    }

    setState(() => _isSubmitting = true);
    EasyLoading.show(status: 'Saving stock movement...');

    try {
      final int qty = int.parse(_quantityController.text.trim());

      if (_selectedMovementType == 'ADJUSTMENT') {
        final officeBatches = widget.initialOfficeBatches;
        final initialProductId =
            widget.initialStockLevel?.product?.id ?? widget.initialProduct?.id;
        final matchesInitialOfficeTarget =
            officeBatches != null &&
            officeBatches.length > 1 &&
            _selectedProduct?.id == initialProductId &&
            _selectedWarehouse?.id == widget.initialStockLevel?.warehouse?.id &&
            _batchController.text.trim() ==
                (widget.initialStockLevel?.batchNumber ?? '');

        if (matchesInitialOfficeTarget) {
          final response = await _submitMultiBatchOfficeAdjustment(
            officeBatches: officeBatches,
            targetTotalQuantity: qty,
          );
          EasyLoading.dismiss();
          EasyLoading.showSuccess(
            response['message'] ?? 'Stock adjusted successfully!',
          );
        } else {
          final body = {
            'product_id': _selectedProduct!.id,
            'warehouse_id': _selectedWarehouse!.id,
            'batch_number': _batchController.text.trim(),
            'new_quantity': qty,
            'reference_no': _refController.text.trim(),
            'notes': _notesController.text.trim(),
          };

          final response = await _service.submitAdjustment(body);
          EasyLoading.dismiss();
          EasyLoading.showSuccess(
            response['message'] ?? 'Stock adjusted successfully!',
          );
        }
      } else {
        final body = {
          'product_id': _selectedProduct!.id,
          'warehouse_id': _selectedWarehouse!.id,
          'batch_number': _batchController.text.trim(),
          'movement_type': _selectedMovementType,
          'quantity': qty,
          'mfg_date': _mfgDateController.text.trim().isEmpty
              ? null
              : _mfgDateController.text.trim(),
          'expiry_date': _expiryDateController.text.trim().isEmpty
              ? null
              : _expiryDateController.text.trim(),
          'rack_location': _rackController.text.trim(),
          'reference_no': _refController.text.trim(),
          'notes': _notesController.text.trim(),
        };

        final response = await _service.submitRecordMovement(body);
        EasyLoading.dismiss();
        EasyLoading.showSuccess(
          response['message'] ?? 'Stock movement recorded successfully!',
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError(_submissionErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<Map<String, dynamic>> _submitMultiBatchOfficeAdjustment({
    required List<BatchStockLevelModel> officeBatches,
    required int targetTotalQuantity,
  }) async {
    final targetStock = widget.initialStockLevel!;
    final otherBatches = officeBatches
        .where(
          (b) => targetStock.id > 0
              ? b.id != targetStock.id
              : (b.batchNumber != targetStock.batchNumber ||
                    b.warehouse?.id != targetStock.warehouse?.id),
        )
        .toList();
    final otherTotal = otherBatches.fold<int>(0, (sum, b) => sum + b.quantity);

    if (targetTotalQuantity >= otherTotal) {
      return _service.submitAdjustment({
        'product_id': _selectedProduct!.id,
        'warehouse_id': _selectedWarehouse!.id,
        'batch_number': _batchController.text.trim(),
        'new_quantity': targetTotalQuantity - otherTotal,
        'reference_no': _refController.text.trim(),
        'notes': _notesController.text.trim(),
      });
    }

    var lastResponse = await _service.submitAdjustment({
      'product_id': _selectedProduct!.id,
      'warehouse_id': _selectedWarehouse!.id,
      'batch_number': _batchController.text.trim(),
      'new_quantity': 0,
      'reference_no': _refController.text.trim(),
      'notes': _notesController.text.trim(),
    });

    var remainingToKeep = targetTotalQuantity;
    for (final batch in otherBatches) {
      final newBatchQty = remainingToKeep >= batch.quantity
          ? batch.quantity
          : remainingToKeep;
      remainingToKeep -= newBatchQty;
      if (newBatchQty != batch.quantity) {
        lastResponse = await _service.submitAdjustment({
          'product_id': _selectedProduct!.id,
          'warehouse_id': batch.warehouse?.id ?? _selectedWarehouse!.id,
          'batch_number': batch.batchNumber,
          'new_quantity': newBatchQty,
          'reference_no': _refController.text.trim(),
          'notes': _notesController.text.trim(),
        });
      }
    }
    return lastResponse;
  }

  String _submissionErrorMessage(Object error) {
    if (error is DioException) {
      final responseData = error.response?.data;
      if (responseData is Map) {
        final message =
            responseData['detail'] ??
            responseData['message'] ??
            responseData['error'];
        if (message != null) return message.toString();
        return responseData.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .join('\n');
      }
      if (responseData != null) return responseData.toString();

      final statusCode = error.response?.statusCode;
      return error.message ??
          'Request failed${statusCode == null ? '' : ' (HTTP $statusCode)'}.';
    }

    return error.toString().replaceAll('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Adjust Stock / Record Movement',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey[200], height: 1.0),
        ),
      ),
      body: _isLoadingInitial
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Banner Card
                    _buildBannerCard(),
                    const SizedBox(height: 20),

                    // Movement Type Selector
                    const Text(
                      'Select Movement Type *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildMovementTypeSelector(),
                    const SizedBox(height: 20),

                    // Form Container Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Selection Field
                          const Text(
                            'Product *',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: _showProductSearchSheet,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.medication_liquid_rounded,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _selectedProduct != null
                                          ? '${_selectedProduct!.name} (${_selectedProduct!.unit})'
                                          : 'Tap to select product...',
                                      style: TextStyle(
                                        color: _selectedProduct != null
                                            ? AppColors.textDark
                                            : Colors.grey[500],
                                        fontWeight: _selectedProduct != null
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Warehouse Dropdown
                          const Text(
                            'Target Warehouse *',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<StockWarehouseModel>(
                            initialValue: _selectedWarehouse,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(
                                Icons.warehouse_rounded,
                                color: AppColors.primary,
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            items: _warehouses
                                .map(
                                  (w) => DropdownMenuItem(
                                    value: w,
                                    child: Text(
                                      w.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _selectedWarehouse = val),
                            validator: (val) =>
                                val == null ? 'Warehouse is required' : null,
                          ),
                          const SizedBox(height: 16),

                          // Batch Number Input
                          const Text(
                            'Batch Number *',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _batchController,
                            decoration: InputDecoration(
                              hintText: 'e.g. BATCH-2026-001',
                              prefixIcon: const Icon(
                                Icons.qr_code_2_rounded,
                                color: AppColors.primary,
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                ? 'Batch number is required'
                                : null,
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _mfgDateController,
                            readOnly: true,
                            onTap: () => _pickDate(_mfgDateController),
                            decoration: InputDecoration(
                              labelText:
                                  'Manufacturing Date${_selectedMovementType == 'IN' ? ' *' : ''}',
                              hintText: 'Select manufacturing date',
                              prefixIcon: const Icon(
                                Icons.calendar_today_rounded,
                                color: AppColors.primary,
                              ),
                              suffixIcon: IconButton(
                                tooltip: 'Clear date',
                                onPressed: () =>
                                    setState(_mfgDateController.clear),
                                icon: const Icon(Icons.clear),
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (_selectedMovementType == 'IN' &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Manufacturing date is required for stock in';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _expiryDateController,
                            readOnly: true,
                            onTap: () => _pickDate(_expiryDateController),
                            decoration: InputDecoration(
                              labelText:
                                  'Expiry Date${_selectedMovementType == 'IN' ? ' *' : ''}',
                              hintText: 'Select expiry date',
                              prefixIcon: const Icon(
                                Icons.event_busy_rounded,
                                color: AppColors.primary,
                              ),
                              suffixIcon: IconButton(
                                tooltip: 'Clear date',
                                onPressed: () =>
                                    setState(_expiryDateController.clear),
                                icon: const Icon(Icons.clear),
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (_selectedMovementType == 'IN' &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Expiry date is required for stock in';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _rackController,
                            decoration: const InputDecoration(
                              labelText: 'Rack / Bin Location',
                              prefixIcon: Icon(
                                Icons.location_on_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Quantity Input
                          Text(
                            _selectedMovementType == 'ADJUSTMENT'
                                ? 'Counted Physical Quantity *'
                                : 'Movement Quantity *',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _quantityController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: _selectedMovementType == 'ADJUSTMENT'
                                  ? 'Enter audited physical count (e.g. 150)'
                                  : 'Enter quantity changed (e.g. 10)',
                              prefixIcon: const Icon(
                                Icons.onetwothree_rounded,
                                color: AppColors.primary,
                              ),
                              helperText: _selectedMovementType == 'ADJUSTMENT'
                                  ? 'System will automatically calculate stock variance & financial impact'
                                  : 'Positive number representing the stock delta',
                              helperMaxLines: 2,
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Quantity is required';
                              }
                              final parsed = int.tryParse(val.trim());
                              if (parsed == null ||
                                  parsed < 0 ||
                                  (_selectedMovementType != 'ADJUSTMENT' &&
                                      parsed == 0)) {
                                return _selectedMovementType == 'ADJUSTMENT'
                                    ? 'Must be a valid non-negative integer'
                                    : 'Quantity must be greater than zero';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Reference No Input
                          const Text(
                            'Reference / Document No',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _refController,
                            decoration: InputDecoration(
                              hintText: 'e.g. AUDIT-2026-001 / BILL-992',
                              prefixIcon: const Icon(
                                Icons.receipt_long_rounded,
                                color: AppColors.primary,
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Notes Input
                          const Text(
                            'Notes / Remarks',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _notesController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText:
                                  'Provide context, damage reason, or physical audit comments...',
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 40),
                                child: Icon(
                                  Icons.notes_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Submit Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _selectedMovementType == 'ADJUSTMENT'
                                        ? Icons.check_circle_rounded
                                        : Icons.save_rounded,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _selectedMovementType == 'ADJUSTMENT'
                                        ? 'Save Physical Stock Adjustment'
                                        : 'Record Stock Movement',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBannerCard() {
    final typeInfo = _movementTypes[_selectedMovementType]!;
    final Color cardColor = typeInfo['color'] as Color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cardColor.withValues(alpha: 0.12),
            cardColor.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cardColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              typeInfo['icon'] as IconData,
              color: cardColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeInfo['label'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: cardColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  typeInfo['desc'] as String,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovementTypeSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _movementTypes.entries.map((entry) {
          final key = entry.key;
          final value = entry.value;
          final isSelected = _selectedMovementType == key;
          final color = value['color'] as Color;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              selected: isSelected,
              showCheckmark: false,
              avatar: Icon(
                value['icon'] as IconData,
                size: 18,
                color: isSelected ? Colors.white : color,
              ),
              label: Text(
                key == 'ADJUSTMENT' ? 'Adjustment' : key,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textDark,
                  fontSize: 13,
                ),
              ),
              selectedColor: color,
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: isSelected ? color : Colors.grey[300]!),
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedMovementType = key;
                    _prefillQuantityForMovementType(key);
                  });
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
