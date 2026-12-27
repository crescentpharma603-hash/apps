import 'dart:async';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../constants/app_colors.dart';
import '../../../../helpers/toast.dart';
import 'model/pos_models.dart';
// ✅ ADD THIS EXPLICIT IMPORT with alias to avoid conflict
import '../../booking/presentation/model/order_model.dart' as api_models;
import '../../orders/presentation/my_orders_screen.dart';
import '../data/pos_invoice_pdf_service.dart';

extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

class _PosCartItem {
  final ProductModel product;
  final WarehouseModel warehouse;
  final String batchNumber;
  final String priceType; // ✅ NEW
  int quantity;
  double discountPercentage; // Item-level discount (0-100)

  _PosCartItem({
    required this.product,
    required this.warehouse,
    required this.batchNumber,
    required this.priceType, // ✅ NEW
    this.quantity = 1,
    this.discountPercentage = 0.0,
  });

  // ✅ UPDATED: Get price based on price type
  double get unitPrice {
    if (priceType == 'TP') {
      return double.tryParse(product.tpPrice ?? '0.0') ?? 0.0;
    } else if (priceType == 'MRP') {
      return double.tryParse(product.mrpPrice ?? '0.0') ?? 0.0;
    }
    return double.tryParse(product.sellingPrice ?? '0.0') ?? 0.0;
  }

  double get vatPercentage =>
      double.tryParse(product.vatPercentage ?? '0.0') ?? 0.0;

  double get grossAmount => unitPrice * quantity;
  double get itemDiscountAmount => grossAmount * (discountPercentage / 100);
  double get amountAfterDiscount => grossAmount - itemDiscountAmount;
  double get vatAmount => amountAfterDiscount * (vatPercentage / 100);
  double get netAmount => amountAfterDiscount + vatAmount;
  double get totalPrice => netAmount;

  Map<String, dynamic> toJson() {
    final normalizedBatch = batchNumber.trim();
    return {
      "productId": product.id,
      "product": product.id,
      "warehouseId": warehouse.id,
      "warehouse": warehouse.id,
      "batchNumber": normalizedBatch,
      "batch_number": normalizedBatch,
      "quantity": quantity,
      "unitPrice": unitPrice.toStringAsFixed(2),
      "unit_price": unitPrice.toStringAsFixed(2),
      "vatPercentage": vatPercentage.toStringAsFixed(2),
      "vat_percentage": vatPercentage.toStringAsFixed(2),
      "discountPercentage": discountPercentage.toStringAsFixed(2),
      "discount_percentage": discountPercentage.toStringAsFixed(2),
      "priceType": priceType,
      "price_type": priceType,
    };
  }
}

class PosDraft {
  final String id;
  final CustomerModel? customer;
  final List<_PosCartItem> items;
  final double totalAmount;
  final DateTime date;

  PosDraft({
    required this.id,
    this.customer,
    required this.items,
    required this.totalAmount,
    required this.date,
  });
}

class PosScreen extends StatefulWidget {
  final Map<String, dynamic>? resumeDraft;

  const PosScreen({super.key, this.resumeDraft});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  CustomerModel? _selectedCustomer;
  WarehouseModel? _selectedWarehouse;
  String _paymentMethod = 'CASH';
  ProductModel? _selectedProduct;
  String _discountType = 'percentage';
  double _discountValue = 0.0;

  final List<_PosCartItem> _cartItems = [];
  final List<PosDraft> _drafts = [];

  // ✅ NEW: Stock and price type variables (ADD THESE HERE)
  List<StockLevelModel> _availableStock = [];
  StockLevelModel? _selectedStock;
  bool _hasOnlyGodownStock = false;
  String _priceType = 'TP'; // TP or MRP
  bool _isLoadingStock = false;
  StreamSubscription? _stockSubscription;

  final _customerSearchController = TextEditingController();
  final _productSearchController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _batchController = TextEditingController();
  final _discountValueController = TextEditingController(text: '0');

  Timer? _debounce;
  Timer? _customerDebounce;
  bool _showCustomerResults = false;
  bool _showProductResults = false;

  // ... rest of the code

