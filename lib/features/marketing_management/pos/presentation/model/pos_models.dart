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

  WarehouseModel({
    this.id,
    this.name,
    this.code,
    this.address,
    this.contactNumber,
    this.isActive,
    this.totalProductsCount,
  });

  factory WarehouseModel.fromJson(Map<String, dynamic> json) {
    return WarehouseModel(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      address: json['address'],
      contactNumber: json['contactNumber'],
      isActive: json['isActive'],
      totalProductsCount: json['totalProductsCount'],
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
    return StockLevelModel(
      id: json['id'],
      batchNumber: json['batchNumber'] ?? json['batch_number'],
      mfgDate: json['mfgDate'] ?? json['mfg_date'],
      expiryDate: json['expiryDate'] ?? json['expiry_date'],
      quantity: json['quantity'] is int
          ? json['quantity']
          : int.tryParse(json['quantity']?.toString() ?? '0'),
      reservedQuantity: json['reservedQuantity'] ?? json['reserved_quantity'],
      availableQuantity: json['availableQuantity'] ?? json['available_quantity'],
      rackLocation: json['rackLocation'] ?? json['rack_location'],
      product: json['product'] != null
          ? ProductModel.fromJson(json['product'])
          : null,
      warehouse: json['warehouse'] != null
          ? WarehouseModel.fromJson(json['warehouse'])
          : null,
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