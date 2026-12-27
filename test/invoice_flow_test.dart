import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:marketing_apps/common_wigdets/app_toast.dart';
import 'package:marketing_apps/features/marketing_management/booking/presentation/model/order_model.dart';
import 'package:marketing_apps/features/marketing_management/pos/presentation/model/pos_models.dart';

void main() {
  group('POS invoice parsing & toast safety', () {
    test('OrderModel.fromJson handles nested maps and integer IDs safely', () {
      final order = OrderModel.fromJson({
        'id': '42',
        'order_number': 'INV/2026/001',
        'customer': 15,
        'customer_name': 'SKS Pharma',
        'delivery_branch': 3,
        'items_count': '2',
        'subtotal': 500,
        'total_amount': '475.00',
        'items': [
          {
            'id': 1,
            'product': 99,
            'product_name': 'Napa Extra',
            'warehouse': 2,
            'warehouse_name': 'Main Office',
            'batch_number': 'B-101',
            'quantity': 5.0,
            'unit_price': 100,
            'total_price': 500,
          },
        ],
      });

      expect(order.id, 42);
      expect(order.orderNumber, 'INV/2026/001');
      expect(order.customer?.id, 15);
      expect(order.customer?.name, 'SKS Pharma');
      expect(order.deliveryBranch?.id, 3);
      expect(order.itemsCount, 2);
      expect(order.items?.length, 1);
      expect(order.items?.first.product?.id, 99);
      expect(order.items?.first.warehouse?.id, 2);
      expect(order.items?.first.quantity, 5);
    });

    test('StockLevelModel.fromJson handles int product/warehouse IDs', () {
      final stock = StockLevelModel.fromJson({
        'id': 10,
        'product': 7,
        'product_name': 'Paracetamol',
        'warehouse': 4,
        'warehouse_name': 'Dhaka Office',
        'batch_number': 'B-202',
        'quantity': '20',
        'reserved_quantity': 5,
      });

      expect(stock.id, 10);
      expect(stock.product?.id, 7);
      expect(stock.warehouse?.id, 4);
      expect(stock.warehouse?.name, 'Dhaka Office');
      expect(stock.quantity, 20);
      expect(stock.availableQuantity, 15);
      expect(stock.warehouse?.isOwnerWarehouse, isFalse);
    });

    test('WarehouseModel.fromJson parses isOwnerWarehouse in camelCase and snake_case', () {
      final godown = WarehouseModel.fromJson({
        'id': 1,
        'name': 'Godown Stock',
        'isOwnerWarehouse': true,
      });
      final office = WarehouseModel.fromJson({
        'id': 2,
        'name': 'Office Sales Warehouse',
        'is_owner_warehouse': false,
      });

      expect(godown.isOwnerWarehouse, isTrue);
      expect(office.isOwnerWarehouse, isFalse);
    });

    test('OrderModel status helpers distinguish Pending vs CRM Confirmed states', () {
      final pending = OrderModel.fromJson({'id': 1, 'status': 'PENDING'});
      final confirmed = OrderModel.fromJson({'id': 2, 'status': 'CONFIRMED'});
      final processing = OrderModel.fromJson({'id': 3, 'status': 'PROCESSING'});
      final shipped = OrderModel.fromJson({'id': 4, 'status': 'SHIPPED'});
      final delivered = OrderModel.fromJson({'id': 5, 'status': 'DELIVERED'});
      final cancelled = OrderModel.fromJson({'id': 6, 'status': 'CANCELLED'});

      expect(pending.isPending, isTrue);
      expect(pending.isCrmConfirmed, isFalse);
      expect(pending.displayStatus, 'Pending (CRM)');

      expect(confirmed.isConfirmed, isTrue);
      expect(confirmed.isCrmConfirmed, isTrue);
      expect(confirmed.displayStatus, 'Confirmed (CRM)');

      expect(processing.isProcessing, isTrue);
      expect(processing.isCrmConfirmed, isTrue);
      expect(shipped.isShipped, isTrue);
      expect(shipped.isCrmConfirmed, isTrue);
      expect(delivered.isDelivered, isTrue);
      expect(delivered.isCrmConfirmed, isTrue);

      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.isCrmConfirmed, isFalse);
    });

    testWidgets('AppToast rapid consecutive calls do not throw', (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  AppToast.error('First error');
                  AppToast.error('Second error');
                  AppToast.success('Success after error');
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      expect(find.text('Success after error'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Success after error'), findsNothing);
    });
  });
}
