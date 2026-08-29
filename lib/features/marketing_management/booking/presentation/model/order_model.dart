class OrderModel {
  int? id;
  String? orderNumber;
  String? orderDate;
  String? status;
  String? paymentStatus;
  String? subtotal;
  String? taxAmount;
  String? totalAmount;
  String? paidAmount;
  OrderCustomer? customer;
  int? itemsCount;
  bool? isBranchBooking;
  String? bookingReferenceNumber;
  OrderDeliveryBranch? deliveryBranch;
  String? bookingNotes;

  OrderModel(
      {this.id,
      this.orderNumber,
      this.orderDate,
      this.status,
      this.paymentStatus,
      this.subtotal,
      this.taxAmount,
      this.totalAmount,
      this.paidAmount,
      this.customer,
      this.itemsCount,
      this.isBranchBooking,
      this.bookingReferenceNumber,
      this.deliveryBranch,
      this.bookingNotes});

  OrderModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    orderNumber = json['orderNumber'];
    orderDate = json['orderDate'];
    status = json['status'];
    paymentStatus = json['paymentStatus'];
    subtotal = json['subtotal'];
    taxAmount = json['taxAmount'];
    totalAmount = json['totalAmount'];
    paidAmount = json['paidAmount'];
    customer = json['customer'] != null
        ? OrderCustomer.fromJson(json['customer'])
        : null;
    itemsCount = json['itemsCount'];
    isBranchBooking = json['isBranchBooking'];
    bookingReferenceNumber = json['bookingReferenceNumber'];
    deliveryBranch = json['deliveryBranch'] != null
        ? OrderDeliveryBranch.fromJson(json['deliveryBranch'])
        : null;
    bookingNotes = json['bookingNotes'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['orderNumber'] = orderNumber;
    data['orderDate'] = orderDate;
    data['status'] = status;
    data['paymentStatus'] = paymentStatus;
    data['subtotal'] = subtotal;
    data['taxAmount'] = taxAmount;
    data['totalAmount'] = totalAmount;
    data['paidAmount'] = paidAmount;
    if (customer != null) {
      data['customer'] = customer!.toJson();
    }
    data['itemsCount'] = itemsCount;
    data['isBranchBooking'] = isBranchBooking;
    data['bookingReferenceNumber'] = bookingReferenceNumber;
    if (deliveryBranch != null) {
      data['deliveryBranch'] = deliveryBranch!.toJson();
    }
    data['bookingNotes'] = bookingNotes;
    return data;
  }
}

class OrderCustomer {
  int? id;
  String? name;

  OrderCustomer({this.id, this.name});

  OrderCustomer.fromJson(Map<String, dynamic> json) {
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

class OrderDeliveryBranch {
  int? id;
  String? name;

  OrderDeliveryBranch({this.id, this.name});

  OrderDeliveryBranch.fromJson(Map<String, dynamic> json) {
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
