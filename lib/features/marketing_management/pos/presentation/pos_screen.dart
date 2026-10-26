import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../helpers/toast.dart';
import 'model/pos_models.dart';
// ✅ ADD THIS EXPLICIT IMPORT with alias to avoid conflict
import '../../booking/presentation/model/order_model.dart' as api_models;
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

  Map<String, dynamic> toJson() => {
    "productId": product.id,
    "warehouseId": warehouse.id,
    "batchNumber": batchNumber.isEmpty ? "BATCH-DEFAULT" : batchNumber,
    "quantity": quantity,
    "unitPrice": unitPrice.toStringAsFixed(2),
    "vatPercentage": vatPercentage.toStringAsFixed(2),
    "discountPercentage": discountPercentage.toStringAsFixed(2),
    "priceType": priceType, // ✅ NEW
  };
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
  String _priceType = 'TP'; // TP or MRP
  bool _isLoadingStock = false;
  StreamSubscription? _stockSubscription;

  final _customerSearchController = TextEditingController();
  final _productSearchController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _batchController = TextEditingController();
  final _discountValueController = TextEditingController(text: '0');

  Timer? _debounce;
  bool _showCustomerResults = false;
  bool _showProductResults = false;

  // ... rest of the code

  @override
  void dispose() {
    _debounce?.cancel();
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
        if (updatedWarehouses.isNotEmpty) {
          _selectedWarehouse = updatedWarehouses.first;
        }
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
                    'Qty: ৳{item.quantity} × \৳${item.unitPrice.toStringAsFixed(2)}',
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
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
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
                        color: Colors.red,
                      ),
                      const Divider(),
                      _previewRow(
                        'Final:',
                        '৳${finalAmount.toStringAsFixed(2)}',
                        bold: true,
                        color: Colors.green,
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

  void _searchCustomers(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        getCustomersRx.fetchCustomers(searchQuery: query);
        setState(() => _showCustomerResults = true);
      }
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
          getCustomersRx.fetchCustomers();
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
      _isLoadingStock = true;
    });

    // ✅ Fetch stock levels for this product
    await _stockSubscription?.cancel();
    await getStockLevelsRx.fetchStockLevels(productId: product.id);

    _stockSubscription = getStockLevelsRx.getStockLevels.listen(
      (stockLevels) {
        if (mounted) {
          setState(() {
            _availableStock = stockLevels;
            _isLoadingStock = false;

            // Auto-select first available stock
            if (_availableStock.isNotEmpty) {
              _selectedStock = _availableStock.first;
              _batchController.text = _selectedStock?.batchNumber ?? '';
              _selectedWarehouse = _selectedStock?.warehouse;
            }
          });
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() {
            _isLoadingStock = false;
            _availableStock = [];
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

    setState(() {
      _cartItems.add(
        _PosCartItem(
          product: _selectedProduct!,
          warehouse: _selectedStock!.warehouse!,
          batchNumber: _selectedStock!.batchNumber ?? '',
          priceType: _priceType,
          quantity: quantity,
          discountPercentage: 0.0,
        ),
      );
      _selectedProduct = null;
      _selectedStock = null;
      _availableStock = [];
      _productSearchController.clear();
      _qtyController.text = '1';
      _batchController.clear();
      _showProductResults = false;
    });

    AppToast.success(
      'Added to cart (${_priceType}: ৳${_cartItems.last.unitPrice.toStringAsFixed(2)})',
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

  double get _cartTotal =>
      _cartItems.fold(0, (sum, item) => sum + item.totalPrice);

  double get _discountAmount {
    if (_discountType == 'percentage') {
      return _cartTotal * (_discountValue / 100);
    }
    return _discountValue;
  }

  double get _finalTotal => _cartTotal - _discountAmount;

  String get _discountPercentage {
    if (_discountType == 'percentage') {
      return _discountValue.toStringAsFixed(2);
    }
    return (_discountValue / _cartTotal * 100).toStringAsFixed(2);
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
                color: Colors.black.withOpacity(0.2),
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
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle,
                          color: Colors.green.shade700,
                          size: 56,
                        ),
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'Invoice Generated!',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Invoice number chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          order.orderNumber ?? 'N/A',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Customer & Date info
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            _receiptInfoRow(
                              'Customer',
                              order.customer?.name ?? 'N/A',
                            ),
                            const SizedBox(height: 4),
                            _receiptInfoRow('Date', order.orderDate ?? 'Today'),
                            const SizedBox(height: 4),
                            _receiptInfoRow(
                              'Payment',
                              order.paymentMethod ?? 'N/A',
                            ),
                            const SizedBox(height: 4),
                            _receiptInfoRow(
                              'Items',
                              '${order.itemsCount ?? 0} products',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Financial breakdown
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade100),
                        ),
                        child: Column(
                          children: [
                            _receiptFinancialRow('Subtotal', order.subtotal),
                            const SizedBox(height: 4),
                            _receiptFinancialRow(
                              'Discount (${_orderDiscountPercentage}%)',
                              '-৳${_orderDiscountAmount.toStringAsFixed(2)}',
                              color: Colors.red,
                            ),
                            const SizedBox(height: 4),
                            _receiptFinancialRow(
                              'VAT',
                              order.taxAmount ?? '0.00',
                              color: Colors.blue,
                            ),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '৳${order.totalAmount ?? '0.00'}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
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
                          PosInvoicePdfService.generateAndDownloadInvoice(
                            order: order,
                            cartItems: List.from(_cartItems),
                            subtotal: _cartTotal,
                            orderDiscountAmount: _discountAmount,
                            orderDiscountPercentage: _discountPercentage,
                            totalAmount: _finalTotal,
                            customer: _selectedCustomer,
                          );
                        },
                        icon: const Icon(Icons.picture_as_pdf, size: 20),
                        label: const Text(
                          'Download Invoice (PDF)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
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
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value != null && value.isNotEmpty
                ? (value.startsWith('৳') ? value : '৳$value')
                : '\৳0.00',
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
    if (error is DioException && error.response?.data != null) {
      final data = error.response!.data;
      if (data is Map && data['error'] != null) {
        return data['error'];
      }
      if (data is String) return data;
    }
    return 'Unknown error occurred';
  }

  // ───────────────────── Build UI ─────────────────────

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('POS & Billing'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Add User',
            onPressed: _showAddCustomerDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await getWarehousesRx.fetchWarehouses();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Customer Search ---
              _buildCustomerSection(),
              const SizedBox(height: 16),

              // --- Payment Method ---
              _buildPaymentMethodDropdown(),
              const SizedBox(height: 16),

              // --- Warehouse Selection ---
              // _buildWarehouseDropdown(),
              const SizedBox(height: 16),

              // --- Product Search ---
              _buildProductSearch(),
              const SizedBox(height: 16),

              // --- Quantity / Batch Input ---
              if (_selectedProduct != null) _buildStockSelector(),
              const SizedBox(height: 16),

              // --- Cart List ---
              _buildCartList(),
              const SizedBox(height: 16),

              // --- Discount Section ---
              _buildDiscountSection(),
              const SizedBox(height: 16),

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
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.local_offer, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Order Discount',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _discountType,
                    items: const [
                      DropdownMenuItem(value: 'percentage', child: Text('%')),
                      DropdownMenuItem(value: 'flat', child: Text('Flat ৳')),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _discountType = val;
                        _discountValue = 0.0;
                        _discountValueController.text = '0';
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Discount input
            TextField(
              controller: _discountValueController,
              decoration: InputDecoration(
                labelText: _discountType == 'percentage'
                    ? 'Discount Percentage'
                    : 'Discount Amount (৳)',
                border: const OutlineInputBorder(),
                prefixIcon: Icon(
                  _discountType == 'percentage'
                      ? Icons.percent
                      : Icons.attach_money,
                ),
                helperText: _discountType == 'percentage'
                    ? 'Applied to subtotal after item discounts'
                    : 'Flat amount deducted from subtotal',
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
              const SizedBox(height: 16),
              const Divider(),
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
                  color: Colors.red,
                ),

              // Order discount
              if (_orderDiscountAmount > 0)
                _breakdownRow(
                  'Order Discount${_discountType == 'percentage' ? ' (${_discountValue.toStringAsFixed(1)}%)' : ''}',
                  '-৳${_orderDiscountAmount.toStringAsFixed(2)}',
                  color: Colors.red,
                ),

              // VAT
              if (_totalVat > 0)
                _breakdownRow(
                  'VAT',
                  '+৳${_totalVat.toStringAsFixed(2)}',
                  color: Colors.blue,
                ),

              const Divider(height: 16),

              // Grand Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Grand Total',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '৳${_grandTotal.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _breakdownRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── UI Sections ─────────────────────

  Widget _buildCustomerSection() {
    final primaryColor = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Customer',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            InkWell(
              onTap: _showAddCustomerDialog,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_add_alt_1, size: 16, color: primaryColor),
                    const SizedBox(width: 5),
                    Text(
                      'Add User',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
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
          decoration: InputDecoration(
            labelText: 'Search Customer',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
          onChanged: (query) {
            if (query.isEmpty) {
              setState(() {
                _showCustomerResults = false;
                _selectedCustomer = null;
              });
            } else {
              _searchCustomers(query);
            }
          },
        ),
        if (_showCustomerResults && _selectedCustomer == null)
          StreamBuilder<List<CustomerModel>>(
            stream: getCustomersRx.getCustomersData,
            builder: (context, snapshot) {
              final customers = snapshot.data ?? [];
              if (customers.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('No customers found.'),
                      ElevatedButton.icon(
                        onPressed: _showAddCustomerDialog,
                        icon: const Icon(Icons.person_add_alt_1, size: 15),
                        label: const Text('Add User'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Container(
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: customers.length,
                  itemBuilder: (context, index) {
                    final c = customers[index];
                    return ListTile(
                      title: Text(c.name ?? 'Unknown'),
                      subtitle: Text(c.phone ?? c.address ?? ''),
                      onTap: () => _selectCustomer(c),
                    );
                  },
                ),
              );
            },
          ),
        if (_selectedCustomer != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Selected: ${_selectedCustomer!.name ?? 'Unknown'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.red, size: 20),
                  onPressed: () {
                    setState(() {
                      _selectedCustomer = null;
                      _customerSearchController.clear();
                      _showCustomerResults = false;
                    });
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPaymentMethodDropdown() {
    return DropdownButtonFormField<String>(
      value: _paymentMethod,
      decoration: const InputDecoration(
        labelText: 'Payment Method',
        border: OutlineInputBorder(),
      ),
      items: [
        'CASH',
        'CREDIT',
        'BKASH',
      ].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
      onChanged: (val) => setState(() => _paymentMethod = val!),
    );
  }

  Widget _buildProductSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Add Product',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _productSearchController,
          decoration: InputDecoration(
            labelText: 'Search Product',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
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
                  padding: EdgeInsets.all(8),
                  child: Text('No products found.'),
                );
              }
              return Container(
                height: 180,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final p = products[index];
                    return ListTile(
                      title: Text(p.name ?? 'Unknown'),
                      subtitle: Text(
                        '${p.genericName ?? ''} • ৳${p.sellingPrice ?? '0'}',
                        style: TextStyle(color: Colors.grey.shade600),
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

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product info
            Text(
              _selectedProduct!.name ?? 'Product',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_selectedProduct!.genericName ?? ''}'
              '${_selectedProduct!.unit != null ? ' • ${_selectedProduct!.unit}' : ''}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),

            // ✅ Price Type Selector
            const Text(
              'Price Type',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _priceType = 'TP'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _priceType == 'TP'
                            ? Theme.of(context).primaryColor.withOpacity(0.1)
                            : Colors.grey.shade100,
                        border: Border.all(
                          color: _priceType == 'TP'
                              ? Theme.of(context).primaryColor
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Trade Price (TP)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: _priceType == 'TP'
                                  ? Theme.of(context).primaryColor
                                  : Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '৳${_selectedProduct!.tpPrice ?? '0'}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _priceType == 'TP'
                                  ? Theme.of(context).primaryColor
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _priceType = 'MRP'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _priceType == 'MRP'
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.grey.shade100,
                        border: Border.all(
                          color: _priceType == 'MRP'
                              ? Colors.orange
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MRP',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: _priceType == 'MRP'
                                  ? Colors.orange.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '৳${_selectedProduct!.mrpPrice ?? '0'}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _priceType == 'MRP'
                                  ? Colors.orange.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ✅ Stock/Batch Selector
            // ✅ Stock/Batch Selector
            if (_isLoadingStock)
              const Center(child: CircularProgressIndicator())
            else if (_availableStock.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No stock available for this product',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              const Text(
                'Current Batch & Warehouse',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),

              // ✅ FIXED: Overflow-safe dropdown
              DropdownButtonFormField<StockLevelModel>(
                value: _selectedStock,
                isExpanded: true, // ✅ Take full width
                decoration: const InputDecoration(
                  labelText: 'Batch & Warehouse',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: _availableStock.map((stock) {
                  final batchText = stock.batchNumber ?? 'N/A';
                  final warehouseName = stock.warehouse?.name ?? 'Unknown';
                  final available = stock.availableQuantity ?? 0;

                  return DropdownMenuItem<StockLevelModel>(
                    value: stock,
                    child: Row(
                      children: [
                        Icon(
                          Icons.inventory_2,
                          size: 16,
                          color: available > 0 ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        // ✅ Use Flexible to prevent overflow
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                batchText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '$warehouseName • $available units',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                // ✅ Selected item display (also needs overflow handling)
                selectedItemBuilder: (context) {
                  return _availableStock.map((stock) {
                    final batchText = stock.batchNumber ?? 'N/A';
                    final available = stock.availableQuantity ?? 0;

                    return Row(
                      children: [
                        Icon(
                          Icons.inventory_2,
                          size: 16,
                          color: available > 0 ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '$batchText (${available} units)',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  }).toList();
                },
                onChanged: (val) {
                  setState(() {
                    _selectedStock = val;
                    _selectedWarehouse = val?.warehouse;
                  });
                },
              ),

              if (_selectedStock != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.inventory,
                            color: Colors.green.shade700,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Available: ${_selectedStock!.availableQuantity ?? 0} units',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (_selectedStock!.expiryDate != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: Colors.grey.shade600,
                              size: 14,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Expires: ${_selectedStock!.expiryDate}',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),

            // Quantity
            TextField(
              controller: _qtyController,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.format_list_numbered),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),

            // Add to cart button
            ElevatedButton(
              onPressed: (_selectedProduct != null && _selectedStock != null)
                  ? _addToCart
                  : null,
              child: const Text('Add to Cart'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartList() {
    if (_cartItems.isEmpty) {
      return Container(
        height: 150,
        alignment: Alignment.center,
        child: const Text(
          'Cart is empty. Search for products above to add items.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Cart Items (${_cartItems.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _cartItems.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                final hasDiscount = item.discountPercentage > 0;

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  title: Text(
                    item.product.name ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Qty: ${item.quantity} × ৳${item.unitPrice.toStringAsFixed(2)} (${item.priceType}) | Batch: ${item.batchNumber}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      if (hasDiscount) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.local_offer,
                              size: 12,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item.discountPercentage.toStringAsFixed(1)}% off (-৳${item.itemDiscountAmount.toStringAsFixed(2)})',
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.vatPercentage > 0)
                        Text(
                          'VAT ${item.vatPercentage}%: +৳${item.vatAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: SizedBox(
                    width: 100,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (hasDiscount)
                              Text(
                                '৳${item.grossAmount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            Text(
                              '৳${item.netAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => _editItemDiscount(index),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.edit,
                                  size: 18,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _removeFromCart(index),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final isEnabled = _cartItems.isNotEmpty;
    final canGenerateInvoice = isEnabled && _selectedCustomer != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Total summary row
            if (_cartItems.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Amount',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '৳${_grandTotal.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    if (_orderDiscountAmount > 0 || _totalItemDiscount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_offer,
                              size: 14,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'You save ৳${(_orderDiscountAmount + _totalItemDiscount).toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 12,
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
                // Save Draft button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isEnabled ? _saveDraft : null,
                    icon: const Icon(Icons.save_outlined, size: 20),
                    label: const Text(
                      'Save Draft',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      disabledForegroundColor: Colors.grey.shade400,
                      side: BorderSide(
                        color: isEnabled
                            ? Colors.grey.shade400
                            : Colors.grey.shade300,
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Generate Invoice button
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: canGenerateInvoice ? _generateInvoice : null,
                    icon: const Icon(Icons.receipt_long, size: 20),
                    label: const Text(
                      'Generate Invoice',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canGenerateInvoice
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade300,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade500,
                      elevation: canGenerateInvoice ? 2 : 0,
                      shadowColor: Theme.of(
                        context,
                      ).primaryColor.withOpacity(0.3),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Helper text
            if (!canGenerateInvoice && _cartItems.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Select a customer to generate invoice',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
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
                        value: _selectedCustomerType,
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

