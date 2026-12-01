import 'package:material_ui/material_ui.dart';

// -- MODELS --

class SellerAccount {
  final String id;
  final String name;
  double commissionEarned;
  double totalSales;

  SellerAccount({required this.id, required this.name, this.commissionEarned = 0.0, this.totalSales = 0.0});
}

class InvoiceItem {
  final String productId;
  final String productName;
  final double unitPrice;
  int quantity;
  double discount;
  double tax;

  InvoiceItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    this.quantity = 1,
    this.discount = 0.0,
    this.tax = 0.0,
  });

  double get totalPrice => (unitPrice * quantity) - discount + tax;
}

class Invoice {
  final String id;
  final DateTime date;
  final List<InvoiceItem> items;
  final double totalAmount;
  final bool isDraft;
  final String clientId;

  Invoice({
    required this.id,
    required this.date,
    required this.items,
    required this.totalAmount,
    this.isDraft = false,
    required this.clientId,
  });
}

class ProductBooking {
  final String id;
  final String branchName;
  final String productName;
  final int quantity;
  final DateTime bookingDate;

  ProductBooking({
    required this.id,
    required this.branchName,
    required this.productName,
    required this.quantity,
    required this.bookingDate,
  });
}

class SampleDistribution {
  final String id;
  final String recipientName;
  final String profession;
  final String productName;
  final int quantity;
  final DateTime distributionDate;

  SampleDistribution({
    required this.id,
    required this.recipientName,
    required this.profession,
    required this.productName,
    required this.quantity,
    required this.distributionDate,
  });
}

class DailyCollection {
  final DateTime date;
  final double amount;
  final String receivedBy;

  DailyCollection({required this.date, required this.amount, required this.receivedBy});
}

// -- PROVIDER --

class MarketingProvider extends ChangeNotifier {
  bool _isGpsTrackingActive = false;

  bool get isGpsTrackingActive => _isGpsTrackingActive;

  set isGpsTrackingActive(bool value) {
    _isGpsTrackingActive = value;
    notifyListeners();
  }

  // ✅ ENHANCED: Track attendance per shift
  final Map<int, int?> _shiftAttendanceIds = {}; // shift number -> attendance ID
  final Map<int, bool> _shiftCheckedInStatus = {}; // shift number -> checked in status

  // Get attendance ID for specific shift
  int? getAttendanceIdForShift(int shiftNumber) => _shiftAttendanceIds[shiftNumber];

  // Check if specific shift is checked in
  bool isShiftCheckedIn(int shiftNumber) => _shiftCheckedInStatus[shiftNumber] ?? false;

  // Set attendance ID for specific shift
  void setAttendanceIdForShift(int shiftNumber, int? id) {
    _shiftAttendanceIds[shiftNumber] = id;
    notifyListeners();
  }

  // Set checked-in status for specific shift
  void setShiftCheckedInStatus(int shiftNumber, bool status) {
    _shiftCheckedInStatus[shiftNumber] = status;
    notifyListeners();
  }

  // Legacy (for backward compatibility)
  int? currentAttendanceId;

  void setCurrentAttendanceId(int id) {
    currentAttendanceId = id;
    notifyListeners();
  }

  // Seller State
  SellerAccount currentSeller = SellerAccount(id: 'S101', name: 'John Doe', commissionEarned: 1500, totalSales: 35000);
  String? _checkoutReason;
  String? get checkoutReason => _checkoutReason;

  void setCheckoutReason(String reason) {
    _checkoutReason = reason;
    notifyListeners();
  }

  void clearCheckoutReason() {
    _checkoutReason = null;
    notifyListeners();
  }

  // Invoices & POS State
  List<Invoice> drafts = [];
  List<Invoice> completedInvoices = [];

  // Current POS session
  List<InvoiceItem> currentPosCart = [];
  String? currentPosClientId;

  // Bookings & Samples
  List<ProductBooking> bookings = [];
  List<SampleDistribution> sampleDistributions = [];

  // Collections (For closing sheet)
  List<DailyCollection> collections = [];

  // Legacy variables
  double overallSalesAchieved = 15000.0;
  double overallSalesTarget = 20000.0;
  String selectedShift = 'Morning Shift (9 AM - 5 PM)';
  bool isCheckedIn = false;
  String checkInTime = '';
  double individualSalesAchieved = 12450.0;
  double individualSalesTarget = 15000.0;
  double teamSalesAchieved = 85200.0;
  double teamSalesTarget = 100000.0;
  List<dynamic> productTargets = [];
  List<dynamic> recentDiscounts = [];

  // ACTIONS

  void toggleGpsTracking() {
    isGpsTrackingActive = !isGpsTrackingActive;
    notifyListeners();
  }

  // POS Actions
  void addToCart(InvoiceItem item) {
    currentPosCart.add(item);
    notifyListeners();
  }

  void removeFromCart(InvoiceItem item) {
    currentPosCart.remove(item);
    notifyListeners();
  }

  void clearCart() {
    currentPosCart.clear();
    currentPosClientId = null;
    notifyListeners();
  }

  double get cartTotal {
    return currentPosCart.fold(0, (sum, item) => sum + item.totalPrice);
  }

  void saveDraft() {
    if (currentPosCart.isEmpty) return;
    drafts.add(Invoice(
      id: 'DRAFT-${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      items: List.from(currentPosCart),
      totalAmount: cartTotal,
      isDraft: true,
      clientId: currentPosClientId ?? 'Walk-in',
    ));
    clearCart();
  }

  void finalizeInvoice() {
    if (currentPosCart.isEmpty) return;
    final total = cartTotal;
    completedInvoices.add(Invoice(
      id: 'INV-${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      items: List.from(currentPosCart),
      totalAmount: total,
      isDraft: false,
      clientId: currentPosClientId ?? 'Walk-in',
    ));

    currentSeller.totalSales += total;
    currentSeller.commissionEarned += (total * 0.05);

    clearCart();
  }

  void resumeDraft(Invoice draft) {
    drafts.remove(draft);
    currentPosCart = List.from(draft.items);
    currentPosClientId = draft.clientId;
    notifyListeners();
  }

  // Booking Actions
  void addBooking(ProductBooking booking) {
    bookings.add(booking);
    notifyListeners();
  }

  // Sample Actions
  void addSampleDistribution(SampleDistribution sample) {
    sampleDistributions.add(sample);
    notifyListeners();
  }

  // Collection Actions
  void addCollection(DailyCollection collection) {
    collections.add(collection);
    notifyListeners();
  }

  // --- LEGACY METHODS ---
  void setShift(String shift) {
    selectedShift = shift;
    notifyListeners();
  }

  void toggleCheckIn() {
    isCheckedIn = !isCheckedIn;
    if (isCheckedIn) {
      checkInTime = 'Checked In at 09:02 AM';
    } else {
      checkInTime = 'Checked Out at 05:05 PM';
    }
    notifyListeners();
  }

  void assignAmountTarget(double amount) {
    overallSalesTarget += amount;
    individualSalesTarget += amount;
    notifyListeners();
  }

  void assignProductTarget(String name, double target) {
    productTargets.add({'name': name, 'target': target});
    notifyListeners();
  }

  void applyDiscount(String client, String type, double value) {
    recentDiscounts.insert(0, {'client': client, 'type': type, 'value': value, 'date': DateTime.now()});
    notifyListeners();
  }
}