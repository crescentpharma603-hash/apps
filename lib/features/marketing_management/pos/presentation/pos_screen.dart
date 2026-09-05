import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get_navigation/src/root/parse_route.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../provider/app_models.dart';
import 'model/pos_models.dart';
// ✅ ADD THIS EXPLICIT IMPORT with alias to avoid conflict
import '../../booking/presentation/model/order_model.dart' as api_models;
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
  int quantity;
  double discountPercentage; // Item-level discount (0-100)

  _PosCartItem({
    required this.product,
    required this.warehouse,
    required this.batchNumber,
    this.quantity = 1,
    this.discountPercentage = 0.0,
  });

  // --- Core Prices ---
  double get unitPrice =>
      double.tryParse(product.sellingPrice ?? '0.0') ?? 0.0;

  double get vatPercentage =>
      double.tryParse(product.vatPercentage ?? '0.0') ?? 0.0;

  // --- Calculations ---
  /// Raw amount before any discount
  double get grossAmount => unitPrice * quantity;

  /// Discount amount for this item
  double get itemDiscountAmount => grossAmount * (discountPercentage / 100);

  /// Amount after item discount (taxable amount for this item)
  double get amountAfterDiscount => grossAmount - itemDiscountAmount;

  /// VAT calculated on discounted amount (industry standard)
  double get vatAmount => amountAfterDiscount * (vatPercentage / 100);

  /// Final amount for this item (after discount + VAT)
  double get netAmount => amountAfterDiscount + vatAmount;

  /// Legacy getter for backward compatibility
  double get totalPrice => netAmount;

  Map<String, dynamic> toJson() => {
    "productId": product.id,
    "warehouseId": warehouse.id,
    "batchNumber": batchNumber.isEmpty ? "BATCH-DEFAULT" : batchNumber,
    "quantity": quantity,
    "unitPrice": unitPrice.toStringAsFixed(2),
    "vatPercentage": vatPercentage.toStringAsFixed(2),
    "discountPercentage": discountPercentage.toStringAsFixed(2),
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

  final _customerSearchController = TextEditingController();
  final _productSearchController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _batchController = TextEditingController();
  final _discountValueController = TextEditingController(text: '0');

  Timer? _debounce;
  bool _showCustomerResults = false;
  bool _showProductResults = false;


  @override
  void dispose() {
    _debounce?.cancel();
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
        final updatedWarehouses = getWarehousesRx.getWarehousesData.valueOrNull ?? [];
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
          : double.tryParse(draftData['discountPercentage']?.toString() ?? '0') ?? 0.0;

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
            itemDiscount = double.tryParse(item.discountPercentage ?? '0') ?? 0.0;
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
            itemDiscount = double.tryParse(item['discountPercentage']?.toString() ?? '0') ?? 0.0;
          }

          if (productId == null) continue;

          // Find product in loaded list
          final product = allProducts.firstWhere(
                (p) => p.id == productId,
            orElse: () => ProductModel(),
          );

          if (product.id != null) {
            _cartItems.add(_PosCartItem(
              product: product,
              warehouse: _selectedWarehouse!,
              batchNumber: batchNumber,
              quantity: quantity,
              discountPercentage: itemDiscount,
            ));
          }
        }
      }

      setState(() {});
      EasyLoading.dismiss();

      if (_cartItems.isNotEmpty) {
        AppToast.success('Draft loaded: ${_cartItems.length} items');
      } else {
        AppToast.info('Draft loaded (customer: ${_selectedCustomer?.name ?? "none"})');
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
      builder: (ctx) =>
          Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery
                  .of(ctx)
                  .viewInsets
                  .bottom + 20,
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
                    color: Theme
                        .of(context)
                        .primaryColor,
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
                        'Qty: ৳{item.quantity} × \৳${item.unitPrice
                            .toStringAsFixed(2)}',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12),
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
                      decimal: true),
                  autofocus: true,
                ),
                const SizedBox(height: 16),

                // Preview
                Builder(
                  builder: (context) {
                    final discountValue = double.tryParse(controller.text) ??
                        0.0;
                    final discountAmount = item.grossAmount *
                        (discountValue / 100);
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
                          _previewRow('Original:',
                              '৳${item.grossAmount.toStringAsFixed(2)}'),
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
                          final newDiscount = double.tryParse(
                              controller.text) ?? 0.0;
                          if (newDiscount < 0 || newDiscount > 100) {
                            AppToast.error(
                                'Discount must be between 0 and 100');
                            return;
                          }
                          setState(() {
                            item.discountPercentage = newDiscount;
                          });
                          Navigator.pop(ctx);
                          AppToast.success('Discount updated');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme
                              .of(context)
                              .primaryColor,
                        ),
                        child: const Text(
                            'Apply', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
    );
  }

  Widget _previewRow(String label, String value,
      {Color? color, bool bold = false}) {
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

  void _selectProduct(ProductModel product) {
    setState(() {
      _selectedProduct = product;
      _productSearchController.text = product.name ?? '';
      _showProductResults = false;
    });
  }

  // ───────────────────── Cart Helpers ─────────────────────

  void _addToCart() {
    if (_selectedProduct == null) {
      AppToast.error('Please select a product');
      return;
    }

    if (_selectedWarehouse == null) {
      final warehouses = getWarehousesRx.getWarehousesData.valueOrNull ?? [];
      if (warehouses.isEmpty) {
        AppToast.error('No warehouses available');
        return;
      }
      setState(() {
        _selectedWarehouse = warehouses.first;
      });
    }

    final quantity = int.tryParse(_qtyController.text);
    if (quantity == null || quantity <= 0) {
      AppToast.error('Please enter a valid quantity');
      return;
    }

    // ✅ SMART BATCH NUMBER LOGIC
    String batchNumber = _batchController.text.trim();
    if (batchNumber.isEmpty) {
      // Use the batch that EXISTS in database (created via Django admin)
      // Map product IDs to their existing batch numbers
      final existingBatches = {
        3: 'BATCH-PARA-001',   // Paracetamol 500mg
        4: 'BATCH-AMOX-001',   // Amoxicillin 250mg
        5: 'BATCH-NAPA-001',   // Napa Extra 500mg
      };

      batchNumber = existingBatches[_selectedProduct!.id] ??
          'BATCH-${_selectedProduct!.id}-${DateTime.now().year}';
    }

    setState(() {
      _cartItems.add(_PosCartItem(
        product: _selectedProduct!,
        warehouse: _selectedWarehouse!,
        batchNumber: batchNumber,
        quantity: quantity,
        discountPercentage: 0.0,
      ));
      _selectedProduct = null;
      _productSearchController.clear();
      _qtyController.text = '1';
      _batchController.clear();
      _showProductResults = false;
    });

    AppToast.success('Added to cart (Batch: $batchNumber)');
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
      final timestamp = DateTime
          .now()
          .millisecondsSinceEpoch;
      final data = {
        "customerId": _selectedCustomer!.id,
        "paymentMethod": _paymentMethod,
        "status": "DRAFT", // Backend may ignore but we try
        "discountPercentage": _orderDiscountPercentage,
        "discountFlat": _discountType == 'flat' ? _discountValue
            .toStringAsFixed(2) : "0.00",
        // Smart marker for draft identification
        "notes": "[DRAFT:$timestamp] Draft saved from POS - ${_cartItems
            .length} items",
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
      "customerId": _selectedCustomer!.id,
      "paymentMethod": _paymentMethod,
      "discountPercentage": _orderDiscountPercentage,
      "discountFlat": _discountType == 'flat' ? _discountValue.toStringAsFixed(2) : "0.00",
      "notes": "Field visit invoice",
      "items": _cartItems.map((e) => e.toJson()).toList(),
    };

    try {
      // ✅ Now returns the order directly
      final order = await postOrderRx.createOrder(data);

      EasyLoading.dismiss();

      if (order == null) {
        AppToast.error('Failed to create invoice - no data returned');
        return;
      }

      // ✅ GUARANTEED: Show success toast FIRST (always visible)
      AppToast.success('✅ Invoice ${order.orderNumber} created!');

      // ✅ Small delay to let toast show
      await Future.delayed(const Duration(milliseconds: 300));

      // ✅ Then try to show the beautiful receipt
      if (mounted) {
        try {
          _showInvoiceReceipt(order);
        } catch (e) {
          print('Error showing receipt dialog: $e');
          // If dialog fails, at least we showed the toast
          AppToast.info('Invoice created successfully. Check your order history.');
        }
      }

    } catch (e) {
      EasyLoading.dismiss();
      String errorMsg = _extractErrorMessage(e);

      if (errorMsg.contains('Insufficient available stock')) {
        _showStockErrorDialog(errorMsg);
      } else {
        AppToast.error('Invoice failed: $errorMsg');

        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 24),
                  SizedBox(width: 8),
                  Expanded(child: Text('Invoice Failed')),
                ],
              ),
              content: Text(errorMsg),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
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
              Text(
                errorMsg,
                style: const TextStyle(fontSize: 13),
              ),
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
                    _bulletPoint('Use batch number: BATCH-PARA-001 (for Paracetamol)'),
                    _bulletPoint('Use batch number: BATCH-AMOX-001 (for Amoxicillin)'),
                    _bulletPoint('Use batch number: BATCH-NAPA-001 (for Napa Extra)'),
                    const SizedBox(height: 8),
                    const Text(
                      'Or ask admin to create new batches in Django admin.',
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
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
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                            _receiptInfoRow('Customer', order.customer?.name ?? 'N/A'),
                            const SizedBox(height: 4),
                            _receiptInfoRow('Date', order.orderDate ?? 'Today'),
                            const SizedBox(height: 4),
                            _receiptInfoRow('Payment', order.paymentMethod ?? 'N/A'),
                            const SizedBox(height: 4),
                            _receiptInfoRow('Items', '${order.itemsCount ?? 0} products'),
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
                child: Row(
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
    final primaryColor = Theme
        .of(context)
        .primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('POS & Billing'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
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
              _buildWarehouseDropdown(),
              const SizedBox(height: 16),

              // --- Product Search ---
              _buildProductSearch(),
              const SizedBox(height: 16),

              // --- Quantity / Batch Input ---
              if (_selectedProduct != null) _buildProductInput(),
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
                  _discountType == 'percentage' ? Icons.percent : Icons
                      .attach_money,
                ),
                helperText: _discountType == 'percentage'
                    ? 'Applied to subtotal after item discounts'
                    : 'Flat amount deducted from subtotal',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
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
                  'Order Discount${_discountType == 'percentage'
                      ? ' (${_discountValue.toStringAsFixed(1)}%)'
                      : ''}',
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
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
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
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Customer',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No customers found.'),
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
      items: ['CASH', 'CREDIT', 'BKASH']
          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
          .toList(),
      onChanged: (val) => setState(() => _paymentMethod = val!),
    );
  }

  Widget _buildWarehouseDropdown() {
    return StreamBuilder<List<WarehouseModel>>(
      stream: getWarehousesRx.getWarehousesData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final warehouses = snapshot.data ?? [];
        if (warehouses.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No warehouses available.'),
          );
        }
        if (_selectedWarehouse == null) {
          _selectedWarehouse = warehouses.first;
        }
        return DropdownButtonFormField<WarehouseModel>(
          value: _selectedWarehouse,
          decoration: const InputDecoration(
            labelText: 'Warehouse',
            border: OutlineInputBorder(),
          ),
          items: warehouses
              .map((w) =>
              DropdownMenuItem(
                  value: w,
                  child: Text(w.name ?? w.code ?? 'Warehouse')))
              .toList(),
          onChanged: (val) => setState(() => _selectedWarehouse = val),
        );
      },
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
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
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
                        'Qty: ${item.quantity} × ৳${item.unitPrice
                            .toStringAsFixed(2)} | Batch: ${item.batchNumber}',
                        style: TextStyle(color: Colors.grey.shade600,
                            fontSize: 12),
                      ),
                      if (hasDiscount) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.local_offer, size: 12,
                                color: Colors.red.shade700),
                            const SizedBox(width: 4),
                            Text(
                              '${item.discountPercentage.toStringAsFixed(
                                  1)}% off (-৳${item.itemDiscountAmount
                                  .toStringAsFixed(2)})',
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
                          'VAT ${item.vatPercentage}%: +৳${item.vatAmount
                              .toStringAsFixed(2)}',
                          style: TextStyle(color: Colors.grey.shade500,
                              fontSize: 11),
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
                                child: Icon(Icons.edit, size: 18, color: Colors.blue),
                              ),
                            ),
                            InkWell(
                              onTap: () => _removeFromCart(index),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.delete, size: 18, color: Colors.red),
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_offer, size: 14, color: Colors.red.shade700),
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
                        color: isEnabled ? Colors.grey.shade400 : Colors.grey.shade300,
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
                      shadowColor: Theme.of(context).primaryColor.withOpacity(0.3),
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
