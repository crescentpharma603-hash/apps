import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
// ✅ CORRECT
import 'model/order_model.dart';
import '../../pos/presentation/model/pos_models.dart';

class _BookingCartItem {
  final ProductModel product;
  final String batchNumber;
  int quantity;

  _BookingCartItem({
    required this.product,
    required this.batchNumber,
    this.quantity = 1,
  });

  double get unitPrice =>
      double.tryParse(product.sellingPrice ?? '0.0') ?? 0.0;
  double get totalPrice => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
        "productId": product.id,
        "batchNumber": batchNumber,
        "quantity": quantity,
        "unitPrice": unitPrice.toStringAsFixed(2),
      };
}

class ProductBookingScreen extends StatefulWidget {
  const ProductBookingScreen({super.key});

  @override
  State<ProductBookingScreen> createState() => _ProductBookingScreenState();
}

class _ProductBookingScreenState extends State<ProductBookingScreen> {
  CustomerModel? _selectedCustomer;
  WarehouseModel? _selectedWarehouse;
  ProductModel? _selectedProduct;
  String _paymentMethod = 'CASH';
  String _bookingNotes = '';

  final List<_BookingCartItem> _cartItems = [];

  final _customerSearchController = TextEditingController();
  final _productSearchController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _batchController = TextEditingController();

  Timer? _debounce;
  Timer? _customerDebounce;
  bool _showCustomerResults = false;
  bool _showProductResults = false;

  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    getWarehousesRx.fetchWarehouses();
    // Show cached customers immediately and preload if empty.
    if (getCustomersRx.hasCache) {
      getCustomersRx.showCached();
    } else {
      getCustomersRx.fetchCustomers().catchError((_) {});
    }
    _fetchBookings(reset: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _customerDebounce?.cancel();
    _scrollController.dispose();
    _customerSearchController.dispose();
    _productSearchController.dispose();
    _qtyController.dispose();
    _batchController.dispose();
    super.dispose();
  }
// ───────────────────── Delete Booking ─────────────────────

