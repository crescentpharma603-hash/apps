import 'package:material_ui/material_ui.dart';

int? _parseOrderInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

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
    id = _parseOrderInt(json['id']);
    orderNumber = json['order_number']?.toString() ?? json['orderNumber']?.toString();
    orderDate = json['order_date']?.toString() ?? json['orderDate']?.toString();
    status = json['status']?.toString();
    paymentStatus = json['payment_status']?.toString() ?? json['paymentStatus']?.toString();
    paymentMethod = json['payment_method']?.toString() ?? json['paymentMethod']?.toString();
    subtotal = json['subtotal']?.toString();
    discountPercentage = json['discount_percentage']?.toString() ?? json['discountPercentage']?.toString();
    discountFlat = json['discount_flat']?.toString() ?? json['discountFlat']?.toString();
    taxAmount = json['tax_amount']?.toString() ?? json['taxAmount']?.toString();
    totalAmount = json['total_amount']?.toString() ?? json['totalAmount']?.toString();
    paidAmount = json['paid_amount']?.toString() ?? json['paidAmount']?.toString();
    notes = json['notes']?.toString();
    final rawCustomer = json['customer'];
    if (rawCustomer is Map) {
      customer = OrderCustomer.fromJson(Map<String, dynamic>.from(rawCustomer));
    } else {
      final customerId = _parseOrderInt(rawCustomer ?? json['customer_id'] ?? json['customerId']);
      if (customerId != null) {
        customer = OrderCustomer(
          id: customerId,
          name: json['customer_name']?.toString() ?? json['customerName']?.toString(),
        );
      }
    }
    itemsCount = _parseOrderInt(json['items_count'] ?? json['itemsCount']);

    final rawItems = json['items'];
    if (rawItems is List) {
      items = rawItems
          .whereType<Map>()
          .map((item) => OrderItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    isBranchBooking = json['is_branch_booking'] ?? json['isBranchBooking'];
    bookingReferenceNumber = json['booking_reference_number']?.toString() ?? json['bookingReferenceNumber']?.toString();
    final rawBranch = json['delivery_branch'] ?? json['deliveryBranch'];
    if (rawBranch is Map) {
      deliveryBranch = OrderDeliveryBranch.fromJson(Map<String, dynamic>.from(rawBranch));
    } else {
      final branchId = _parseOrderInt(rawBranch);
      if (branchId != null) {
        deliveryBranch = OrderDeliveryBranch(id: branchId);
      }
    }
    bookingNotes = json['booking_notes']?.toString() ?? json['bookingNotes']?.toString();
    shippingAddress = json['shipping_address']?.toString() ?? json['shippingAddress']?.toString();
    cancellationReason = json['cancellation_reason']?.toString() ?? json['cancellationReason']?.toString();
    createdByUsername = json['created_by_username']?.toString() ?? json['createdByUsername']?.toString();
    createdAt = json['created_at']?.toString() ?? json['createdAt']?.toString();
    updatedAt = json['updated_at']?.toString() ?? json['updatedAt']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['order_number'] = orderNumber;
    data['order_date'] = orderDate;
    data['status'] = status;
    data['payment_status'] = paymentStatus;
    data['payment_method'] = paymentMethod;
    data['subtotal'] = subtotal;
    data['discount_percentage'] = discountPercentage;
    data['discount_flat'] = discountFlat;
    data['tax_amount'] = taxAmount;
    data['total_amount'] = totalAmount;
    data['paid_amount'] = paidAmount;
    data['notes'] = notes;
    if (customer != null) data['customer'] = customer!.toJson();
    data['items_count'] = itemsCount;
    if (items != null) {
      data['items'] = items!.map((i) => i.toJson()).toList();
    }
    data['is_branch_booking'] = isBranchBooking;
    data['booking_reference_number'] = bookingReferenceNumber;
    if (deliveryBranch != null) {
      data['delivery_branch'] = deliveryBranch!.toJson();
    }
    data['booking_notes'] = bookingNotes;
    data['shipping_address'] = shippingAddress;
    data['cancellation_reason'] = cancellationReason;
    data['created_by_username'] = createdByUsername;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }

  // ✅ Status helpers for proper workflow
  bool get isDraft => status == 'DRAFT';
  bool get isPending => status == 'PENDING';
  bool get isConfirmed => status == 'CONFIRMED';
  bool get isProcessing => status == 'PROCESSING';
  bool get isShipped => status == 'SHIPPED';
  bool get isDelivered => status == 'DELIVERED';
  bool get isCancelled => status == 'CANCELLED';

  /// True once the CRM/back-office has confirmed the order.
  bool get isCrmConfirmed =>
      status == 'CONFIRMED' ||
      status == 'PROCESSING' ||
      status == 'SHIPPED' ||
      status == 'DELIVERED';

  String get displayStatus {
    switch (status) {
      case 'DRAFT':
        return 'Draft';
      case 'PENDING':
        return 'Pending (CRM)';
      case 'CONFIRMED':
        return 'Confirmed (CRM)';
      case 'PROCESSING':
        return 'Processing';
      case 'SHIPPED':
        return 'Shipped';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status ?? 'Unknown';
    }
  }

  Color get statusColor {
    switch (status) {
      case 'DRAFT':
        return Colors.grey;
      case 'PENDING':
        return Colors.orange;
      case 'CONFIRMED':
        return Colors.blue;
      case 'PROCESSING':
        return Colors.indigo;
      case 'SHIPPED':
        return Colors.teal;
      case 'DELIVERED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'DRAFT':
        return Icons.edit_note;
      case 'PENDING':
        return Icons.hourglass_empty;
      case 'CONFIRMED':
        return Icons.check_circle;
      case 'PROCESSING':
        return Icons.sync;
      case 'SHIPPED':
        return Icons.local_shipping_outlined;
      case 'DELIVERED':
        return Icons.local_shipping;
      case 'CANCELLED':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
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
    customerCode = json['customer_code'] ?? json['customerCode'];
    name = json['name'];
    proprietorName = json['proprietor_name'] ?? json['proprietorName'];
    phone = json['phone'];
    customerType = json['customer_type'] ?? json['customerType'];
    city = json['city'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['customer_code'] = customerCode;
    data['name'] = name;
    data['proprietor_name'] = proprietorName;
    data['phone'] = phone;
    data['customer_type'] = customerType;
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
    contactNumber = json['contact_number'] ?? json['contactNumber'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['code'] = code;
    data['address'] = address;
    data['contact_number'] = contactNumber;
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
    id = _parseOrderInt(json['id']);
    final rawProduct = json['product'];
    if (rawProduct is Map) {
      product = OrderItemProduct.fromJson(Map<String, dynamic>.from(rawProduct));
    } else {
      final prodId = _parseOrderInt(rawProduct ?? json['product_id'] ?? json['productId']);
      if (prodId != null) {
        product = OrderItemProduct(
          id: prodId,
          name: json['product_name']?.toString() ?? json['productName']?.toString(),
        );
      }
    }
    final rawWarehouse = json['warehouse'];
    if (rawWarehouse is Map) {
      warehouse = OrderItemWarehouse.fromJson(Map<String, dynamic>.from(rawWarehouse));
    } else {
      final whId = _parseOrderInt(rawWarehouse ?? json['warehouse_id'] ?? json['warehouseId']);
      if (whId != null) {
        warehouse = OrderItemWarehouse(
          id: whId,
          name: json['warehouse_name']?.toString() ?? json['warehouseName']?.toString(),
        );
      }
    }
    batchNumber = json['batch_number']?.toString() ?? json['batchNumber']?.toString();
    quantity = _parseOrderInt(json['quantity']);
    unitPrice = json['unit_price']?.toString() ?? json['unitPrice']?.toString();
    vatPercentage = json['vat_percentage']?.toString() ?? json['vatPercentage']?.toString();
    discountPercentage = json['discount_percentage']?.toString() ?? json['discountPercentage']?.toString();
    totalPrice = json['total_price']?.toString() ?? json['totalPrice']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    if (product != null) data['product'] = product!.toJson();
    if (warehouse != null) data['warehouse'] = warehouse!.toJson();
    data['batch_number'] = batchNumber;
    data['quantity'] = quantity;
    data['unit_price'] = unitPrice;
    data['vat_percentage'] = vatPercentage;
    data['discount_percentage'] = discountPercentage;
    data['total_price'] = totalPrice;
    return data;
  }

  // Helper getters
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
    genericName = json['generic_name'] ?? json['genericName'];
    uniqueId = json['unique_id'] ?? json['uniqueId'];
    unit = json['unit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['generic_name'] = genericName;
    data['unique_id'] = uniqueId;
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