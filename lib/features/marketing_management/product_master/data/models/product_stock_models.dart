class CategoryModel {
  final int id;
  final String name;
  final String? code;
  final int? parent;

  CategoryModel({
    required this.id,
    required this.name,
    this.code,
    this.parent,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString(),
      parent: json['parent'] is int ? json['parent'] : int.tryParse(json['parent']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'parent': parent,
      };
}

class ProductMasterModel {
  final int id;
  final String name;
  final String? genericName;
  final String? uniqueId;
  final String? description;
  final String unit;
  final String? size;
  final String? purchasePrice;
  final String? sellingPrice;
  final String? tpPrice;
  final String? mrpPrice;
  final String? vatPercentage;
  final int minStockLevel;
  final int maxStockLevel;
  final String? drugRegistrationNumber;
  final String? barcode;
  final bool requiresPrescription;
  final String? storageCondition;
  final String? imageUrl;
  final bool isActive;
  final int totalStock;
  final String? createdAt;
  final String? updatedAt;
  final CategoryModel? category;

  ProductMasterModel({
    required this.id,
    required this.name,
    this.genericName,
    this.uniqueId,
    this.description,
    this.unit = 'Box',
    this.size,
    this.purchasePrice,
    this.sellingPrice,
    this.tpPrice,
    this.mrpPrice,
    this.vatPercentage,
    this.minStockLevel = 0,
    this.maxStockLevel = 0,
    this.drugRegistrationNumber,
    this.barcode,
    this.requiresPrescription = false,
    this.storageCondition,
    this.imageUrl,
    this.isActive = true,
    this.totalStock = 0,
    this.createdAt,
    this.updatedAt,
    this.category,
  });

  factory ProductMasterModel.fromJson(Map<String, dynamic> json) {
    return ProductMasterModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      genericName: json['genericName']?.toString() ?? json['generic_name']?.toString(),
      uniqueId: json['uniqueId']?.toString() ?? json['unique_id']?.toString(),
      description: json['description']?.toString(),
      unit: json['unit']?.toString() ?? 'Box',
      size: json['size']?.toString(),
      purchasePrice: json['purchasePrice']?.toString() ?? json['purchase_price']?.toString(),
      sellingPrice: json['sellingPrice']?.toString() ?? json['selling_price']?.toString(),
      tpPrice: json['tpPrice']?.toString() ?? json['tp_price']?.toString(),
      mrpPrice: json['mrpPrice']?.toString() ?? json['mrp_price']?.toString(),
      vatPercentage: json['vatPercentage']?.toString() ?? json['vat_percentage']?.toString(),
      minStockLevel: json['minStockLevel'] is int
          ? json['minStockLevel']
          : int.tryParse(json['minStockLevel']?.toString() ?? '0') ?? 0,
      maxStockLevel: json['maxStockLevel'] is int
          ? json['maxStockLevel']
          : int.tryParse(json['maxStockLevel']?.toString() ?? '0') ?? 0,
      drugRegistrationNumber:
          json['drugRegistrationNumber']?.toString() ?? json['drug_registration_number']?.toString(),
      barcode: json['barcode']?.toString(),
      requiresPrescription: json['requiresPrescription'] ?? json['requires_prescription'] ?? false,
      storageCondition: json['storageCondition']?.toString() ?? json['storage_condition']?.toString(),
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString(),
      isActive: json['isActive'] ?? json['is_active'] ?? true,
      totalStock: json['totalStock'] is int
          ? json['totalStock']
          : int.tryParse(json['totalStock']?.toString() ?? '0') ?? 0,
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
      updatedAt: json['updatedAt']?.toString() ?? json['updated_at']?.toString(),
      category: json['category'] != null ? CategoryModel.fromJson(json['category']) : null,
    );
  }
}

class StockWarehouseModel {
  final int id;
  final String name;
  final String? code;
  final String? address;
  final bool isOwnerWarehouse;

  StockWarehouseModel({
    required this.id,
    required this.name,
    this.code,
    this.address,
    this.isOwnerWarehouse = false,
  });

  factory StockWarehouseModel.fromJson(Map<String, dynamic> json) {
    return StockWarehouseModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString(),
      address: json['address']?.toString(),
      isOwnerWarehouse: json['isOwnerWarehouse'] ?? json['is_owner_warehouse'] ?? false,
    );
  }
}

