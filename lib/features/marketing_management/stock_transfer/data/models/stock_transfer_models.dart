// 1. Warehouse Model
class WarehouseModel {
  final int id;
  final String name;
  final String code;
  final bool isOwnerWarehouse;

  WarehouseModel({
    required this.id,
    required this.name,
    required this.code,
    required this.isOwnerWarehouse,
  });

  factory WarehouseModel.fromJson(Map<String, dynamic> json) {
    return WarehouseModel(
      id: json['id'],
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      isOwnerWarehouse: json['isOwnerWarehouse'] ?? json['is_owner_warehouse'] ?? false,
    );
  }
}

// 2. Stock Level (Batch & Product) Model
class StockLevelModel {
  final int id;
  final String batchNumber;
  final int availableQuantity;
  final String? expiryDate;
  final int productId;
  final String productName;

  StockLevelModel({
    required this.id,
    required this.batchNumber,
    required this.availableQuantity,
    this.expiryDate,
    required this.productId,
    required this.productName,
  });

  factory StockLevelModel.fromJson(Map<String, dynamic> json) {
    final product = json['product'] ?? {};
    return StockLevelModel(
      id: json['id'],
      batchNumber: json['batchNumber'] ?? json['batch_number'] ?? '',
      availableQuantity: json['availableQuantity'] ?? json['available_quantity'] ?? 0,
      expiryDate: json['expiryDate'] ?? json['expiry_date'],
      productId: product['id'] ?? 0,
      productName: product['name'] ?? '',
    );
  }
}

// 3. Stock Transfer Request Payload
class TransferItemPayload {
  final int productId;
  final String batchNumber;
  final int quantity;

  TransferItemPayload({
    required this.productId,
    required this.batchNumber,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'batch_number': batchNumber,
    'quantity': quantity,
  };
}

class CreateTransferRequest {
  final int fromWarehouseId;
  final int toWarehouseId;
  final String transferDate; // YYYY-MM-DD
  final String notes;
  final List<TransferItemPayload> items;

  CreateTransferRequest({
    required this.fromWarehouseId,
    required this.toWarehouseId,
    required this.transferDate,
    required this.notes,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
    'from_warehouse_id': fromWarehouseId,
    'to_warehouse_id': toWarehouseId,
    'transfer_date': transferDate,
    'notes': notes,
    'items': items.map((e) => e.toJson()).toList(),
  };
}
