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

class StockTransferModel {
  final int id;
  final String transferNumber;
  final WarehouseModel fromWarehouse;
  final WarehouseModel toWarehouse;
  final String transferDate;
  final String status;
  final String transferredBy;
  final String? notes;
  final List<StockTransferItemModel> items;

  const StockTransferModel({
    required this.id,
    required this.transferNumber,
    required this.fromWarehouse,
    required this.toWarehouse,
    required this.transferDate,
    required this.status,
    required this.transferredBy,
    required this.notes,
    required this.items,
  });

  factory StockTransferModel.fromJson(Map<String, dynamic> json) {
    final from = json['from_warehouse'] ?? json['fromWarehouse'] ?? {};
    final to = json['to_warehouse'] ?? json['toWarehouse'] ?? {};
    final rawItems = json['items'] as List? ?? const [];

    return StockTransferModel(
      id: _asInt(json['id']),
      transferNumber: (json['transfer_number'] ?? json['transferNumber'] ?? '').toString(),
      fromWarehouse: WarehouseModel.fromJson(Map<String, dynamic>.from(from as Map)),
      toWarehouse: WarehouseModel.fromJson(Map<String, dynamic>.from(to as Map)),
      transferDate: (json['transfer_date'] ?? json['transferDate'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      transferredBy: (json['transferred_by_username'] ?? json['transferredByUsername'] ?? '').toString(),
      notes: json['notes']?.toString(),
      items: rawItems
          .whereType<Map>()
          .map((item) => StockTransferItemModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}

class StockTransferItemModel {
  final int id;
  final int productId;
  final String productName;
  final String batchNumber;
  final int quantity;

  const StockTransferItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.batchNumber,
    required this.quantity,
  });

  factory StockTransferItemModel.fromJson(Map<String, dynamic> json) {
    final product = json['product'] is Map ? json['product'] as Map : const {};
    return StockTransferItemModel(
      id: _asInt(json['id']),
      productId: _asInt(product['id'] ?? json['product_id']),
      productName: (product['name'] ?? json['product_name'] ?? '').toString(),
      batchNumber: (json['batch_number'] ?? json['batchNumber'] ?? '').toString(),
      quantity: _asInt(json['quantity']),
    );
  }
}

int _asInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
