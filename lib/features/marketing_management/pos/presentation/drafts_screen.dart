import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:marketing_apps/features/marketing_management/pos/presentation/pos_screen.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../booking/presentation/model/order_model.dart';

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  List<OrderModel> _allDrafts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDrafts();
  }

  Future<void> _fetchDrafts() async {
    setState(() => _isLoading = true);
    try {
      // Fetch all PENDING + UNPAID orders
      await getOrdersRx.fetchOrders(status: 'PENDING', paymentStatus: 'UNPAID');

      final allOrders = getOrdersRx.getOrdersData.valueOrNull ?? [];

      // Filter: Only drafts (have [DRAFT: marker in notes) OR created today and unpaid
      final drafts = allOrders.where((order) {
        final notes = order.notes ?? '';
        // Check for our smart marker
        if (notes.contains('[DRAFT:')) return true;
        // Fallback: treat any unpaid PENDING order as potential draft
        return order.status == 'PENDING' && order.paymentStatus == 'UNPAID';
      }).toList();

      setState(() {
        _allDrafts = drafts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      AppToast.error('Failed to load drafts');
    }
  }

  Future<void> _deleteDraft(OrderModel draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Draft'),
        content: Text('Delete draft ${draft.orderNumber ?? '#${draft.id}'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      EasyLoading.show(status: 'Deleting...');
      try {
        final success = await deleteOrderRx.deleteOrder(draft.id!);
        EasyLoading.dismiss();
        if (success) {
          AppToast.success('Draft deleted');
          _fetchDrafts();
        } else {
          AppToast.error('Failed to delete draft');
        }
      } catch (e) {
        EasyLoading.dismiss();
        AppToast.error('Error: $e');
      }
    }
  }
  void _showDraftDetails(OrderModel draft) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle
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

                // Header
                Text(
                  draft.orderNumber ?? 'Draft #${draft.id}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Created: ${draft.orderDate ?? 'N/A'}',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),

                // Customer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Customer',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        draft.customer?.name ?? 'Unknown',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Items
                const Text(
                  'Items',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                if (draft.items != null && draft.items!.isNotEmpty)
                  ...draft.items!.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(item.product?.name ?? 'Product #${item.product?.id}'),
                      subtitle: Text(
                        'Qty: ${item.quantity} × ৳${item.unitPrice ?? '0'}'
                            '\nBatch: ${item.batchNumber ?? 'N/A'}',
                      ),
                      trailing: Text(
                        '৳${item.totalPrice ?? '0'}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ))
                else
                  const Text(
                    'No items in this draft',
                    style: TextStyle(color: Colors.grey),
                  ),

                const SizedBox(height: 16),

                // Totals
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(fontSize: 14)),
                          Text(
                            '৳${draft.subtotal ?? '0'}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Discount', style: TextStyle(fontSize: 14)),
                          Text(
                            '-৳${draft.discountFlat ?? '0'}',
                            style: const TextStyle(fontSize: 14, color: Colors.red),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('VAT', style: TextStyle(fontSize: 14)),
                          Text(
                            '৳${draft.taxAmount ?? '0'}',
                            style: const TextStyle(fontSize: 14, color: Colors.blue),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            '৳${draft.totalAmount ?? '0'}',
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

                const SizedBox(height: 20),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _deleteDraft(draft);
                        },
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text('Delete', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _resumeDraft(draft);  // ← Make sure this is NOT the "coming soon" toast
                        },
                        icon: const Icon(Icons.edit, color: Colors.white),
                        label: const Text('Resume', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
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
    );
  }

  Future<void> _resumeDraft(OrderModel draft) async {
    print('🔵 _resumeDraft called');
    print('🔵 Draft: ${draft.orderNumber}');
    print('🔵 Items count: ${draft.items?.length ?? 0}');

    if (draft.items == null || draft.items!.isEmpty) {
      AppToast.error('This draft has no items');
      return;
    }

    EasyLoading.show(status: 'Loading draft...');

    try {
      final draftData = {
        'customer': draft.customer,
        'items': draft.items ?? [],
        'paymentMethod': draft.paymentMethod ?? 'CASH',
        'discountPercentage': draft.discountPercentage ?? '0.00',
        'discountFlat': draft.discountFlat ?? '0.00',
        'discountType': draft.discountFlat != null && draft.discountFlat != '0.00' ? 'flat' : 'percentage',
        'notes': draft.notes ?? '',
      };

      print('🔵 Draft data prepared:');
      print('🔵 - Customer: ${draftData['customer']}');
      print('🔵 - Items: ${(draftData['items'] as List).length}');
      print('🔵 - Payment: ${draftData['paymentMethod']}');

      EasyLoading.dismiss();

      print('🔵 Navigating to POS...');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PosScreen(resumeDraft: draftData),
        ),
      );

      print('🔵 Navigation completed');
    } catch (e) {
      print('🔴 Error in _resumeDraft: $e');
      EasyLoading.dismiss();
      AppToast.error('Failed to load draft: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Drafts'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDrafts,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _allDrafts.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 100),
            Center(
              child: Column(
                children: [
                  Icon(Icons.drafts, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No saved drafts',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pull down to refresh',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        )
            : ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: _allDrafts.length,
          itemBuilder: (context, index) {
            final draft = _allDrafts[index];
            final isRealDraft = draft.notes?.contains('[DRAFT:') ?? false;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: InkWell(
                onTap: () => _showDraftDetails(draft),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: isRealDraft
                            ? Colors.orange
                            : Colors.blueGrey,
                        child: Icon(
                          isRealDraft ? Icons.drafts : Icons.receipt,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              draft.orderNumber ?? 'Draft #${draft.id}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              draft.customer?.name ?? 'Unknown customer',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${draft.itemsCount ?? 0} items • '
                                  '${draft.orderDate ?? 'N/A'}',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '৳${draft.totalAmount ?? '0'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.grey,
                            size: 20,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}