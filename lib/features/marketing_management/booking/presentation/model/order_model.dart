class OrderModel {
  int? id;
  String? orderNumber;
  String? orderDate;
  String? status;
  String? paymentStatus;
  String? paymentMethod;
  String? subtotal;
  String? discountPercentage;
  String? discountFlat;
  String? taxAmount;
  String? totalAmount;
  String? paidAmount;
  String? notes;
  OrderCustomer? customer;
  int? itemsCount;
  List<OrderItem>? items;
  bool? isBranchBooking;
  String? bookingReferenceNumber;
  OrderDeliveryBranch? deliveryBranch;
  String? bookingNotes;
  String? shippingAddress;
  String? cancellationReason;
  String? createdByUsername;
  String? createdAt;
  String? updatedAt;

  OrderModel({
    this.id,
    this.orderNumber,
    this.orderDate,
    this.status,
    this.paymentStatus,
    this.paymentMethod,
    this.subtotal,
    this.discountPercentage,
    this.discountFlat,
    this.taxAmount,
    this.totalAmount,
    this.paidAmount,
    this.notes,
    this.customer,
    this.itemsCount,
    this.items,
    this.isBranchBooking,
    this.bookingReferenceNumber,
    this.deliveryBranch,
    this.bookingNotes,
    this.shippingAddress,
    this.cancellationReason,
    this.createdByUsername,
    this.createdAt,
    this.updatedAt,
  });

  OrderModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    orderNumber = json['orderNumber'];
    orderDate = json['orderDate'];
    status = json['status'];
    paymentStatus = json['paymentStatus'];
    paymentMethod = json['paymentMethod'];
    subtotal = json['subtotal'];
    discountPercentage = json['discountPercentage'];
    discountFlat = json['discountFlat'];
    taxAmount = json['taxAmount'];
    totalAmount = json['totalAmount'];
    paidAmount = json['paidAmount'];
    notes = json['notes'];
    customer = json['customer'] != null
        ? OrderCustomer.fromJson(json['customer'])
        : null;
    itemsCount = json['itemsCount'];

    if (json['items'] != null) {
      items = (json['items'] as List)
          .map((item) => OrderItem.fromJson(item))
          .toList();
    }

    isBranchBooking = json['isBranchBooking'];
    bookingReferenceNumber = json['bookingReferenceNumber'];
    deliveryBranch = json['deliveryBranch'] != null
        ? OrderDeliveryBranch.fromJson(json['deliveryBranch'])
        : null;
    bookingNotes = json['bookingNotes'];
    shippingAddress = json['shippingAddress'];
    cancellationReason = json['cancellationReason'];
    createdByUsername = json['createdByUsername'];
    createdAt = json['createdAt'];
    updatedAt = json['updatedAt'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['orderNumber'] = orderNumber;
    data['orderDate'] = orderDate;
    data['status'] = status;
    data['paymentStatus'] = paymentStatus;
    data['paymentMethod'] = paymentMethod;
    data['subtotal'] = subtotal;
    data['discountPercentage'] = discountPercentage;
    data['discountFlat'] = discountFlat;
    data['taxAmount'] = taxAmount;
    data['totalAmount'] = totalAmount;
    data['paidAmount'] = paidAmount;
    data['notes'] = notes;
    if (customer != null) data['customer'] = customer!.toJson();
    data['itemsCount'] = itemsCount;
    if (items != null) {
      data['items'] = items!.map((i) => i.toJson()).toList();
    }
    data['isBranchBooking'] = isBranchBooking;
    data['bookingReferenceNumber'] = bookingReferenceNumber;
    if (deliveryBranch != null) {
      data['deliveryBranch'] = deliveryBranch!.toJson();
    }
    data['bookingNotes'] = bookingNotes;
    data['shippingAddress'] = shippingAddress;
    data['cancellationReason'] = cancellationReason;
    data['createdByUsername'] = createdByUsername;
    data['createdAt'] = createdAt;
    data['updatedAt'] = updatedAt;
    return data;
  }
}

class OrderCustomer {
  int? id;
  String? customerCode;
  String? name;
  String? proprietorName;
  String? phone;
  String? customerType;
  String? city;
  String? address;

  OrderCustomer({
    this.id,
    this.customerCode,
    this.name,
    this.proprietorName,
    this.phone,
    this.customerType,
    this.city,
    this.address,
  });

  OrderCustomer.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    customerCode = json['customerCode'];
    name = json['name'];
    proprietorName = json['proprietorName'];
    phone = json['phone'];
    customerType = json['customerType'];
    city = json['city'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['customerCode'] = customerCode;
    data['name'] = name;
    data['proprietorName'] = proprietorName;
    data['phone'] = phone;
    data['customerType'] = customerType;
    data['city'] = city;
    data['address'] = address;
    return data;
  }
}

class OrderDeliveryBranch {
  int? id;
  String? name;
  String? code;
  String? address;
  String? contactNumber;

  OrderDeliveryBranch({
    this.id,
    this.name,
    this.code,
    this.address,
    this.contactNumber,
  });

  OrderDeliveryBranch.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    code = json['code'];
    address = json['address'];
    contactNumber = json['contactNumber'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['code'] = code;
    data['address'] = address;
    data['contactNumber'] = contactNumber;
    return data;
  }
}

class OrderItem {
  int? id;
  OrderItemProduct? product;
  OrderItemWarehouse? warehouse;
  String? batchNumber;
  int? quantity;
  String? unitPrice;
  String? vatPercentage;
  String? discountPercentage;
  String? totalPrice;

  OrderItem({
    this.id,
    this.product,
    this.warehouse,
    this.batchNumber,
    this.quantity,
    this.unitPrice,
    this.vatPercentage,
    this.discountPercentage,
    this.totalPrice,
  });

  OrderItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    product = json['product'] != null
        ? OrderItemProduct.fromJson(json['product'])
        : null;
    warehouse = json['warehouse'] != null
        ? OrderItemWarehouse.fromJson(json['warehouse'])
        : null;
    batchNumber = json['batchNumber'];
    quantity = json['quantity'];
    unitPrice = json['unitPrice'];
    vatPercentage = json['vatPercentage'];
    discountPercentage = json['discountPercentage'];
    totalPrice = json['totalPrice'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    if (product != null) data['product'] = product!.toJson();
    if (warehouse != null) data['warehouse'] = warehouse!.toJson();
    data['batchNumber'] = batchNumber;
    data['quantity'] = quantity;
    data['unitPrice'] = unitPrice;
    data['vatPercentage'] = vatPercentage;
    data['discountPercentage'] = discountPercentage;
    data['totalPrice'] = totalPrice;
    return data;
  }

  // Helper getters for easy access
  String? get productName => product?.name;
  int? get productId => product?.id;
}

class OrderItemProduct {
  int? id;
  String? name;
  String? genericName;
  String? uniqueId;
  String? unit;

  OrderItemProduct({
    this.id,
    this.name,
    this.genericName,
    this.uniqueId,
    this.unit,
  });

  OrderItemProduct.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    genericName = json['genericName'];
    uniqueId = json['uniqueId'];
    unit = json['unit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['genericName'] = genericName;
    data['uniqueId'] = uniqueId;
    data['unit'] = unit;
    return data;
  }
}

class OrderItemWarehouse {
  int? id;
  String? name;
  String? code;
  String? address;

  OrderItemWarehouse({
    this.id,
    this.name,
    this.code,
    this.address,
  });

  OrderItemWarehouse.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    code = json['code'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['code'] = code;
    data['address'] = address;
    return data;
  }
}