class CustomerModel {
  int? id;
  String? customerCode;
  String? name;
  String? proprietorName;
  String? drugLicenseNo;
  String? drugLicenseExpiryDate;
  String? tradeLicenseNo;
  String? phone;
  String? email;
  String? address;
  String? customerType;
  String? city;
  String? currentBalance;
  String? creditLimit;
  bool? isActive;

  CustomerModel({
    this.id,
    this.customerCode,
    this.name,
    this.proprietorName,
    this.drugLicenseNo,
    this.drugLicenseExpiryDate,
    this.tradeLicenseNo,
    this.phone,
    this.email,
    this.address,
    this.customerType,
    this.city,
    this.currentBalance,
    this.creditLimit,
    this.isActive,
  });

  CustomerModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    customerCode = json['customerCode'] ?? json['customer_code'];
    name = json['name'];
    proprietorName = json['proprietorName'] ?? json['proprietor_name'];
    drugLicenseNo = json['drugLicenseNo'] ?? json['drug_license_no'];
    drugLicenseExpiryDate = json['drugLicenseExpiryDate'] ?? json['drug_license_expiry_date'];
    tradeLicenseNo = json['tradeLicenseNo'] ?? json['trade_license_no'];
    phone = json['phone'];
    email = json['email'];
    address = json['address'];
    customerType = json['customerType'] ?? json['customer_type'];
    city = json['city'];
    currentBalance = json['currentBalance']?.toString() ?? json['current_balance']?.toString();
    creditLimit = json['creditLimit']?.toString() ?? json['credit_limit']?.toString();
    isActive = json['isActive'] ?? json['is_active'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['customerCode'] = customerCode;
    data['name'] = name;
    data['proprietorName'] = proprietorName;
    data['drugLicenseNo'] = drugLicenseNo;
    data['drugLicenseExpiryDate'] = drugLicenseExpiryDate;
    data['tradeLicenseNo'] = tradeLicenseNo;
    data['phone'] = phone;
    data['email'] = email;
    data['address'] = address;
    data['customerType'] = customerType;
    data['city'] = city;
    data['currentBalance'] = currentBalance;
    data['creditLimit'] = creditLimit;
    data['isActive'] = isActive;
    return data;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomerModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class ProductModel {
  int? id;
  String? name;
  String? genericName;
  String? uniqueId;
  String? unit;
  String? sellingPrice;
  String? tpPrice;  // ✅ NEW: Trade Price
  String? mrpPrice; // ✅ NEW: Maximum Retail Price
  String? vatPercentage;
  int? totalStock;
  ProductCategory? category;

  ProductModel({
    this.id,
    this.name,
    this.genericName,
    this.uniqueId,
    this.unit,
    this.sellingPrice,
    this.tpPrice,
    this.mrpPrice,
    this.vatPercentage,
    this.totalStock,
    this.category,
  });

  ProductModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    genericName = json['genericName'];
    uniqueId = json['uniqueId'];
    unit = json['unit'];
    sellingPrice = json['sellingPrice']?.toString();
    tpPrice = json['tpPrice']?.toString() ?? json['tp_price']?.toString();
    mrpPrice = json['mrpPrice']?.toString() ?? json['mrp_price']?.toString();
    vatPercentage = json['vatPercentage']?.toString();
    totalStock = json['totalStock'] is int
        ? json['totalStock']
        : int.tryParse(json['totalStock']?.toString() ?? '0');
    category = json['category'] != null
        ? ProductCategory.fromJson(json['category'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['genericName'] = genericName;
    data['uniqueId'] = uniqueId;
    data['unit'] = unit;
    data['sellingPrice'] = sellingPrice;
    data['tpPrice'] = tpPrice;
    data['mrpPrice'] = mrpPrice;
    data['vatPercentage'] = vatPercentage;
    data['totalStock'] = totalStock;
    if (category != null) {
      data['category'] = category!.toJson();
    }
    return data;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class ProductCategory {
  int? id;
  String? name;

  ProductCategory({this.id, this.name});

  ProductCategory.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    return data;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductCategory && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class WarehouseModel {
  final int? id;
  final String? name;
  final String? code;
  final String? address;
  final String? contactNumber;
  final bool? isActive;
  final int? totalProductsCount;
  final bool isOwnerWarehouse;

  WarehouseModel({
    this.id,
    this.name,
    this.code,
    this.address,
    this.contactNumber,
    this.isActive,
    this.totalProductsCount,
    this.isOwnerWarehouse = false,
  });

  static bool parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  factory WarehouseModel.fromJson(Map<String, dynamic> json) {
    return WarehouseModel(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      address: json['address'],
      contactNumber: json['contactNumber'],
      isActive: json['isActive'],
      totalProductsCount: json['totalProductsCount'],
      isOwnerWarehouse: parseBool(
        json['isOwnerWarehouse'] ?? json['is_owner_warehouse'],
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WarehouseModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// ✅ NEW: Stock Level Model
class StockLevelModel {
  final int? id;
  final String? batchNumber;
  final String? mfgDate;
  final String? expiryDate;
  final int? quantity;
  final int? reservedQuantity;
  final int? availableQuantity;
  final String? rackLocation;
  final ProductModel? product;
  final WarehouseModel? warehouse;

  StockLevelModel({
    this.id,
    this.batchNumber,
    this.mfgDate,
    this.expiryDate,
    this.quantity,
    this.reservedQuantity,
    this.availableQuantity,
    this.rackLocation,
    this.product,
    this.warehouse,
  });

  factory StockLevelModel.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '');
    }

    ProductModel? parsedProduct;
    final rawProduct = json['product'];
    if (rawProduct is Map) {
      parsedProduct = ProductModel.fromJson(Map<String, dynamic>.from(rawProduct));
    } else {
      final prodId = parseInt(rawProduct ?? json['productId'] ?? json['product_id']);
      if (prodId != null) {
        parsedProduct = ProductModel(
          id: prodId,
          name: json['productName']?.toString() ?? json['product_name']?.toString(),
        );
      }
    }

    WarehouseModel? parsedWarehouse;
    final rawWarehouse = json['warehouse'];
    if (rawWarehouse is Map) {
      parsedWarehouse = WarehouseModel.fromJson(Map<String, dynamic>.from(rawWarehouse));
    } else {
      final whId = parseInt(rawWarehouse ?? json['warehouseId'] ?? json['warehouse_id']);
      if (whId != null) {
        parsedWarehouse = WarehouseModel(
          id: whId,
          name: json['warehouseName']?.toString() ?? json['warehouse_name']?.toString(),
          isOwnerWarehouse: WarehouseModel.parseBool(
            json['warehouseIsOwnerWarehouse'] ??
                json['warehouse_is_owner_warehouse'] ??
                json['isOwnerWarehouse'] ??
                json['is_owner_warehouse'],
          ),
        );
      }
    }

    final qty = parseInt(json['quantity']) ?? 0;
    final reserved = parseInt(json['reservedQuantity'] ?? json['reserved_quantity']) ?? 0;
    final available = parseInt(json['availableQuantity'] ?? json['available_quantity']) ??
        (qty - reserved).clamp(0, qty);

    return StockLevelModel(
      id: parseInt(json['id']),
      batchNumber: json['batchNumber']?.toString() ?? json['batch_number']?.toString(),
      mfgDate: json['mfgDate']?.toString() ?? json['mfg_date']?.toString(),
      expiryDate: json['expiryDate']?.toString() ?? json['expiry_date']?.toString(),
      quantity: qty,
      reservedQuantity: reserved,
      availableQuantity: available,
      rackLocation: json['rackLocation']?.toString() ?? json['rack_location']?.toString(),
      product: parsedProduct,
      warehouse: parsedWarehouse,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StockLevelModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}