  Future<void> _confirmDeleteBooking(OrderModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 28),
            const SizedBox(width: 8),
            const Text('Delete Booking'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this booking?',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoRow('Order:', booking.orderNumber ?? '#${booking.id}'),
                  _infoRow('Reference:', booking.bookingReferenceNumber ?? 'N/A'),
                  _infoRow('Customer:', booking.customer?.name ?? 'Unknown'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '⚠️ This action cannot be undone.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _deleteBooking(booking);
    }
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  Future<void> _deleteBooking(OrderModel booking) async {
    EasyLoading.show(status: 'Deleting booking...');

    try {
      final success = await deleteOrderRx.deleteOrder(booking.id!);

      if (success) {
        AppToast.success('Booking deleted successfully');
        if (mounted) {
          _fetchBookings(reset: true);
        }
      } else {
        AppToast.error('Failed to delete booking');
      }
    } catch (e) {
      AppToast.error('Error deleting booking: $e');
    } finally {
      EasyLoading.dismiss();
    }
  }
  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore) {
        _fetchBookings(reset: false);
      }
    }
  }

  Future<void> _fetchBookings({bool reset = false}) async {
    if (reset) {
      _currentPage = 1;
      _hasMore = true;
    }
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    try {
      await getOrdersRx.fetchOrders(isBranchBooking: true, page: _currentPage, pageSize: 10);

      // ✅ Add mounted check before setState
      if (!mounted) return;

      final newOrders = getOrdersRx.getOrdersData.valueOrNull ?? [];
      if (newOrders.length < 10) {
        _hasMore = false;
      }
      _currentPage++;
    } catch (e) {
      // handled
    } finally {
      // ✅ Add mounted check before setState
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  Future<void> _onRefresh() async {
    final futures = <Future<dynamic>>[
      getWarehousesRx.fetchWarehouses(),
      getProductsRx.fetchProducts(),
      getCustomersRx.fetchCustomers(forceRefresh: true),
    ];
    await Future.wait(futures);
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
    if (_selectedProduct == null) return;
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final batch = _batchController.text.trim();
    if (qty <= 0 || batch.isEmpty) {
      AppToast.error('Please enter a valid quantity and batch number');
      return;
    }

    setState(() {
      _cartItems.add(_BookingCartItem(
        product: _selectedProduct!,
        batchNumber: batch,
        quantity: qty,
      ));
      _productSearchController.clear();
      _selectedProduct = null;
      _qtyController.text = '1';
      _batchController.clear();
    });
  }

  void _removeFromCart(int index) {
    setState(() => _cartItems.removeAt(index));
  }

  double get _cartTotal =>
      _cartItems.fold(0, (sum, item) => sum + item.totalPrice);

  void _clearForm() {
    setState(() {
      _selectedCustomer = null;
      _customerSearchController.clear();
      _selectedProduct = null;
      _productSearchController.clear();
      _qtyController.text = '1';
      _batchController.clear();
      _cartItems.clear();
      _bookingNotes = '';
      _paymentMethod = 'CASH';
    });
    _selectedWarehouse = null;
  }

  // ───────────────────── API: Submit Booking ─────────────────────

  Future<void> _submitBooking() async {
    if (_selectedCustomer == null) {
      AppToast.error('Please select a customer');
      return;
    }
    if (_selectedWarehouse == null) {
      AppToast.error('Please select a delivery branch');
      return;
    }
    if (_cartItems.isEmpty) {
      AppToast.error('Please add products to the booking');
      return;
    }

    EasyLoading.show(status: 'Submitting Booking...');

    final data = {
      "customerId": _selectedCustomer!.id,
      "isBranchBooking": true,
      "deliveryBranch": _selectedWarehouse!.id,
      "bookingNotes": _bookingNotes,
      "paymentMethod": _paymentMethod,
      "items": _cartItems.map((e) => e.toJson()).toList(),
    };

    try {
      await postOrderRx.createOrder(data);
      final order = await postOrderRx.getOrder.first;

      // ✅ Add mounted check
      if (!mounted) return;

      AppToast.success(
        'Booking ${order.bookingReferenceNumber ?? order.orderNumber ?? 'confirmed'}!',
      );
      _clearForm();
      getOrdersRx.fetchOrders(isBranchBooking: true);
      getOrdersCountRx.fetchCount().catchError((_) {});
    } catch (e) {
      // Error already handled by handleErrorWithReturn
    } finally {
      EasyLoading.dismiss();
    }
  }
  // ───────────────────── Build UI ─────────────────────

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Booking'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Customer Search ---
              _buildCustomerSection(),
              const SizedBox(height: 16),

              // --- Delivery Branch ---
              _buildBranchDropdown(),
              const SizedBox(height: 16),

              // --- Product Search ---
              _buildProductSearch(),
              const SizedBox(height: 16),

              // --- Product Input ---
              if (_selectedProduct != null) _buildProductInput(),
              if (_selectedProduct != null) const SizedBox(height: 16),

              // --- Cart Summary ---
              if (_cartItems.isNotEmpty) _buildCartSummary(),

              // --- Booking Notes ---
              _buildNotesField(),
              const SizedBox(height: 16),

              // --- Payment Method ---
              _buildPaymentMethodDropdown(),
              const SizedBox(height: 16),

              // --- Submit Button ---
              _buildSubmitButton(),
              const SizedBox(height: 24),

              // --- Existing Bookings ---
              _buildBookingsList(),
              if (_isLoadingMore)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────── UI Sections ─────────────────────

  Widget _buildCustomerSection() {
    return TapRegion(
      onTapOutside: (_) {
        if (_showCustomerResults) {
          setState(() => _showCustomerResults = false);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Customer / Pharmacy',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _customerSearchController,
            onTap: _openCustomerList,
            decoration: InputDecoration(
              labelText: 'Search Customer',
              hintText: 'Tap to select or search customer...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _customerSearchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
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
                      ),
                      onPressed: () {
                        if (_showCustomerResults) {
                          setState(() => _showCustomerResults = false);
                        } else {
                          _openCustomerList();
                        }
                      },
                    ),
              border: const OutlineInputBorder(),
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
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text('Loading customers...'),
                          ],
                        ),
                      );
                    }
                    if (customers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('No customers found.'),
                            TextButton.icon(
                              onPressed: () {
                                final query = _customerSearchController.text
                                    .trim();
                                getCustomersRx
                                    .fetchCustomers(
                                      searchQuery: query.isEmpty ? null : query,
                                      forceRefresh: true,
                                    )
                                    .catchError((_) {});
                              },
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }
                    return Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoadingCustomers)
                            const LinearProgressIndicator(minHeight: 2),
                          Flexible(
                            child: ListView.builder(
                              shrinkWrap: true,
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
                          ),
                        ],
                      ),
                    );
                  },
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
      ),
    );
  }

  Widget _buildBranchDropdown() {
    return StreamBuilder<List<WarehouseModel>>(
      stream: getWarehousesRx.getWarehousesData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final warehouses = (snapshot.data ?? [])
            .where((w) => !w.isOwnerWarehouse)
            .toList();
        if (warehouses.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No delivery branches available.'),
          );
        }
        if (_selectedWarehouse == null || _selectedWarehouse!.isOwnerWarehouse) {
          _selectedWarehouse = warehouses.first;
        }
        return DropdownButtonFormField<WarehouseModel>(
          initialValue: _selectedWarehouse,
          decoration: const InputDecoration(
            labelText: 'Delivery Branch',
            border: OutlineInputBorder(),
          ),
          items: warehouses
              .map((w) => DropdownMenuItem(
                  value: w,
                  child: Text(w.name ?? w.code ?? 'Branch')))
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
                hintText: 'e.g. BATCH-SYL-01',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.inventory_2),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _addToCart,
              child: const Text('Add to Booking'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSummary() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Booking Items',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _cartItems.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                return ListTile(
                  title: Text(item.product.name ?? 'Unknown'),
                  subtitle: Text(
                    'Qty: ${item.quantity} | Batch: ${item.batchNumber}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('৳${item.totalPrice.toStringAsFixed(2)}'),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.remove_circle,
                            color: Colors.red),
                        onPressed: () => _removeFromCart(index),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('৳${_cartTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesField() {
    return TextField(
      maxLines: 3,
      decoration: InputDecoration(
        labelText: 'Booking Notes',
        hintText: 'e.g. Urgent booking for depot fulfillment',
        border: const OutlineInputBorder(),
      ),
      onChanged: (val) => _bookingNotes = val,
    );
  }

  Widget _buildPaymentMethodDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _paymentMethod,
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

  Widget _buildSubmitButton() {
    final isEnabled = _cartItems.isNotEmpty;

    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: isEnabled ? _submitBooking : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
        ),
        child: const Text(
          'Submit Booking Request',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildBookingsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Existing Bookings',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<OrderModel>>(
          stream: getOrdersRx.getOrdersData,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final bookings = snapshot.data ?? [];
            if (bookings.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No bookings found.'),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: bookings.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final b = bookings[index];
                return Dismissible(
                  key: Key('booking_${b.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete, color: Colors.white, size: 28),
                        Text('Delete', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                  confirmDismiss: (direction) async {
                    await _confirmDeleteBooking(b);
                    // Return false because we handle deletion manually after confirmation
                    return false;
                  },
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping, color: Colors.teal),
                    title: Text(b.orderNumber ?? 'Order #${b.id}'),
                    subtitle: Text(
                      '${b.deliveryBranch?.name ?? 'N/A'} • ${b.bookingReferenceNumber ?? ''}'
                          '\n${b.bookingNotes ?? ''}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor(b.status),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            b.status ?? '',
                            style: const TextStyle(fontSize: 12, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                          onPressed: () => _confirmDeleteBooking(b),
                          tooltip: 'Delete booking',
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
  Color _statusColor(String? status) {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'COMPLETED':
      case 'DELIVERED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }
}