  @override
  void dispose() {
    _debounce?.cancel();
    _customerDebounce?.cancel();
    _stockSubscription?.cancel(); // ✅ ADD THIS
    _customerSearchController.dispose();
    _productSearchController.dispose();
    _qtyController.dispose();
    _batchController.dispose();
    _discountValueController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    print('🔵 POS Screen initState');
    print('🔵 resumeDraft: ${widget.resumeDraft}');

    getWarehousesRx.fetchWarehouses();
    // Show cached customers immediately and refresh in background if needed.
    if (getCustomersRx.hasCache) {
      getCustomersRx.showCached();
    } else {
      getCustomersRx.fetchCustomers().catchError((_) {});
    }

    // Resume draft if provided
    if (widget.resumeDraft != null) {
      print('🔵 Scheduling _loadDraftData...');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        print('🔵 Calling _loadDraftData...');
        _loadDraftData(widget.resumeDraft!);
      });
    }
  }

  void _loadDraftData(Map<String, dynamic> draftData) async {
    print('🟢 _loadDraftData called');

    try {
      EasyLoading.show(status: 'Loading draft...');

      // ✅ STEP 1: Wait for warehouses
      if (_selectedWarehouse == null) {
        final warehouses = getWarehousesRx.getWarehousesData.valueOrNull ?? [];
        if (warehouses.isEmpty) {
          await getWarehousesRx.fetchWarehouses();
          await Future.delayed(const Duration(milliseconds: 500));
        }
        final updatedWarehouses =
            getWarehousesRx.getWarehousesData.valueOrNull ?? [];
        _selectedWarehouse = updatedWarehouses.firstWhereOrNull(
          (w) => w.id != null && !w.isOwnerWarehouse,
        );
      }

      // ✅ STEP 2: Load customer (handle BOTH Map and OrderCustomer object)
      final customerData = draftData['customer'];
      if (customerData != null) {
        if (customerData is api_models.OrderCustomer) {
          // Already an OrderCustomer object - convert to CustomerModel
          _selectedCustomer = CustomerModel(
            id: customerData.id,
            name: customerData.name,
          );
          _customerSearchController.text = customerData.name ?? '';
        } else if (customerData is Map) {
          // It's a raw map
          _selectedCustomer = CustomerModel(
            id: customerData['id'],
            customerCode: customerData['customerCode'],
            name: customerData['name'],
            proprietorName: customerData['proprietorName'],
            phone: customerData['phone'],
            address: customerData['address'],
            customerType: customerData['customerType'],
          );
          _customerSearchController.text = customerData['name'] ?? '';
        }
      }

      // ✅ STEP 3: Load payment method
      _paymentMethod = draftData['paymentMethod'] ?? 'CASH';

      // ✅ STEP 4: Load discount
      final discountType = draftData['discountType'] ?? 'percentage';
      final discountValue = discountType == 'flat'
          ? double.tryParse(draftData['discountFlat']?.toString() ?? '0') ?? 0.0
          : double.tryParse(
                  draftData['discountPercentage']?.toString() ?? '0',
                ) ??
                0.0;

      setState(() {
        _discountType = discountType;
        _discountValue = discountValue;
        _discountValueController.text = discountValue.toString();
      });

      // ✅ STEP 5: Load all products
      await getProductsRx.fetchProducts();
      await Future.delayed(const Duration(milliseconds: 500));
      final allProducts = getProductsRx.getProductsData.valueOrNull ?? [];

      // ✅ STEP 6: Load cart items (handle BOTH Map and OrderItem object)
      final items = draftData['items'] as List?;
      if (items != null && items.isNotEmpty && _selectedWarehouse != null) {
        _cartItems.clear();

        for (var item in items) {
          int? productId;
          String batchNumber = '';
          int quantity = 1;
          double itemDiscount = 0.0;

          if (item is api_models.OrderItem) {
            // ✅ It's an OrderItem object - extract fields directly
            productId = item.product?.id ?? item.productId;
            batchNumber = item.batchNumber ?? '';
            quantity = item.quantity ?? 1;
            itemDiscount =
                double.tryParse(item.discountPercentage ?? '0') ?? 0.0;
          } else if (item is Map) {
            // It's a raw map
            if (item['product'] != null && item['product'] is Map) {
              productId = item['product']['id'];
            } else {
              productId = item['productId'] is int
                  ? item['productId']
                  : int.tryParse(item['productId'].toString());
            }
            batchNumber = item['batchNumber']?.toString() ?? '';
            quantity = item['quantity'] is int
                ? item['quantity']
                : int.tryParse(item['quantity'].toString()) ?? 1;
            itemDiscount =
                double.tryParse(
                  item['discountPercentage']?.toString() ?? '0',
                ) ??
                0.0;
          }

          if (productId == null) continue;

          // Find product in loaded list
          final product = allProducts.firstWhere(
            (p) => p.id == productId,
            orElse: () => ProductModel(),
          );
          if (product.id != null) {
            // ✅ Extract price type from draft item
            String priceType = 'TP'; // Default
            if (item is api_models.OrderItem) {
              priceType = (item as dynamic).priceType ?? 'TP';
            } else if (item is Map) {
              priceType = item['priceType']?.toString() ?? 'TP';
            }

            _cartItems.add(
              _PosCartItem(
                product: product,
                warehouse: _selectedWarehouse!,
                batchNumber: batchNumber,
                priceType: priceType, // ✅ ADD THIS
                quantity: quantity,
                discountPercentage: itemDiscount,
              ),
            );
          }
        }
      }

      setState(() {});
      EasyLoading.dismiss();

      if (_cartItems.isNotEmpty) {
        AppToast.success('Draft loaded: ${_cartItems.length} items');
      } else {
        AppToast.info(
          'Draft loaded (customer: ${_selectedCustomer?.name ?? "none"})',
        );
      }
    } catch (e) {
      print('🔴 Error in _loadDraftData: $e');
      EasyLoading.dismiss();
      AppToast.error('Failed to load draft: $e');
    }
  }

  void _editItemDiscount(int index) {
    final item = _cartItems[index];
    final controller = TextEditingController(
      text: item.discountPercentage.toStringAsFixed(2),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              'Edit Discount',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 8),

            // Product info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.product.name ?? 'Product',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Qty: ${item.quantity} × ৳${item.unitPrice.toStringAsFixed(2)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Discount input
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Discount Percentage (%)',
                hintText: 'e.g. 10',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.percent),
                helperText: 'Enter value between 0 and 100',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),

            // Preview
            Builder(
              builder: (context) {
                final discountValue = double.tryParse(controller.text) ?? 0.0;
                final discountAmount = item.grossAmount * (discountValue / 100);
                final finalAmount = item.grossAmount - discountAmount;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      _previewRow(
                        'Original:',
                        '৳${item.grossAmount.toStringAsFixed(2)}',
                      ),
                      _previewRow(
                        'Discount:',
                        '-৳${discountAmount.toStringAsFixed(2)}',
                        color: AppColors.error,
                      ),
                      const Divider(),
                      _previewRow(
                        'Final:',
                        '৳${finalAmount.toStringAsFixed(2)}',
                        bold: true,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final newDiscount =
                          double.tryParse(controller.text) ?? 0.0;
                      if (newDiscount < 0 || newDiscount > 100) {
                        AppToast.error('Discount must be between 0 and 100');
                        return;
                      }
                      setState(() {
                        item.discountPercentage = newDiscount;
                      });
                      Navigator.pop(ctx);
                      AppToast.success('Discount updated');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                    ),
                    child: const Text(
                      'Apply',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewRow(
    String label,
    String value, {
    Color? color,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── Search Helpers ─────────────────────

  void _openCustomerList() {
    if (_selectedCustomer != null) return;
    setState(() => _showCustomerResults = true);
    final query = _customerSearchController.text.trim();
    if (query.isEmpty) {
      if (getCustomersRx.hasCache) {
        getCustomersRx.showCached();
      } else {
        getCustomersRx.fetchCustomers().catchError((_) {});
      }
    } else {
      getCustomersRx.filterCached(query);
    }
  }

  void _searchCustomers(String query) {
    final trimmed = query.trim();
    setState(() {
      _selectedCustomer = null;
      _showCustomerResults = true;
    });
    _customerDebounce?.cancel();

    if (trimmed.isEmpty) {
      if (getCustomersRx.hasCache) {
        getCustomersRx.showCached();
      } else {
        getCustomersRx.fetchCustomers().catchError((_) {});
      }
      return;
    }

    getCustomersRx.filterCached(trimmed);
    _customerDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      getCustomersRx.fetchCustomers(searchQuery: trimmed).catchError((_) {});
    });
  }

  void _searchProducts(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        getProductsRx.fetchProducts(searchQuery: query);
        setState(() => _showProductResults = true);
      }
    });
  }

  // ───────────────────── Selection Helpers ─────────────────────

  void _selectCustomer(CustomerModel customer) {
    setState(() {
      _selectedCustomer = customer;
      _customerSearchController.text = customer.name ?? '';
      _showCustomerResults = false;
    });
  }

  Future<void> _showAddCustomerDialog() async {
    final CustomerModel? newCustomer = await showDialog<CustomerModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AddCustomerDialog(),
    );

    if (newCustomer != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _selectCustomer(newCustomer);
          ToastUtil.showShortToast(
            'User "${newCustomer.name}" added successfully!',
          );
          getCustomersRx.fetchCustomers(forceRefresh: true).catchError((_) {});
        }
      });
    }
  }

  void _selectProduct(ProductModel product) async {
    setState(() {
      _selectedProduct = product;
      _productSearchController.text = product.name ?? '';
      _showProductResults = false;
      _selectedStock = null;
      _availableStock = [];
      _hasOnlyGodownStock = false;
      _isLoadingStock = true;
    });

    // ✅ Fetch stock levels for this product
    await _stockSubscription?.cancel();
    await getStockLevelsRx.fetchStockLevels(productId: product.id);

    _stockSubscription = getStockLevelsRx.getStockLevels.listen(
      (stockLevels) {
        if (mounted) {
          setState(() {
            // Customer orders can only be fulfilled from Office Sales Warehouses.
            final officeStocks = stockLevels
                .where((s) => s.warehouse?.isOwnerWarehouse != true)
                .toList();
            final hasGodownStock = stockLevels.any(
              (s) =>
                  s.warehouse?.isOwnerWarehouse == true &&
                  (s.availableQuantity ?? 0) > 0,
            );
            _availableStock = officeStocks;
            _hasOnlyGodownStock =
                officeStocks.every((s) => (s.availableQuantity ?? 0) <= 0) &&
                    hasGodownStock;
            _isLoadingStock = false;

            // Auto-select first Office Sales Warehouse stock with available quantity
            if (_availableStock.isNotEmpty) {
              _selectedStock = _availableStock.firstWhereOrNull(
                    (s) => (s.availableQuantity ?? 0) > 0,
                  ) ??
                  _availableStock.first;
              _batchController.text = _selectedStock?.batchNumber ?? '';
              _selectedWarehouse = _selectedStock?.warehouse;
            } else {
              _selectedStock = null;
              _batchController.clear();
              _selectedWarehouse = null;
            }
          });
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() {
            _isLoadingStock = false;
            _availableStock = [];
            _hasOnlyGodownStock = false;
          });
        }
      },
    );
  }

  // ───────────────────── Cart Helpers ─────────────────────

  void _addToCart() {
    if (_selectedProduct == null) {
      AppToast.error('Please select a product');
      return;
    }

    if (_selectedStock == null) {
      AppToast.error('No stock available for this product');
      return;
    }

    // ✅ PARSE QUANTITY FIRST (before using it)
    final quantity = int.tryParse(_qtyController.text);
    if (quantity == null || quantity <= 0) {
      AppToast.error('Please enter a valid quantity');
      return;
    }

    // ✅ NOW validate against available stock
    final availableQty = _selectedStock!.availableQuantity ?? 0;
    if (quantity > availableQty) {
      AppToast.error('Only $availableQty units available in stock');
      return;
    }

    final stockWarehouse = _selectedStock!.warehouse;
    final currentWarehouse =
        _selectedWarehouse?.isOwnerWarehouse == true ? null : _selectedWarehouse;
    final resolvedWarehouse =
        (stockWarehouse != null && !stockWarehouse.isOwnerWarehouse
            ? stockWarehouse
            : null) ??
        currentWarehouse ??
        getWarehousesRx.getWarehousesData.valueOrNull?.firstWhereOrNull(
          (w) => w.id != null && !w.isOwnerWarehouse,
        );
    if (resolvedWarehouse?.id == null) {
      AppToast.error(
        'Customer orders must be fulfilled from an Office Sales Warehouse',
      );
      return;
    }

    setState(() {
      _cartItems.add(
        _PosCartItem(
          product: _selectedProduct!,
          warehouse: resolvedWarehouse!,
          batchNumber: _selectedStock!.batchNumber ?? '',
          priceType: _priceType,
          quantity: quantity,
          discountPercentage: 0.0,
        ),
      );
      _selectedProduct = null;
      _selectedStock = null;
      _availableStock = [];
      _hasOnlyGodownStock = false;
      _productSearchController.clear();
      _qtyController.text = '1';
      _batchController.clear();
      _showProductResults = false;
    });

    AppToast.success(
      'Added to cart ($_priceType: ৳${_cartItems.last.unitPrice.toStringAsFixed(2)})',
    );
  }

  void _removeFromCart(int index) {
    setState(() => _cartItems.removeAt(index));
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
      _selectedCustomer = null;
      _customerSearchController.clear();
      _selectedProduct = null;
      _productSearchController.clear();
      _qtyController.text = '1'; // ✅ Already correct
      _batchController.clear();
      _paymentMethod = 'CASH';
      _discountType = 'percentage';
      _discountValue = 0.0;
      _discountValueController.text = '0';
      _selectedWarehouse = null; // ✅ ADD: Also clear warehouse
      _showCustomerResults = false;
      _showProductResults = false;
    });
  }

  void _saveDraft() async {
    if (_cartItems.isEmpty) return;
    if (_selectedCustomer == null) {
      AppToast.error('Please select a customer before saving draft');
      return;
    }

    EasyLoading.show(status: 'Saving draft...');

    try {
      final data = {
        "as_draft": true, // ✅ KEY CHANGE: Use proper flag
        "customer_id": _selectedCustomer!.id,
        "payment_method": _paymentMethod,
        "discount_percentage": _orderDiscountPercentage,
        "discount_flat": _discountType == 'flat'
            ? _discountValue.toStringAsFixed(2)
            : "0.00",
        "notes": "Draft saved from POS - ${_cartItems.length} items",
        "items": _cartItems.map((e) => e.toJson()).toList(),
      };

      await postOrderRx.createOrder(data);

      AppToast.success('Draft saved successfully!');
      _clearCart();
    } catch (e) {
      AppToast.error('Failed to save draft: ${_extractErrorMessage(e)}');
    } finally {
      EasyLoading.dismiss();
    }
  }
  // ───────────────────── API: Generate Invoice ─────────────────────

  Future<void> _generateInvoice() async {
    if (_selectedCustomer == null) {
      AppToast.error('Please select a customer');
      return;
    }
    if (_cartItems.isEmpty) {
      AppToast.error('Please add products to the cart');
      return;
    }

    if (_orderDiscountAmount > _subtotalAfterItemDiscount) {
      AppToast.error('Order discount cannot exceed subtotal');
      return;
    }

    EasyLoading.show(status: 'Creating Invoice...');

    final data = {
      "as_draft": false, // ✅ KEY: Submit as final invoice (not draft)
      "customer_id": _selectedCustomer!.id,
      "payment_method": _paymentMethod,
      "discount_percentage": _orderDiscountPercentage,
      "discount_flat": _discountType == 'flat'
          ? _discountValue.toStringAsFixed(2)
          : "0.00",
      "notes": "Field visit invoice",
      "items": _cartItems.map((e) => e.toJson()).toList(),
    };

    try {
      final order = await postOrderRx.createOrder(data);
      EasyLoading.dismiss();

      if (order == null) {
        AppToast.error('Failed to create invoice');
        return;
      }

      AppToast.success(
        '✅ Invoice ${order.orderNumber} submitted for approval!',
      );
      getOrdersCountRx.fetchCount().catchError((_) {});

      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        try {
          _showInvoiceReceipt(order);
        } catch (e) {
          print('Error showing receipt: $e');
        }
      }
    } catch (e) {
      EasyLoading.dismiss();
      String errorMsg = _extractErrorMessage(e);

      if (errorMsg.contains('Insufficient available stock')) {
        _showStockErrorDialog(errorMsg);
      } else {
        AppToast.error('Invoice failed: $errorMsg');
      }
    }
  }

  void _showStockErrorDialog(String errorMsg) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.inventory_2, color: Colors.orange),
            SizedBox(width: 8),
            Text('Stock Not Available'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(errorMsg, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'How to fix:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    _bulletPoint(
                      'Use batch number: BATCH-PARA-001 (for Paracetamol)',
                    ),
                    _bulletPoint(
                      'Use batch number: BATCH-AMOX-001 (for Amoxicillin)',
                    ),
                    _bulletPoint(
                      'Use batch number: BATCH-NAPA-001 (for Napa Extra)',
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Or ask admin to create new batches in Django admin.',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showInvoiceReceipt(api_models.OrderModel order) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          constraints: BoxConstraints(
            maxWidth: 500,
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✅ Scrollable content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Success icon
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: AppColors.mintTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: 10),

                      const Text(
                        'Invoice Generated!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Invoice number chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          order.orderNumber ?? 'N/A',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Customer & Date info
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _receiptInfoRow(
                              'Customer',
                              order.customer?.name ?? 'N/A',
                            ),
                            const SizedBox(height: 2),
                            _receiptInfoRow('Date', order.orderDate ?? 'Today'),
                            const SizedBox(height: 2),
                            _receiptInfoRow(
                              'Payment',
                              order.paymentMethod ?? 'N/A',
                            ),
                            const SizedBox(height: 2),
                            _receiptInfoRow(
                              'Items',
                              '${order.itemsCount ?? 0} products',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Financial breakdown
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          children: [
                            _receiptFinancialRow('Subtotal', order.subtotal),
                            const SizedBox(height: 2),
                            _receiptFinancialRow(
                              'Discount ($_orderDiscountPercentage%)',
                              '-৳${_orderDiscountAmount.toStringAsFixed(2)}',
                              color: AppColors.error,
                            ),
                            const SizedBox(height: 2),
                            _receiptFinancialRow(
                              'VAT',
                              order.taxAmount ?? '0.00',
                              color: AppColors.primary,
                            ),
                            const Divider(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  '৳${order.totalAmount ?? '0.00'}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ✅ Fixed action buttons at bottom
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Download Invoice PDF Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final pdfSubtotal =
                              double.tryParse(order.subtotal ?? '') ??
                              _subtotalAfterItemDiscount;
                          final pdfTotal =
                              double.tryParse(order.totalAmount ?? '') ??
                              _grandTotal;
                          PosInvoicePdfService.generateAndDownloadInvoice(
                            order: order,
                            cartItems: List.from(_cartItems),
                            subtotal: pdfSubtotal,
                            orderDiscountAmount: _orderDiscountAmount,
                            orderDiscountPercentage: _orderDiscountPercentage,
                            totalAmount: pdfTotal,
                            customer: _selectedCustomer,
                          );
                        },
                        icon: const Icon(Icons.picture_as_pdf, size: 18),
                        label: const Text(
                          'Download Invoice (PDF)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _clearCart();
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _clearCart();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MyOrdersScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.list_alt, size: 18),
                            label: const Text('Orders'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pop(context);
                              _clearCart();
                            },
                            icon: const Icon(Icons.home, size: 18),
                            label: const Text('Home'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptFinancialRow(String label, String? value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value != null && value.isNotEmpty
                ? (value.startsWith('৳') ? value : '৳$value')
                : '৳0.00',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 14)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  String _extractErrorMessage(dynamic error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final direct = data['error'] ?? data['detail'] ?? data['message'];
        if (direct != null && direct.toString().trim().isNotEmpty) {
          return direct.toString();
        }
        final parts = <String>[];
        data.forEach((key, value) {
          if (value is List && value.isNotEmpty) {
            parts.add('$key: ${value.join(", ")}');
          } else if (value != null && value.toString().trim().isNotEmpty) {
            parts.add('$key: $value');
          }
        });
        if (parts.isNotEmpty) return parts.join('\n');
      }
      if (data is String && data.trim().isNotEmpty) return data;
      if (error.message != null && error.message!.trim().isNotEmpty) {
        return error.message!;
      }
    }
    if (error != null) {
      final msg = error.toString().replaceFirst('Exception: ', '').trim();
      if (msg.isNotEmpty) return msg;
    }
    return 'Unknown error occurred';
  }

  // ───────────────────── Build UI ─────────────────────

  InputDecoration _posInputDecoration({
    required String label,
    String? hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: AppColors.background,
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.c9C9BA6),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: primaryColor)
          : null,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  Widget _posCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'POS & Billing',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
              ),
              icon: const Icon(
                Icons.list_alt,
                size: 16,
                color: Colors.white,
              ),
              label: const Text(
                'My Orders',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _showAddCustomerDialog,
              icon: const Icon(
                Icons.person_add_alt_1,
                size: 16,
                color: Colors.white,
              ),
              label: const Text(
                'Add User',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            getWarehousesRx.fetchWarehouses(),
            getCustomersRx.fetchCustomers(forceRefresh: true).catchError((_) {}),
          ]);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Customer & Payment ---
              _posCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCustomerSection(),
                    const SizedBox(height: 10),
                    _buildPaymentMethodDropdown(),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // --- Product Search & Stock Selector ---
              _posCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildProductSearch(),
                    if (_selectedProduct != null) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: AppColors.border),
                      ),
                      _buildStockSelector(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // --- Cart List ---
              _buildCartList(),
              const SizedBox(height: 10),

              // --- Discount Section ---
              _buildDiscountSection(),
              const SizedBox(height: 10),

              // --- Total + Action Buttons ---
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  // Enhanced calculation getters
  double get _subtotal {
    return _cartItems.fold(0.0, (sum, item) => sum + item.grossAmount);
  }

  double get _totalItemDiscount {
    return _cartItems.fold(0.0, (sum, item) => sum + item.itemDiscountAmount);
  }

  double get _subtotalAfterItemDiscount {
    return _subtotal - _totalItemDiscount;
  }

  double get _orderDiscountAmount {
    if (_discountType == 'percentage') {
      return _subtotalAfterItemDiscount * (_discountValue / 100);
    }
    return _discountValue.clamp(0.0, _subtotalAfterItemDiscount);
  }

  double get _totalVat {
    return _cartItems.fold(0.0, (sum, item) => sum + item.vatAmount);
  }

  double get _grandTotal {
    return _subtotalAfterItemDiscount - _orderDiscountAmount + _totalVat;
  }

  String get _orderDiscountPercentage {
    if (_discountType == 'percentage') {
      return _discountValue.toStringAsFixed(2);
    }
    if (_subtotalAfterItemDiscount == 0) return "0.00";
    return (_orderDiscountAmount / _subtotalAfterItemDiscount * 100)
        .toStringAsFixed(2);
  }

  Widget _buildDiscountSection() {
    final primaryColor = Theme.of(context).primaryColor;

    return _posCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.local_offer_outlined, color: AppColors.accentGold, size: 17),
              const SizedBox(width: 6),
              const Text(
                'Order Discount',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _discountTypeChip('%', 'percentage', primaryColor),
                    _discountTypeChip('Flat ৳', 'flat', primaryColor),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Discount input
          TextField(
            controller: _discountValueController,
            style: const TextStyle(fontSize: 13.5),
            decoration: _posInputDecoration(
              label: _discountType == 'percentage'
                  ? 'Discount (%)'
                  : 'Discount Amount (৳)',
              prefixIcon: _discountType == 'percentage'
                  ? Icons.percent
                  : Icons.payments_outlined,
            ),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            onChanged: (val) {
              final parsed = double.tryParse(val) ?? 0.0;
              setState(() => _discountValue = parsed);
            },
          ),

          // Show breakdown if cart has items
          if (_cartItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),

            // Subtotal
            _breakdownRow(
              'Subtotal (${_cartItems.length} items)',
              '৳${_subtotal.toStringAsFixed(2)}',
            ),

            // Item discounts
            if (_totalItemDiscount > 0)
              _breakdownRow(
                'Item Discounts',
                '-৳${_totalItemDiscount.toStringAsFixed(2)}',
                color: AppColors.error,
              ),

            // Order discount
            if (_orderDiscountAmount > 0)
              _breakdownRow(
                'Order Discount${_discountType == 'percentage' ? ' (${_discountValue.toStringAsFixed(1)}%)' : ''}',
                '-৳${_orderDiscountAmount.toStringAsFixed(2)}',
                color: AppColors.error,
              ),

            // VAT
            if (_totalVat > 0)
              _breakdownRow(
                'VAT',
                '+৳${_totalVat.toStringAsFixed(2)}',
                color: primaryColor,
              ),

            const Divider(height: 14, color: AppColors.border),

            // Grand Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grand Total',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  '৳${_grandTotal.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _discountTypeChip(String label, String value, Color primaryColor) {
    final isSelected = _discountType == value;
    return GestureDetector(
      onTap: () {
        if (_discountType == value) return;
        setState(() {
          _discountType = value;
          _discountValue = 0.0;
          _discountValueController.text = '0';
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _breakdownRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── UI Sections ─────────────────────

  Widget _buildCustomerSection() {
    final primaryColor = Theme.of(context).primaryColor;

    return TapRegion(
      onTapOutside: (_) {
        if (_showCustomerResults) {
          setState(() => _showCustomerResults = false);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.storefront_outlined, size: 17, color: primaryColor),
                  const SizedBox(width: 6),
                  const Text(
                    'Customer',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _showAddCustomerDialog,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_add_alt_1, size: 13.5, color: primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'New Customer',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _customerSearchController,
            style: const TextStyle(fontSize: 13.5),
            onTap: _openCustomerList,
            decoration: _posInputDecoration(
              label: 'Search Customer',
              hint: 'Tap to select or search customer...',
              prefixIcon: Icons.search,
              suffixIcon: _customerSearchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedCustomer = null;
                          _customerSearchController.clear();
                          _showCustomerResults = true;
                        });
                        if (getCustomersRx.hasCache) {
                          getCustomersRx.showCached();
                        } else {
                          getCustomersRx.fetchCustomers().catchError((_) {});
                        }
                      },
                    )
                  : IconButton(
                      icon: Icon(
                        _showCustomerResults
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                      ),
                      onPressed: () {
                        if (_showCustomerResults) {
                          setState(() => _showCustomerResults = false);
                        } else {
                          _openCustomerList();
                        }
                      },
                    ),
            ),
            onChanged: _searchCustomers,
          ),
          if (_showCustomerResults && _selectedCustomer == null)
            ValueListenableBuilder<bool>(
              valueListenable: getCustomersRx.isLoading,
              builder: (context, isLoadingCustomers, _) {
                return StreamBuilder<List<CustomerModel>>(
                  stream: getCustomersRx.getCustomersData,
                  builder: (context, snapshot) {
                    final customers = snapshot.data ?? [];
                    if (isLoadingCustomers && customers.isEmpty) {
                      return Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Loading customers...',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    if (customers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'No customers found.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    final query = _customerSearchController.text
                                        .trim();
                                    getCustomersRx
                                        .fetchCustomers(
                                          searchQuery: query.isEmpty
                                              ? null
                                              : query,
                                          forceRefresh: true,
                                        )
                                        .catchError((_) {});
                                  },
                                  icon: const Icon(Icons.refresh, size: 14),
                                  label: const Text('Retry'),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _showAddCustomerDialog,
                                  icon: const Icon(
                                    Icons.person_add_alt_1,
                                    size: 14,
                                  ),
                                  label: const Text('Add User'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: primaryColor,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }
                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoadingCustomers)
                            const LinearProgressIndicator(minHeight: 2),
                          Flexible(
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: customers.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1, color: AppColors.border),
                              itemBuilder: (context, index) {
                                final c = customers[index];
                                return ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 2,
                                  ),
                                  title: Text(
                                    c.name ?? 'Unknown',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    c.phone ?? c.address ?? '',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  onTap: () => _selectCustomer(c),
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
            ),
          if (_selectedCustomer != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.mintTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: primaryColor, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _selectedCustomer!.name ?? 'Unknown',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: AppColors.primaryDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCustomer = null;
                        _customerSearchController.clear();
                        _showCustomerResults = false;
                      });
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close, color: AppColors.error, size: 16),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodDropdown() {
    final primaryColor = Theme.of(context).primaryColor;
    const methods = ['CASH', 'CREDIT', 'BKASH'];

    return Row(
      children: [
        const Text(
          'Payment',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            children: methods.map((method) {
              final isSelected = _paymentMethod == method;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: method != methods.last ? 6 : 0,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _paymentMethod = method),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primaryColor
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? primaryColor : AppColors.border,
                        ),
                      ),
                      child: Text(
                        method,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildProductSearch() {
    final primaryColor = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.medication_outlined, size: 17, color: primaryColor),
            const SizedBox(width: 6),
            const Text(
              'Add Product',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _productSearchController,
          style: const TextStyle(fontSize: 13.5),
          decoration: _posInputDecoration(
            label: 'Search Product',
            hint: 'Medicine name or generic...',
            prefixIcon: Icons.search,
            suffixIcon: _productSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () {
                      setState(() {
                        _productSearchController.clear();
                        _showProductResults = false;
                        _selectedProduct = null;
                      });
                    },
                  )
                : null,
          ),
          onChanged: (query) {
            if (query.isEmpty) {
              setState(() {
                _showProductResults = false;
                _selectedProduct = null;
              });
            } else {
              _searchProducts(query);
            }
          },
        ),
        if (_showProductResults)
          StreamBuilder<List<ProductModel>>(
            stream: getProductsRx.getProductsData,
            builder: (context, snapshot) {
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No products found.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                );
              }
              return Container(
                margin: const EdgeInsets.only(top: 6),
                constraints: const BoxConstraints(maxHeight: 165),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: products.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final p = products[index];
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      title: Text(
                        p.name ?? 'Unknown',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${p.genericName ?? ''} • ৳${p.sellingPrice ?? '0'}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      onTap: () => _selectProduct(p),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildProductInput() {
    final p = _selectedProduct!;
    final price = double.tryParse(p.sellingPrice ?? '0') ?? 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              p.name ?? 'Product',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${p.genericName ?? ''}'
              '${p.unit != null ? ' • ${p.unit}' : ''}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            Text('Unit Price: ৳${price.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            TextField(
              controller: _qtyController,
              decoration: InputDecoration(
                labelText: 'Quantity',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.format_list_numbered),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _batchController,
              decoration: InputDecoration(
                labelText: 'Batch Number',
                hintText: 'e.g. BATCH-2026-A1',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.inventory_2),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _selectedProduct != null
                  ? _addToCart // Only require product, warehouse will auto-select
                  : null,
              child: const Text('Add to Cart'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockSelector() {
    if (_selectedProduct == null) return const SizedBox.shrink();
    final primaryColor = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Product header
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedProduct!.name ?? 'Product',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_selectedProduct!.genericName ?? ''}'
                    '${_selectedProduct!.unit != null ? ' • ${_selectedProduct!.unit}' : ''}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () {
                setState(() {
                  _selectedProduct = null;
                  _productSearchController.clear();
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close, size: 17, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Price Type Selector (compact side-by-side pills)
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _priceType = 'TP'),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _priceType == 'TP'
                        ? AppColors.mintTint
                        : AppColors.background,
                    border: Border.all(
                      color: _priceType == 'TP'
                          ? primaryColor
                          : AppColors.border,
                      width: _priceType == 'TP' ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TP',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: _priceType == 'TP'
                              ? primaryColor
                              : AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '৳${_selectedProduct!.tpPrice ?? '0'}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _priceType == 'TP'
                              ? primaryColor
                              : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _priceType = 'MRP'),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _priceType == 'MRP'
                        ? AppColors.accentGold.withValues(alpha: 0.12)
                        : AppColors.background,
                    border: Border.all(
                      color: _priceType == 'MRP'
                          ? AppColors.accentGold
                          : AppColors.border,
                      width: _priceType == 'MRP' ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'MRP',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: _priceType == 'MRP'
                              ? AppColors.accentGold
                              : AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '৳${_selectedProduct!.mrpPrice ?? '0'}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _priceType == 'MRP'
                              ? AppColors.accentGold
                              : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Stock availability (Batch & Warehouse auto-selected silently in background)
        if (_isLoadingStock)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (_availableStock.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.red.shade700, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _hasOnlyGodownStock
                        ? 'Only in Godown Stock. Transfer to Office Sales Warehouse first.'
                        : 'No stock available for this product',
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          )
        else if (_selectedStock != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.mintTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.inventory_outlined, color: primaryColor, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Available: ${_selectedStock!.availableQuantity ?? 0} units',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),

        // Quantity + Add to cart on a single compact row
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _qtyController,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                decoration: _posInputDecoration(
                  label: 'Qty',
                  prefixIcon: Icons.tag,
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                onPressed: (_selectedProduct != null && _selectedStock != null)
                    ? _addToCart
                    : null,
                icon: const Icon(Icons.add_shopping_cart, size: 17),
                label: const Text(
                  'Add to Cart',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCartList() {
    final primaryColor = Theme.of(context).primaryColor;

    if (_cartItems.isEmpty) {
      return _posCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.shopping_cart_outlined,
              size: 18,
              color: AppColors.textMuted,
            ),
            SizedBox(width: 8),
            Text(
              'Cart is empty — search products above',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return _posCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.shopping_cart_outlined, size: 17, color: primaryColor),
              const SizedBox(width: 6),
              Text(
                'Cart Items (${_cartItems.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _cartItems.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, index) {
              final item = _cartItems[index];
              final hasDiscount = item.discountPercentage > 0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.product.name ?? 'Unknown',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (hasDiscount)
                              Text(
                                '৳${item.grossAmount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: AppColors.textMuted,
                                  fontSize: 10.5,
                                ),
                              ),
                            Text(
                              '৳${item.netAmount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.quantity} × ৳${item.unitPrice.toStringAsFixed(2)} (${item.priceType})',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (hasDiscount)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '${item.discountPercentage.toStringAsFixed(1)}% off (-৳${item.itemDiscountAmount.toStringAsFixed(2)})',
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              if (item.vatPercentage > 0)
                                Text(
                                  'VAT ${item.vatPercentage}%: +৳${item.vatAmount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => _editItemDiscount(index),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.mintTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _removeFromCart(index),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              size: 15,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final primaryColor = Theme.of(context).primaryColor;
    final isEnabled = _cartItems.isNotEmpty;
    final canGenerateInvoice = isEnabled && _selectedCustomer != null;

    return _posCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_cartItems.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.mintTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Payable',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '৳${_grandTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                  if (_orderDiscountAmount > 0 || _totalItemDiscount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_offer_outlined,
                            size: 12,
                            color: Colors.red.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Saved ৳${(_orderDiscountAmount + _totalItemDiscount).toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          // Action buttons row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isEnabled ? _saveDraft : null,
                  icon: const Icon(Icons.save_outlined, size: 17),
                  label: const Text(
                    'Save Draft',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textDark,
                    disabledForegroundColor: Colors.grey.shade400,
                    side: BorderSide(
                      color: isEnabled ? AppColors.border : Colors.grey.shade300,
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: canGenerateInvoice ? _generateInvoice : null,
                  icon: const Icon(Icons.receipt_long, size: 17),
                  label: const Text(
                    'Generate Invoice',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canGenerateInvoice
                        ? primaryColor
                        : Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade500,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (!canGenerateInvoice && _cartItems.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Select a customer to generate invoice',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.accentGold,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddCustomerDialog extends StatefulWidget {
  const _AddCustomerDialog();

  @override
  State<_AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<_AddCustomerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _proprietorController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _drugLicenseController;
  late final TextEditingController _expiryDateController;
  late final TextEditingController _tradeLicenseController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;

  String _selectedCustomerType = 'RETAIL';
  static const _customerTypes = [
    'RETAIL',
    'WHOLESALE',
    'HOSPITAL',
    'INSTITUTIONAL',
    'OTHER',
  ];

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _proprietorController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _drugLicenseController = TextEditingController();
    _expiryDateController = TextEditingController();
    _tradeLicenseController = TextEditingController();
    _addressController = TextEditingController();
    _cityController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _proprietorController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _drugLicenseController.dispose();
    _expiryDateController.dispose();
    _tradeLicenseController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final payload = <String, dynamic>{
      "name": _nameController.text.trim(),
      "phone": _phoneController.text.trim(),
      "customer_type": _selectedCustomerType,
    };

    if (_proprietorController.text.trim().isNotEmpty) {
      payload["proprietor_name"] = _proprietorController.text.trim();
    }
    if (_emailController.text.trim().isNotEmpty) {
      payload["email"] = _emailController.text.trim();
    }
    if (_drugLicenseController.text.trim().isNotEmpty) {
      payload["drug_license_no"] = _drugLicenseController.text.trim();
    }
    if (_expiryDateController.text.trim().isNotEmpty) {
      payload["drug_license_expiry_date"] = _expiryDateController.text.trim();
    }
    if (_tradeLicenseController.text.trim().isNotEmpty) {
      payload["trade_license_no"] = _tradeLicenseController.text.trim();
    }
    if (_addressController.text.trim().isNotEmpty) {
      payload["address"] = _addressController.text.trim();
    }
    if (_cityController.text.trim().isNotEmpty) {
      payload["city"] = _cityController.text.trim();
    }

    try {
      final created = await postCustomerRx.addCustomer(payload);
      if (mounted) {
        Navigator.of(context).pop(created);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 24,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- Dialog Header ---
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white24,
                    radius: 18,
                    child: Icon(
                      Icons.person_add_alt_1,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add User / Customer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Create new pharmacy or customer profile',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // --- Scrollable Form Body ---
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorMessage != null &&
                          _errorMessage!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.shade300,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.red.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Colors.red.shade800,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // 1. Customer Name (Required)
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Pharmacy / Customer Name *',
                          hintText: 'e.g. SKS-PHARMA',
                          prefixIcon: Icon(Icons.storefront_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter pharmacy or customer name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // 2. Proprietor Name
                      TextFormField(
                        controller: _proprietorController,
                        decoration: const InputDecoration(
                          labelText: 'Proprietor Name',
                          hintText: 'e.g. SDS',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3. Phone Number (Required)
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number *',
                          hintText: 'e.g. 0174852369',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // 4. Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'e.g. sks@gmail.com',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 5. Customer Type Dropdown
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCustomerType,
                        decoration: const InputDecoration(
                          labelText: 'Customer Type *',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: _customerTypes.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedCustomerType = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      // 6. Drug License No
                      TextFormField(
                        controller: _drugLicenseController,
                        decoration: const InputDecoration(
                          labelText: 'Drug License No',
                          hintText: 'e.g. 123654789',
                          prefixIcon: Icon(
                            Icons.medical_services_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 7. Drug License Expiry Date (Date Picker)
                      TextFormField(
                        controller: _expiryDateController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Drug License Expiry Date',
                          hintText: 'YYYY-MM-DD',
                          prefixIcon: const Icon(
                            Icons.calendar_today_outlined,
                          ),
                          suffixIcon: _expiryDateController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _expiryDateController.clear();
                                    });
                                  },
                                )
                              : const Icon(
                                  Icons.edit_calendar_outlined,
                                ),
                          border: const OutlineInputBorder(),
                        ),
                        onTap: () async {
                          DateTime initial = DateTime.now().add(
                            const Duration(days: 365),
                          );
                          if (_expiryDateController.text.isNotEmpty) {
                            final parsed = DateTime.tryParse(
                              _expiryDateController.text,
                            );
                            if (parsed != null) initial = parsed;
                          }
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2045),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _expiryDateController.text =
                                  DateFormat('yyyy-MM-dd').format(picked);
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      // 8. Trade License No
                      TextFormField(
                        controller: _tradeLicenseController,
                        decoration: const InputDecoration(
                          labelText: 'Trade License No',
                          hintText: 'e.g. 369852147',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 9. Address
                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          hintText: 'e.g. Banani, Dhaka',
                          prefixIcon: Icon(Icons.location_on_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 10. City
                      TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(
                          labelText: 'City',
                          hintText: 'e.g. Dhaka',
                          prefixIcon: Icon(Icons.location_city_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // --- Action Buttons ---
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200),
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: Text(
                      _isSubmitting ? 'Saving...' : 'Save User',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _isSubmitting ? null : _handleSave,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

