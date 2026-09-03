class CustomerModel {
  int? id;
  String? customerCode;
  String? name;
  String? proprietorName;
  String? drugLicenseNo;  // ✅ Changed from drugLicenseNumber
  String? phone;
  String? address;
  String? customerType;  // ✅ Added
  String? city;          // ✅ Added
  String? currentBalance;
  String? creditLimit;
  bool? isActive;        // ✅ Added

  CustomerModel({
    this.id,
    this.customerCode,
    this.name,
    this.proprietorName,
    this.drugLicenseNo,  // ✅ Changed
    this.phone,
    this.address,
    this.customerType,   // ✅ Added
    this.city,           // ✅ Added
    this.currentBalance,
    this.creditLimit,
    this.isActive,       // ✅ Added
  });

  CustomerModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    customerCode = json['customerCode'];
    name = json['name'];
    proprietorName = json['proprietorName'];
    drugLicenseNo = json['drugLicenseNo'];  // ✅ Changed
    phone = json['phone'];
    address = json['address'];
    customerType = json['customerType'];    // ✅ Added
    city = json['city'];                    // ✅ Added
    currentBalance = json['currentBalance'];
    creditLimit = json['creditLimit'];
    isActive = json['isActive'];            // ✅ Added
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['customerCode'] = customerCode;
    data['name'] = name;
    data['proprietorName'] = proprietorName;
    data['drugLicenseNo'] = drugLicenseNo;  // ✅ Changed
    data['phone'] = phone;
    data['address'] = address;
    data['customerType'] = customerType;    // ✅ Added
    data['city'] = city;                    // ✅ Added
    data['currentBalance'] = currentBalance;
    data['creditLimit'] = creditLimit;
    data['isActive'] = isActive;            // ✅ Added
    return data;
  }

  // ✅ ADD THESE - CRITICAL FOR DROPDOWNS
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
  String? vatPercentage;
  int? totalStock;
  ProductCategory? category;

  ProductModel(
      {this.id,
      this.name,
      this.genericName,
      this.uniqueId,
      this.unit,
      this.sellingPrice,
      this.vatPercentage,
      this.totalStock,
      this.category});

  ProductModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    genericName = json['genericName'];
    uniqueId = json['uniqueId'];
    unit = json['unit'];
    sellingPrice = json['sellingPrice'];
    vatPercentage = json['vatPercentage'];
    totalStock = json['totalStock'];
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

  // ✅ ADD THESE TWO METHODS - CRITICAL FOR DROPDOWNS
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WarehouseModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
