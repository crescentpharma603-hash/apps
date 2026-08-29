class CustomerModel {
  int? id;
  String? customerCode;
  String? name;
  String? proprietorName;
  String? drugLicenseNumber;
  String? phone;
  String? address;
  String? currentBalance;
  String? creditLimit;

  CustomerModel(
      {this.id,
      this.customerCode,
      this.name,
      this.proprietorName,
      this.drugLicenseNumber,
      this.phone,
      this.address,
      this.currentBalance,
      this.creditLimit});

  CustomerModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    customerCode = json['customerCode'];
    name = json['name'];
    proprietorName = json['proprietorName'];
    drugLicenseNumber = json['drugLicenseNumber'];
    phone = json['phone'];
    address = json['address'];
    currentBalance = json['currentBalance'];
    creditLimit = json['creditLimit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['customerCode'] = customerCode;
    data['name'] = name;
    data['proprietorName'] = proprietorName;
    data['drugLicenseNumber'] = drugLicenseNumber;
    data['phone'] = phone;
    data['address'] = address;
    data['currentBalance'] = currentBalance;
    data['creditLimit'] = creditLimit;
    return data;
  }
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
}

class WarehouseModel {
  int? id;
  String? name;
  String? code;

  WarehouseModel({this.id, this.name, this.code});

  WarehouseModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    code = json['code'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['code'] = code;
    return data;
  }
}