class BatchStockLevelModel {
  final int id;
  final String batchNumber;
  final String? mfgDate;
  final String? expiryDate;
  final int quantity;
  final int reservedQuantity;
  final int availableQuantity;
  final String? rackLocation;
  final ProductMasterModel? product;
  final StockWarehouseModel? warehouse;

  BatchStockLevelModel({
    required this.id,
    required this.batchNumber,
    this.mfgDate,
    this.expiryDate,
    this.quantity = 0,
    this.reservedQuantity = 0,
    this.availableQuantity = 0,
    this.rackLocation,
    this.product,
    this.warehouse,
  });

  factory BatchStockLevelModel.fromJson(Map<String, dynamic> json) {
    return BatchStockLevelModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      batchNumber: json['batchNumber']?.toString() ?? json['batch_number']?.toString() ?? '',
      mfgDate: json['mfgDate']?.toString() ?? json['mfg_date']?.toString(),
      expiryDate: json['expiryDate']?.toString() ?? json['expiry_date']?.toString(),
      quantity: json['quantity'] is int ? json['quantity'] : int.tryParse(json['quantity']?.toString() ?? '0') ?? 0,
      reservedQuantity: json['reservedQuantity'] is int
          ? json['reservedQuantity']
          : int.tryParse(json['reservedQuantity']?.toString() ?? '0') ?? 0,
      availableQuantity: json['availableQuantity'] is int
          ? json['availableQuantity']
          : int.tryParse(json['availableQuantity']?.toString() ?? '0') ?? 0,
      rackLocation: json['rackLocation']?.toString() ?? json['rack_location']?.toString(),
      product: json['product'] != null ? ProductMasterModel.fromJson(json['product']) : null,
      warehouse: json['warehouse'] != null ? StockWarehouseModel.fromJson(json['warehouse']) : null,
    );
  }
}

class LowStockProductModel {
  final int id;
  final String name;
  final String? genericName;
  final String? uniqueId;
  final String unit;
  final String? size;
  final String? tpPrice;
  final String? mrpPrice;
  final String? sellingPrice;
  final int totalStock;
  final int minStockLevel;
  final int deficit;

  LowStockProductModel({
    required this.id,
    required this.name,
    this.genericName,
    this.uniqueId,
    this.unit = 'Box',
    this.size,
    this.tpPrice,
    this.mrpPrice,
    this.sellingPrice,
    this.totalStock = 0,
    this.minStockLevel = 0,
    this.deficit = 0,
  });

  factory LowStockProductModel.fromJson(Map<String, dynamic> json) {
    return LowStockProductModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      genericName: json['genericName']?.toString() ?? json['generic_name']?.toString(),
      uniqueId: json['uniqueId']?.toString() ?? json['unique_id']?.toString(),
      unit: json['unit']?.toString() ?? 'Box',
      size: json['size']?.toString(),
      tpPrice: json['tpPrice']?.toString() ?? json['tp_price']?.toString(),
      mrpPrice: json['mrpPrice']?.toString() ?? json['mrp_price']?.toString(),
      sellingPrice: json['sellingPrice']?.toString() ?? json['selling_price']?.toString(),
      totalStock: json['totalStock'] is int
          ? json['totalStock']
          : int.tryParse(json['totalStock']?.toString() ?? '0') ?? 0,
      minStockLevel: json['minStockLevel'] is int
          ? json['minStockLevel']
          : int.tryParse(json['minStockLevel']?.toString() ?? '0') ?? 0,
      deficit: json['deficit'] is int ? json['deficit'] : int.tryParse(json['deficit']?.toString() ?? '0') ?? 0,
    );
  }
}
