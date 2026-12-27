import 'package:material_ui/material_ui.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../constants/app_colors.dart';
import '../../../../networks/api_acess.dart';
import '../../booking/presentation/model/order_model.dart';
import '../../pos/data/pos_invoice_pdf_service.dart';

enum _OrderFilter { all, pending, confirmed, delivered, cancelled }

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<OrderModel> _orders = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _currentPage = 1;
  bool _hasNextPage = false;
  _OrderFilter _selectedFilter = _OrderFilter.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadOrders(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
      });
    } else {
      if (_isLoadingMore || !_hasNextPage) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final pageToFetch = reset ? 1 : _currentPage + 1;
      final result = await getOrdersRx.fetchMyOrdersPage(
        page: pageToFetch,
        pageSize: 100,
      );
      if (!mounted) return;

      final submittedOrders = result.orders.where((o) => !o.isDraft).toList();
      setState(() {
        if (reset) {
          _orders
            ..clear()
            ..addAll(submittedOrders);
        } else {
          _orders.addAll(submittedOrders);
        }
        _currentPage = result.currentPage;
        _hasNextPage = result.hasNextPage;
        _isLoading = false;
        _isLoadingMore = false;
      });
      // Sync dashboard order count badge too.
      getOrdersCountRx.fetchCount().catchError((_) {});
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        if (reset) {
          _errorMessage = 'Failed to load orders. Pull down to retry.';
        }
      });
      if (!reset) {
        AppToast.error('Failed to load more orders');
      }
    }
  }

  int get _totalCount => _orders.length;
  int get _pendingCount => _orders.where((o) => o.isPending).length;
  int get _confirmedCount => _orders.where((o) => o.isCrmConfirmed).length;
  int get _deliveredCount => _orders.where((o) => o.isDelivered).length;
  int get _cancelledCount => _orders.where((o) => o.isCancelled).length;

  List<OrderModel> get _filteredOrders {
    final q = _searchQuery.trim().toLowerCase();
    return _orders.where((order) {
      final matchesFilter = switch (_selectedFilter) {
        _OrderFilter.all => true,
        _OrderFilter.pending => order.isPending,
        _OrderFilter.confirmed => order.isCrmConfirmed,
        _OrderFilter.delivered => order.isDelivered,
        _OrderFilter.cancelled => order.isCancelled,
      };
      if (!matchesFilter) return false;

      if (q.isEmpty) return true;
      final orderNo = (order.orderNumber ?? '#${order.id ?? ''}').toLowerCase();
      final custName = (order.customer?.name ?? '').toLowerCase();
      final custPhone = (order.customer?.phone ?? '').toLowerCase();
      final branch = (order.deliveryBranch?.name ?? '').toLowerCase();
      return orderNo.contains(q) ||
          custName.contains(q) ||
          custPhone.contains(q) ||
          branch.contains(q);
    }).toList();
  }

  Color _paymentColor(String? paymentStatus) {
    switch (paymentStatus?.toUpperCase()) {
      case 'PAID':
        return AppColors.success;
      case 'PARTIAL':
        return Colors.orange.shade700;
      default:
        return AppColors.textMuted;
    }
  }

  String _crmStatusHint(OrderModel order) {
    if (order.isPending) {
      return 'Waiting for CRM confirmation';
    }
    if (order.isConfirmed) {
      return 'Confirmed from CRM';
    }
    if (order.isProcessing) {
      return 'Confirmed & processing in CRM';
    }
    if (order.isShipped) {
      return 'Confirmed & shipped';
    }
    if (order.isDelivered) {
      return 'Confirmed & delivered';
    }
    if (order.isCancelled) {
      return 'Cancelled';
    }
    return order.displayStatus;
  }

  void _showOrderDetails(OrderModel order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        minChildSize: 0.45,
        expand: false,
        builder: (context, scrollController) {
          final items = order.items ?? [];
          final subtotal = double.tryParse(order.subtotal ?? '') ?? 0.0;
          final discountFlat = double.tryParse(order.discountFlat ?? '') ?? 0.0;
          final totalAmount = double.tryParse(order.totalAmount ?? '') ?? 0.0;

          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.orderNumber ?? 'Order #${order.id}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Date: ${order.orderDate ?? 'N/A'}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(
                      label: order.displayStatus,
                      color: order.statusColor,
                      icon: order.statusIcon,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // CRM confirmation status banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: order.statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: order.statusColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(order.statusIcon, color: order.statusColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _crmStatusHint(order),
                              style: TextStyle(
                                color: order.statusColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (order.isCancelled &&
                                (order.cancellationReason?.trim().isNotEmpty ??
                                    false))
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Reason: ${order.cancellationReason}',
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Customer & payment info card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _detailRow(
                        'Customer',
                        order.customer?.name ?? 'Unknown',
                        boldValue: true,
                      ),
                      if ((order.customer?.phone ?? '').isNotEmpty)
                        _detailRow('Phone', order.customer!.phone!),
                      if ((order.deliveryBranch?.name ?? '').isNotEmpty)
                        _detailRow('Branch', order.deliveryBranch!.name!),
                      _detailRow(
                        'Payment',
                        '${order.paymentMethod ?? 'CASH'} (${order.paymentStatus ?? 'UNPAID'})',
                      ),
                      if ((order.paidAmount ?? '').isNotEmpty)
                        _detailRow('Paid Amount', '৳${order.paidAmount}'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  'Items (${order.itemsCount ?? items.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No item details available.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else
                  ...items.map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product?.name ??
                                      'Product #${item.product?.id ?? ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Qty: ${item.quantity ?? 0} × ৳${item.unitPrice ?? '0.00'}'
                                  '${(item.warehouse?.name ?? '').isNotEmpty ? ' • ${item.warehouse!.name}' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '৳${item.totalPrice ?? '0.00'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 10),
                Container(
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
                      _detailRow('Subtotal', '৳${order.subtotal ?? '0.00'}'),
                      _detailRow(
                        'Discount',
                        '-৳${order.discountFlat ?? '0.00'}',
                      ),
                      _detailRow('VAT', '৳${order.taxAmount ?? '0.00'}'),
                      const Divider(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '৳${order.totalAmount ?? '0.00'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    PosInvoicePdfService.generateAndDownloadInvoice(
                      order: order,
                      cartItems: items,
                      subtotal: subtotal,
                      orderDiscountAmount: discountFlat,
                      orderDiscountPercentage: order.discountPercentage ?? '0',
                      totalAmount: totalAmount,
                      customer: order.customer,
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text(
                    'Download Invoice (PDF)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool boldValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: boldValue ? FontWeight.bold : FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: _SummaryStatCard(
              label: 'Total Orders',
              count: _totalCount,
              color: AppColors.primaryDark,
              icon: Icons.receipt_long,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryStatCard(
              label: 'Pending',
              count: _pendingCount,
              color: Colors.orange.shade700,
              icon: Icons.hourglass_top,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryStatCard(
              label: 'Confirmed',
              count: _confirmedCount,
              color: AppColors.primary,
              icon: Icons.verified,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search order no, customer name or phone...',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.c9C9BA6),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              isDense: true,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(_OrderFilter.all, 'All ($_totalCount)'),
                _filterChip(_OrderFilter.pending, 'Pending ($_pendingCount)'),
                _filterChip(
                  _OrderFilter.confirmed,
                  'Confirmed ($_confirmedCount)',
                ),
                _filterChip(
                  _OrderFilter.delivered,
                  'Delivered ($_deliveredCount)',
                ),
                if (_cancelledCount > 0)
                  _filterChip(
                    _OrderFilter.cancelled,
                    'Cancelled ($_cancelledCount)',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _filterChip(_OrderFilter filter, String label) {
    final selected = _selectedFilter == filter;
    final primary = Theme.of(context).primaryColor;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _selectedFilter = filter),
        selectedColor: primary.withValues(alpha: 0.16),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? primary : AppColors.textDark,
        ),
        side: BorderSide(
          color: selected ? primary : AppColors.border,
        ),
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    final itemsCount = order.itemsCount ?? order.items?.length ?? 0;
    final payStatus = (order.paymentStatus ?? 'UNPAID').toUpperCase();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showOrderDetails(order),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber ?? 'Order #${order.id ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  _StatusBadge(
                    label: order.displayStatus,
                    color: order.statusColor,
                    icon: order.statusIcon,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.storefront,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.customer?.name ?? 'Unknown Customer',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${order.orderDate ?? 'N/A'} • $itemsCount ${itemsCount == 1 ? 'item' : 'items'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _paymentColor(payStatus).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${order.paymentMethod ?? 'CASH'} • $payStatus',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _paymentColor(payStatus),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '৳${order.totalAmount ?? '0.00'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _crmStatusHint(order),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: order.statusColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders = _filteredOrders;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Orders'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh orders',
            onPressed: () => _loadOrders(reset: true),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryStrip(),
          _buildSearchAndFilters(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadOrders(reset: true),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.cloud_off,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () => _loadOrders(reset: true),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : visibleOrders.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 80),
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'No orders found',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pull down to refresh CRM order status',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.c9C9BA6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: visibleOrders.length + (_hasNextPage ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == visibleOrders.length) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: _isLoadingMore
                                  ? const CircularProgressIndicator()
                                  : OutlinedButton(
                                      onPressed: () => _loadOrders(reset: false),
                                      child: const Text('Load More Orders'),
                                    ),
                            ),
                          );
                        }
                        return _buildOrderCard(visibleOrders[index]);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  const _SummaryStatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
