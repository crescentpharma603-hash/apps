// ignore_for_file: constant_identifier_names
String? url =
    'https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io';
String baseUrl =
    'https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io';

final class NetworkConstants {
  NetworkConstants._();
  static const ACCEPT = "Accept";
  static const APP_KEY = "App-Key";
  static const ACCEPT_LANGUAGE = "Accept-Language";
  static const ACCEPT_LANGUAGE_VALUE = "pt";
  static const APP_KEY_VALUE = String.fromEnvironment("APP_KEY_VALUE");
  static const ACCEPT_TYPE = "application/json";
  static const AUTHORIZATION = "Authorization";
  static const CONTENT_TYPE = "content-Type";
}

final class Endpoints {
  Endpoints._();

  // Backend URL

  // Module 11: Targets
  static String deleteOrder(int orderId) => "/api/customer-orders/$orderId/";
  static String createTarget() => "/api/marketing/targets/";

  // Auth
  static String register() => "/auth/register/";
  static String signIn() => "/auth/login/";
  static String otpVerify() => "/auth/verify-otp/";
  static String resendOtp() => "/auth/send-otp/";
  static String login() => "/login";
  static String profile() => "/profile";
  static String patientStatistics() => "/patient-stats";
  static String logout() => "/logout";
  static String profileEdit() => "/profile/update";
  static String updateAvater() => "/profile/update-avatar";
  static String pasaUpdate() => "/update-password";
  static String forgotPassword() => "/auth/forgot-password/";
  static String forgetOtp() => "/verify_otp-otp";
  static String forgetChange() => "/auth/reset-password/";
  static String myShop() => "/vendors/shops";
  static String shopMe() => "/vendors/shops/me";
  static String getCities() => "/vendors/cities";
  static String addProduct() => "/products/products";
  static String getCategories() => "/products/categories";
  static String getSubcategories() => "/products/subcategories";
  static String getVendorProducts() => "/products/products/vendor";
  static String updateProduct(int id) => "/products/products/$id";
  static String deleteProduct(int id) => "/products/products/$id";
  static String getVendorOrders() => "/orders/vendor/orders/";
  static String getVendorOrderDetails(int id) => "/orders/vendor/orders/$id/";
  static String deleteVendorOrder(int id) => "/orders/vendor/orders/$id/";
  static String getWallet() => "/wallets/my-wallet/";
  static String getWalletTransactions() => "/wallets/transactions/";
  static String serviceProfile() => "/services/business-profiles";
  static String getRoles() => "/auth/roles/";
  static String getServiceCategories() => "/services/categories";
  static String serviceBookings() => "/services/bookings";
  static String deleteBooking(dynamic id) => "/services/bookings/$id";
  static String providerEarnings() => "/services/provider/total/earn";
  static String updateLocation() => "/core/update-location/";

  // Chat Endpoints
  static String getInbox() => "/core/chats/inbox/";
  static String createSession() => "/core/chats/sessions/";
  static String getChatMessages(dynamic sessionId) =>
      "/core/chats/messages?session_id=$sessionId";
  static String sendMessage() => "/core/chats/messages";
  static String chatWebSocket(dynamic sessionId, String token) =>
      "wss://server-damlookserver-1b8v6u-6d24ec-62-84-177-235.sslip.io/ws/chat/$sessionId/?token=$token";
  static String createInvoice() => "/core/chats/invoices";
  static String fcmToken() => "/auth/fcm-token/";
  static String broadcast() => "/public/broadcasts/";

  // Crescent Pharma Endpoints

  // Module 1: Auth & Profile
  static String mpoLogin() => "/api/auth/login/";
  static String refreshToken() => "/api/auth/refresh/";
  static String mpoProfile() => "/api/employees/profile/";

  // Module 2 & 11: Dashboard & Targets
  static String liveSalesCommission() =>
      "/api/marketing/reports/my-commission/";
  static String liveTargetBreakdown() =>
      "/api/marketing/reports/my-achievement/";
  static String consolidatedReport() => "/api/marketing/reports/consolidated/";

  // Module 3: Pharmacy Directory
  static String searchCustomers() => "/api/customers/";
  static String addPharmacy() => "/api/customers/";
  static String addCustomer() => "/api/customers/";

  // Module 4: Products & Inventory
  static String stockLevels() => "/api/stock-levels/";
  static String listProducts() => "/api/products/";
  static String productDetail(int id) => "/api/products/$id/";
  static String listWarehouses() => "/api/warehouses/";
  static String stockTransfers() => "/api/stock-transfers/";
  static String stockTransferDetail(int id) => "/api/stock-transfers/$id/";
  static String adjustStock() => "/api/stock-movements/adjust/";
  static String recordMovement() => "/api/stock-movements/record-movement/";

  // Module 5, 6, 7: POS, Bill Drafts, Booking
  static String createOrder() => "/api/customer-orders/";
  static String myOrders() => "/api/customer-orders/my-orders/";
  static String myDrafts() =>
      "/api/customer-orders/my-drafts/"; // ✅ NEW: Dedicated drafts endpoint

  // Module 8: Doctor Sample Distribution
  static String searchDoctors() => "/api/marketing/doctors/";
  static String addDoctor() => "/api/marketing/doctors/";
  static String issueDoctorSample() => "/api/marketing/doctor-samples/";
  static String mySampleDistribution() =>
      "/api/marketing/doctor-samples/my-samples/";

  // Module 9: Monthly Closing Sheet
  static String monthlyClosingSheet() =>
      "/api/marketing/reports/my-closing-sheet/";

  // Allowance Bills (TA/DA)
  static String allowanceBillGrid(int month, int year) =>
      "/api/allowance-bills/monthly-grid/?month=$month&year=$year";
  static String saveAllowanceSheet() => "/api/allowance-bills/save-sheet/";
  static String allowanceBillHistory() => "/api/allowance-bills/my-bills/";

  // Module 10: Attendance
  static String shiftCheckIn() => "/api/attendance/check-in/";
  static String shiftCheckOut(int id) => "/api/attendance/$id/check-out/";
  static String todayAttendance() => "/api/attendance/today/";
  static String attendanceSummary(int month, int year) =>
      "/api/attendance/my-summary/?month=$month&year=$year";
  static String officeLocations() => "/api/office-locations/";

  // Module 12: Live Location Tracking
  static String trackingLogin() => "/api/token/";
  static String myTrackingStatus() => "/api/tracking/my-status/";
  static String toggleTracking() => "/api/tracking/toggle/";
  static String sendGpsPing() => "/api/tracking/ping/";
  static String batchSyncTracking() => "/api/tracking/batch-sync/";
  static String routeHistory(int myUserId) => "/api/tracking/route/$myUserId/";

  static String updateProfile() => "/api/employees/{id}/";
  static String changePassword() => "/api/auth/change-password/";
  static String checkIn() => "/api/attendance/check-in/";
}
