# 📘 Crescent Pharma Mobile App — Complete Handover Documentation

**Project:** Crescent Pharma MPO Mobile Application  
**Version:** 2.0 (Production Release)  
**Last Updated:** September 14, 2026  
**Status:** Production Ready  
**Framework:** Flutter 3.41.3 | Dart 3.6+ | Django 6.1 Backend  


---

## 📑 Table of Contents

1. [Project Overview](#1-project-overview)
2. [Recent Major Changes (September 2026)](#2-recent-major-changes-september-2026)
3. [Technical Architecture](#3-technical-architecture)
4. [Complete Project Structure](#4-complete-project-structure)
5. [Data Models Reference](#5-data-models-reference)
6. [Feature Modules Deep Dive](#6-feature-modules-deep-dive)
7. [Backend API Integration](#7-backend-api-integration)
8. [State Management Patterns](#8-state-management-patterns)
9. [Storage Strategy](#9-storage-strategy)
10. [Background Services](#10-background-services)
11. [Authentication & Security](#11-authentication--security)
12. [Navigation & Routing](#12-navigation--routing)
13. [Theme & Design System](#13-theme--design-system)
14. [Business Rules & Calculations](#14-business-rules--calculations)
15. [Known Issues & Bug Tracker](#15-known-issues--bug-tracker)
16. [Recent Bug Fixes](#16-recent-bug-fixes)
17. [Testing Strategy](#17-testing-strategy)
18. [Development Environment Setup](#18-development-environment-setup)
19. [Build & Deployment](#19-build--deployment)
20. [Performance Optimization](#20-performance-optimization)
21. [Security Best Practices](#21-security-best-practices)
22. [Code Style & Conventions](#22-code-style--conventions)
23. [Critical Code Patterns](#23-critical-code-patterns)
24. [Troubleshooting Guide](#24-troubleshooting-guide)
25. [Monitoring & Logging](#25-monitoring--logging)
26. [Future Roadmap](#26-future-roadmap)
27. [Appendices](#27-appendices)

---

## 1. Project Overview

### 1.1 What is this App?

The **Crescent Pharma Mobile App** is a comprehensive field force management application built for **MPOs (Medical Promotion Officers)** of Crescent Pharma. It enables sales representatives to manage their daily field operations including customer visits, order creation, sample distribution, attendance tracking, and performance monitoring.

### 1.2 Target Users

| User Type | Role | Primary Features | Access Level |
|-----------|------|------------------|--------------|
| **MPO** | Field sales staff (primary) | POS, Attendance, Samples, Booking, Tracking | Full mobile app |
| **Sales Manager** | Regional managers | View reports, create targets, manage stock | Django admin only |
| **Admin Staff** | System administrators | Create offices, batches, users | Django admin only |
| **Warehouse Staff** | Inventory management | Stock management | Django admin only |

### 1.3 Core Business Problems Solved

| Problem | Solution | Impact |
|---------|----------|--------|
| Manual order entry in field | Digital POS billing with instant invoice generation | 90% time savings, error reduction |
| Sample distribution tracking | Digital doctor sample recording with SMP codes | Complete audit trail |
| Attendance fraud | GPS-validated check-in with area name tracking | Eliminated proxy attendance |
| Performance tracking | Live commission dashboard & target tracking | Real-time motivation |
| Field location monitoring | Background GPS tracking with route history | Manager visibility |
| Cross-branch product requests | Branch booking system (BKG codes) | Inter-branch coordination |
| Monthly reconciliation | Automated closing sheet with daily timeline | Instant monthly reports |
| Customer management | Digital customer database with order history | Better customer insights |

---

## 2. Recent Major Changes (September 2026)

### 🎯 Summary of Recent Work

This section documents all significant changes made in September 2026 to improve the app's reliability, functionality, and user experience.

### 2.1 Attendance System Overhaul

**Files Modified:**
- `lib/features/marketing_management/attendance/presentation/attendance_screen.dart`
- `lib/features/marketing_management/attendance/presentation/model/attendance_models.dart`
- `lib/features/marketing_management/attendance/data/rx.dart`
- `lib/provider/marketing_provider.dart`

**Key Changes:**

#### ✅ Removed Geofence Restriction
- **Before:** Users could only check in within 500m of office
- **After:** Users can check in from anywhere
- **Reason:** Business requirement change - MPOs work in the field
- **Implementation:** Removed `_validateGeofence` logic, backend still receives GPS coordinates for tracking

#### ✅ Fixed Memory Leaks
- **Problem:** Stream subscriptions never cancelled, causing memory leaks
- **Solution:** Added `StreamSubscription` tracking variables and proper `dispose()` cleanup
- **Impact:** App no longer crashes on navigation

#### ✅ Fixed setState After Dispose Errors
- **Problem:** Async callbacks calling setState on disposed widgets
- **Solution:** Added `mounted` checks before every `setState()` call
- **Files:** All async methods in attendance screen

#### ✅ Multi-Shift Support
- **Feature:** Users can now check in/out for both Morning and Evening shifts on the same day
- **Implementation:**
  - Enhanced `TodayAttendanceModel` with `getRecordByShift(int shiftNumber)`
  - Added `isShiftCheckedIn(int shiftNumber)` and `isShiftCompleted(int shiftNumber)`
  - Created separate UI cards for each shift
  - Provider tracks per-shift attendance IDs and status
- **UI:** Two independent shift cards with sun/moon icons

#### ✅ Checkout Confirmation Dialog
- **Feature:** Prevents accidental checkouts
- **Shows:** Time worked, check-in time, location name
- **Requires:** Explicit confirmation before checkout
- **Optional:** Reason field for checkout

#### ✅ Location Area Name
- **Feature:** Sends human-readable area name instead of just "GPS Location"
- **Implementation:** Uses `geocoding` package for reverse geocoding
- **Example:** "Dhanmondi, Dhaka" instead of coordinates
- **Fields:** `check_in_location_name` and `check_out_location_name`

### 2.2 Authentication & Session Management

**Files Modified:**
- `lib/networks/dio/dio.dart`
- `lib/networks/dio/token_interceptor.dart`
- `lib/main.dart`

**Key Changes:**

#### ✅ Persistent Login
- **Problem:** App logged out on restart because Dio lost Authorization header
- **Solution:**
  - Load saved token from GetStorage on app start
  - Inject token into Dio headers in `create()` method
  - Check `kKeyIsLoggedIn` in main.dart for routing

#### ✅ Token Interceptor Improvements
- **Problem:** Aggressive logout on minor network issues
- **Solution:**
  - Ignore network timeouts and connection errors
  - Skip auth endpoints to prevent infinite loops
  - Only logout if refresh token completely fails
  - Added retry count tracking per request

#### ✅ Persistent Routing
- **Problem:** App always opened to login screen
- **Solution:** Check `appData.read(kKeyIsLoggedIn)` in main.dart and route accordingly

### 2.3 POS & Invoice System

**Files Modified:**
- `lib/features/marketing_management/pos/presentation/pos_screen.dart`
- `lib/features/marketing_management/pos/presentation/model/pos_models.dart`
- `lib/features/marketing_management/pos/data/rx.dart`
- `lib/features/marketing_management/booking/data/rx.dart`
- `lib/features/marketing_management/booking/presentation/model/order_model.dart`
- `lib/networks/endpoints.dart`

**Key Changes:**

#### ✅ Proper Draft Workflow
- **Before:** Used `[DRAFT:timestamp]` marker in notes field (hack)
- **After:** Use proper `as_draft: true` flag
- **Endpoints:**
  - `POST /api/customer-orders/` with `as_draft: true` → Creates draft
  - `POST /api/customer-orders/` with `as_draft: false` → Creates invoice
  - `GET /api/customer-orders/my-drafts/` → Fetches only drafts
  - `GET /api/customer-orders/my-orders/` → Fetches all orders

#### ✅ Auto Batch & Warehouse Selection
- **Feature:** Automatically fetches available stock when product is selected
- **API:** `GET /api/stock-levels/?product={id}`
- **UI:** Dropdown showing "Batch (Warehouse - Stock Quantity)"
- **Validation:** Prevents adding more than available stock
- **Shows:** Expiry date, rack location, available quantity

#### ✅ TP/MRP Price Selection
- **Feature:** Users can choose between Trade Price (TP) and Maximum Retail Price (MRP)
- **UI:** Two selectable cards showing both prices
- **Implementation:**
  - Added `tpPrice` and `mrpPrice` fields to `ProductModel`
  - Added `priceType` field to `_PosCartItem`
  - Dynamic unit price calculation based on selection
  - Sends `priceType` in order items

#### ✅ Removed Redundant Warehouse Dropdown
- **Reason:** Warehouse now auto-selected based on stock availability
- **Impact:** Cleaner UI, less confusion

#### ✅ Fixed Dropdown Overflow
- **Problem:** Long batch numbers caused 120px overflow
- **Solution:**
  - Added `isExpanded: true` to dropdown
  - Wrapped text in `Flexible` widget
  - Added `maxLines: 1` with ellipsis
  - Used `selectedItemBuilder` for compact selected view

### 2.4 GPS Tracking

**Files Modified:**
- `lib/features/marketing_management/tracking/presentation/gps_tracking_screen.dart`
- `lib/services/background_location_service.dart`

**Key Changes:**

#### ✅ Fixed "API Key Required" Error
- **Problem:** CartoDB tile server rejecting requests
- **Solution:** Switched to OpenStreetMap tiles with proper User-Agent
- **Implementation:**
  - Changed URL to `https://tile.openstreetmap.org/{z}/{x}/{y}.png`
  - Added custom `_CustomTileProvider` with headers
  - Set `userAgentPackageName: 'com.example.marketing_apps'`

#### ✅ Enhanced Map UI
- **Features Added:**
  - Route polyline visualization
  - Start/end markers (green/red)
  - Current location with pulse effect
  - Stats bar showing points, distance, date
  - My location FAB button
  - Professional status indicators

### 2.5 Data Models

**New Models:**
- `StockLevelModel` - Represents product stock in warehouse
- `AttendanceRecord` - Individual attendance record with shift info

**Enhanced Models:**
- `ProductModel` - Added `tpPrice` and `mrpPrice`
- `OrderModel` - Added status helpers (`isDraft`, `isPending`, `displayStatus`, etc.)
- `TodayAttendanceModel` - Added multi-shift support methods
- `AttendanceRecord` - Added `shiftName`, `isActive`, `isCompleted` helpers

---

## 3. Technical Architecture

### 3.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Flutter App                          │
│  ┌──────────────────────────────────────────────────┐  │
│  │              Presentation Layer                   │  │
│  │  - Screens (StatefulWidget)                       │  │
│  │  - Widgets (Reusable components)                  │  │
│  │  - Provider (State management)                    │  │
│  └──────────────────────────────────────────────────┘  │
│                         ↓                               │
│  ┌──────────────────────────────────────────────────┐  │
│  │              Business Logic Layer                 │  │
│  │  - Rx Classes (Reactive streams)                  │  │
│  │  - Models (Data structures)                       │  │
│  │  - Services (Background tasks)                    │  │
│  └──────────────────────────────────────────────────┘  │
│                         ↓                               │
│  ┌──────────────────────────────────────────────────┐  │
│  │              Data Layer                           │  │
│  │  - Dio (HTTP client)                              │  │
│  │  - GetStorage (Local storage)                     │  │
│  │  - SharedPreferences (Background service)         │  │
│  └──────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│              Django REST API Backend                    │
│  - REST Framework (API endpoints)                       │
│  - PostgreSQL (Database)                                │
│  - JWT Authentication                                   │
│  - Admin Panel (Django Admin)                           │
└─────────────────────────────────────────────────────────┘
```

### 3.2 State Management

**Pattern:** Provider + RxDart (BehaviorSubject)

**Why this combination:**
- **Provider:** Simple, built-in Flutter state management for UI state
- **RxDart:** Powerful stream manipulation for API responses
- **BehaviorSubject:** Caches last value, perfect for form data

**Example Flow:**
```dart
// 1. Define Rx class
class GetProductsRx extends RxResponseInt<List<ProductModel>> {
  ValueStream<List<ProductModel>> get getProductsData => dataFetcher.stream;
  
  Future<void> fetchProducts({String? searchQuery}) async {
    Response response = await getHttp(Endpoints.listProducts());
    final parsed = (response.data['data'] as List)
        .map((e) => ProductModel.fromJson(e))
        .toList();
    handleSuccessWithReturn(parsed); // Emits to stream
  }
}

// 2. Register singleton
GetProductsRx getProductsRx = GetProductsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<ProductModel>>(),
);

// 3. Use in widget
StreamBuilder<List<ProductModel>>(
  stream: getProductsRx.getProductsData,
  builder: (context, snapshot) {
    final products = snapshot.data ?? [];
    return ListView(...);
  },
)
```

### 3.3 Dependency Injection

**Pattern:** GetIt (Service Locator)

**File:** `lib/helpers/di.dart`

```dart
final getIt = GetIt.instance;

Future<void> diSetup() async {
  // Storage
  getIt.registerSingleton<GetStorage>(GetStorage());
  
  // Network
  getIt.registerSingleton<Dio>(DioSingleton.instance.dio);
  
  // Providers
  getIt.registerFactory(() => MarketingProvider());
}

// Access anywhere
final storage = getIt<GetStorage>();
```

---

## 4. Complete Project Structure

```
lib/
├── main.dart                          # App entry point
├── app.dart                           # App configuration
│
├── constants/
│   ├── app_constants.dart            # Global constants, keys
│   └── app_colors.dart               # Color palette
│
├── helpers/
│   ├── di.dart                       # GetIt dependency injection
│   └── validators.dart               # Form validation helpers
│
├── networks/
│   ├── api_acess.dart                # Singleton Rx registrations
│   ├── endpoints.dart                # All API endpoints
│   ├── rx_base.dart                  # Base Rx class
│   └── dio/
│       ├── dio.dart                  # Dio singleton
│       ├── token_interceptor.dart    # JWT refresh logic
│       ├── internet_interceptor.dart # Connectivity check
│       └── log.dart                  # Request logging
│
├── provider/
│   ├── marketing_provider.dart       # Main state provider
│   └── app_models.dart               # Shared models
│
├── route/
│   ├── app_pages.dart                # Route definitions
│   └── app_routes.dart               # Route names
│
├── services/
│   └── background_location_service.dart  # GPS tracking
│
├── common_wigdets/
│   ├── app_toast.dart                # Toast notifications
│   ├── custom_theme.dart             # Theme provider
│   └── loading_widget.dart           # Loading indicators
│
└── features/
    ├── auth/
    │   └── login/
    │       ├── data/
    │       │   └── rx.dart           # Login Rx
    │       └── presentation/
    │           ├── login_screen.dart
    │           └── model/
    │               └── login_model.dart
    │
    ├── marketing_management/
    │   ├── dashboard/                # Home screen with metrics
    │   ├── pos/                      # Point of Sale
    │   │   ├── data/
    │   │   │   └── rx.dart           # Stock levels Rx
    │   │   └── presentation/
    │   │       ├── pos_screen.dart   # Main POS screen
    │   │       ├── drafts_screen.dart
    │   │       └── model/
    │   │           └── pos_models.dart  # ProductModel, StockLevelModel
    │   │
    │   ├── booking/                  # Order management
    │   │   ├── data/
    │   │   │   └── rx.dart           # Order Rx classes
    │   │   └── presentation/
    │   │       ├── order_tracking_screen.dart
    │   │       └── model/
    │   │           └── order_model.dart  # OrderModel with status helpers
    │   │
    │   ├── attendance/               # Check-in/out
    │   │   ├── data/
    │   │   │   └── rx.dart           # Attendance Rx
    │   │   └── presentation/
    │   │       ├── attendance_screen.dart  # Multi-shift UI
    │   │       └── model/
    │   │           └── attendance_models.dart  # Multi-shift support
    │   │
    │   ├── distribution/             # Sample distribution
    │   ├── closing/                  # Monthly closing sheet
    │   ├── tracking/                 # GPS tracking
    │   │   ├── data/
    │   │   │   └── rx.dart
    │   │   └── presentation/
    │   │       └── gps_tracking_screen.dart  # Map with OSM tiles
    │   │
    │   ├── target_tracking/          # Sales targets
    │   └── reporting/                # Reports & analytics
    │
    └── profile/                      # User profile
```

---

## 5. Data Models Reference

### 5.1 Core Models

#### ProductModel
```dart
class ProductModel {
  int? id;
  String? name;
  String? genericName;
  String? uniqueId;
  String? unit;
  String? sellingPrice;
  String? tpPrice;        // ✅ NEW: Trade Price
  String? mrpPrice;       // ✅ NEW: Maximum Retail Price
  String? vatPercentage;
  int? totalStock;
  ProductCategory? category;
  
  // Helper methods
  double get tpPriceValue => double.tryParse(tpPrice ?? '0') ?? 0;
  double get mrpPriceValue => double.tryParse(mrpPrice ?? '0') ?? 0;
}
```

#### StockLevelModel (NEW)
```dart
class StockLevelModel {
  int? id;
  String? batchNumber;
  String? mfgDate;
  String? expiryDate;
  int? quantity;
  int? reservedQuantity;
  int? availableQuantity;
  String? rackLocation;
  ProductModel? product;
  WarehouseModel? warehouse;
  
  // Used in POS for auto batch selection
}
```

#### OrderModel
```dart
class OrderModel {
  int? id;
  String? orderNumber;
  String? status;  // DRAFT, PENDING, CONFIRMED, DELIVERED, CANCELLED
  String? paymentStatus;
  // ... other fields
  
  // ✅ Status helpers
  bool get isDraft => status == 'DRAFT';
  bool get isPending => status == 'PENDING';
  bool get isConfirmed => status == 'CONFIRMED';
  bool get isDelivered => status == 'DELIVERED';
  bool get isCancelled => status == 'CANCELLED';
  
  String get displayStatus {
    switch (status) {
      case 'DRAFT': return 'Draft';
      case 'PENDING': return 'Pending Approval';
      case 'CONFIRMED': return 'Confirmed';
      case 'DELIVERED': return 'Delivered';
      case 'CANCELLED': return 'Cancelled';
      default: return status ?? 'Unknown';
    }
  }
  
  Color get statusColor { ... }
  IconData get statusIcon { ... }
}
```

#### AttendanceRecord
```dart
class AttendanceRecord {
  int? id;
  int? shift;  // 1 = Morning, 2 = Evening
  String? checkInTime;
  String? checkOutTime;
  String? checkInLocationName;  // ✅ Area name from geocoding
  String? checkOutLocationName;
  // ... other fields
  
  // ✅ Helpers
  String get shiftName {
    switch (shift) {
      case 1: return 'Morning Shift';
      case 2: return 'Evening Shift';
      default: return 'Shift $shift';
    }
  }
  
  bool get isActive => checkInTime != null && checkOutTime == null;
  bool get isCompleted => checkInTime != null && checkOutTime != null;
}
```

#### TodayAttendanceModel
```dart
class TodayAttendanceModel {
  String? date;
  bool? hasCheckedIn;
  List<AttendanceRecord>? records;
  
  // ✅ Multi-shift support
  AttendanceRecord? getRecordByShift(int shiftNumber) {
    return records?.firstWhere((r) => r.shift == shiftNumber);
  }
  
  AttendanceRecord? get morningShift => getRecordByShift(1);
  AttendanceRecord? get eveningShift => getRecordByShift(2);
  
  bool isShiftCheckedIn(int shiftNumber) {
    final record = getRecordByShift(shiftNumber);
    return record != null && record.isActive;
  }
  
  bool isShiftCompleted(int shiftNumber) {
    final record = getRecordByShift(shiftNumber);
    return record != null && record.isCompleted;
  }
}
```

---

## 6. Feature Modules Deep Dive

### 6.1 Attendance Module

**Location:** `lib/features/marketing_management/attendance/`

**Key Features:**
- ✅ Multi-shift support (Morning + Evening)
- ✅ GPS-based check-in from anywhere
- ✅ Reverse geocoding for area names
- ✅ Hold-to-confirm button (1.5 seconds)
- ✅ Checkout confirmation with time worked
- ✅ Monthly summary with present/late/absent days

**Data Flow:**
```
User holds button → Get GPS position → Reverse geocode to area name
    ↓
POST /api/attendance/check-in/ with {shift, latitude, longitude, check_in_location_name}
    ↓
Backend creates AttendanceRecord
    ↓
UI updates to show "Checked In" status
```

**UI Components:**
- `_buildShiftCards()` - Two shift cards (Morning/Evening)
- `_buildShiftCard()` - Individual shift card with status
- `HoldToConfirmButton` - Animated hold button
- `_showCheckoutConfirmationDialog()` - Confirmation with time worked

### 6.2 POS Module

**Location:** `lib/features/marketing_management/pos/`

**Key Features:**
- ✅ Customer search and selection
- ✅ Product search with auto stock fetch
- ✅ TP/MRP price type selection
- ✅ Auto batch/warehouse selection from stock levels
- ✅ Item-level and order-level discounts
- ✅ VAT calculation
- ✅ Draft saving with `as_draft: true`
- ✅ Invoice generation with `as_draft: false`
- ✅ Beautiful receipt dialog

**Data Flow:**
```
1. Select customer
2. Search product → Fetch stock levels for that product
3. Select price type (TP or MRP)
4. Select batch from dropdown (shows warehouse + quantity)
5. Enter quantity (validated against available stock)
6. Add to cart
7. Apply discounts (item or order level)
8. Generate invoice → POST with as_draft: false
9. Show receipt dialog
```

**Critical Logic:**
```dart
// Auto-fetch stock when product selected
void _selectProduct(ProductModel product) async {
  await getStockLevelsRx.fetchStockLevels(productId: product.id);
  _stockSubscription = getStockLevelsRx.getStockLevels.listen((stockLevels) {
    setState(() {
      _availableStock = stockLevels;
      _selectedStock = stockLevels.first; // Auto-select first
      _selectedWarehouse = _selectedStock?.warehouse;
    });
  });
}

// Dynamic price based on selection
double get unitPrice {
  if (priceType == 'TP') {
    return double.tryParse(product.tpPrice ?? '0.0') ?? 0.0;
  } else if (priceType == 'MRP') {
    return double.tryParse(product.mrpPrice ?? '0.0') ?? 0.0;
  }
  return double.tryParse(product.sellingPrice ?? '0.0') ?? 0.0;
}
```

### 6.3 Order Management Module

**Location:** `lib/features/marketing_management/booking/`

**Key Features:**
- ✅ Draft workflow with proper API flags
- ✅ Order tracking screen
- ✅ Status visualization (Draft → Pending → Confirmed → Delivered)
- ✅ Cancellation reason tracking
- ✅ Order details view

**Status Workflow:**
```
DRAFT (as_draft: true)
  ↓ (User submits)
PENDING (as_draft: false)
  ↓ (Admin approves in Django admin)
CONFIRMED (stock deducted)
  ↓ (Warehouse delivers)
DELIVERED
  ↓ (If cancelled)
CANCELLED (with reason)
```

**API Endpoints:**
- `POST /api/customer-orders/` - Create order (draft or invoice)
- `GET /api/customer-orders/my-drafts/` - Fetch drafts only
- `GET /api/customer-orders/my-orders/` - Fetch all orders
- `GET /api/customer-orders/{id}/` - Order details
- `DELETE /api/customer-orders/{id}/` - Delete draft

### 6.4 GPS Tracking Module

**Location:** `lib/features/marketing_management/tracking/`

**Key Features:**
- ✅ Background GPS service
- ✅ OpenStreetMap tiles (no API key required)
- ✅ Route visualization with polyline
- ✅ Start/end markers
- ✅ Current location with pulse effect
- ✅ Stats bar (points, distance, date)
- ✅ Route history by date

**Background Service:**
```dart
// lib/services/background_location_service.dart
@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  // Read token from SharedPreferences (isolate-safe)
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  
  // Create Dio instance
  final dio = Dio(BaseOptions(
    baseUrl: 'https://...',
    headers: {'Authorization': 'Bearer $token'},
  ));
  
  // Stream GPS updates
  Geolocator.getPositionStream(
    locationSettings: LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 100,
    ),
  ).listen((Position position) async {
    await dio.post('/api/tracking/ping/', data: {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'timestamp': DateTime.now().toIso8601String(),
    });
  });
}
```

**Map Implementation:**
```dart
flutter_map.FlutterMap(
  options: flutter_map.MapOptions(
    initialCenter: center,
    initialZoom: 15.0,
  ),
  children: [
    // OpenStreetMap tiles (no API key)
    flutter_map.TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.marketing_apps',
    ),
    
    // Route polyline
    if (_routePoints.isNotEmpty)
      flutter_map.PolylineLayer(
        polylines: [
          flutter_map.Polyline(
            points: _routePoints,
            strokeWidth: 4.0,
            color: primaryColor.withOpacity(0.8),
          ),
        ],
      ),
    
    // Current location marker with pulse
    flutter_map.MarkerLayer(
      markers: [
        flutter_map.Marker(
          point: currentLocation,
          child: Stack(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Icon(Icons.navigation, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    ),
  ],
)
```

### 6.5 Monthly Closing Sheet

**Location:** `lib/features/marketing_management/closing/`

**Key Features:**
- ✅ Monthly sales summary
- ✅ Daily timeline with cumulative totals
- ✅ Target achievement tracking
- ✅ Collection efficiency metrics
- ✅ Ledger entries
- ✅ Doctor samples distributed
- ✅ GPS field visits count

**API Response Structure:**
```json
{
  "mpoId": 6,
  "employeeId": "EMP-0078",
  "territory": "Dhaka Zone",
  "month": 9,
  "year": 2026,
  "summary": {
    "totalMonthlySales": "25000.00",
    "totalMonthlyCollections": "20000.00",
    "totalMarketDue": "5000.00",
    "targetAmount": "500000.00",
    "achievementPercentage": 5.0,
    "collectionEfficiencyPercentage": 80.0,
    "gpsFieldVisits": 45,
    "totalSamplesDistributed": 120
  },
  "dailyTimeline": [
    {
      "date": "2026-09-01",
      "dayName": "Tuesday",
      "dailySalesAmount": "5000.00",
      "cumulativeSalesAmount": "5000.00",
      "invoicesCount": 2,
      "invoices": [...]
    }
  ],
  "ledgerEntries": [...],
  "doctorSamples": [...],
  "chemistDues": [...]
}
```

**Note:** If all values show 0.00, it means:
- No orders have been confirmed yet (all are PENDING)
- Admin needs to approve orders in Django admin
- Once confirmed, data will populate automatically

---

## 7. Backend API Integration

### 7.1 API Base URL

```dart
String baseUrl = 'https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io';
```

### 7.2 Authentication Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/auth/login/` | POST | Login with username/password |
| `/api/auth/refresh/` | POST | Refresh access token |
| `/api/employees/profile/` | GET | Get user profile |
| `/api/auth/change-password/` | POST | Change password |

### 7.3 Customer Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/customers/` | GET | Search/list customers |
| `/api/customers/` | POST | Add new customer |
| `/api/customers/{id}/` | GET | Customer details |

### 7.4 Product & Inventory Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/products/` | GET | List/search products |
| `/api/products/{id}/` | GET | Product details |
| `/api/warehouses/` | GET | List warehouses |
| `/api/stock-levels/` | GET | Stock levels (filter by `?product={id}`) |

### 7.5 Order Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/customer-orders/` | POST | Create order (use `as_draft` flag) |
| `/api/customer-orders/my-drafts/` | GET | Fetch drafts only |
| `/api/customer-orders/my-orders/` | GET | Fetch all orders |
| `/api/customer-orders/{id}/` | GET | Order details |
| `/api/customer-orders/{id}/` | DELETE | Delete draft |

### 7.6 Attendance Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/attendance/check-in/` | POST | Check in/out (backend determines) |
| `/api/attendance/today/` | GET | Today's attendance records |
| `/api/attendance/my-summary/?month={m}&year={y}` | GET | Monthly summary |
| `/api/office-locations/` | GET | Office geofences (not used) |

### 7.7 Tracking Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/tracking/toggle/` | POST | Toggle tracking on/off |
| `/api/tracking/my-status/` | GET | Get tracking status |
| `/api/tracking/ping/` | POST | Send GPS ping |
| `/api/tracking/route/{userId}/` | GET | Route history by date |

### 7.8 Reports Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/marketing/reports/my-commission/` | GET | Live commission |
| `/api/marketing/reports/my-achievement/` | GET | Target achievement |
| `/api/marketing/reports/my-closing-sheet/?month={m}&year={y}` | GET | Monthly closing |

### 7.9 Request/Response Examples

#### Create Order (Invoice)
```json
POST /api/customer-orders/
{
  "as_draft": false,
  "customer_id": 3,
  "payment_method": "CASH",
  "discount_percentage": "15.00",
  "discount_flat": "0.00",
  "notes": "Field visit invoice",
  "items": [
    {
      "productId": 17,
      "warehouseId": 1,
      "batchNumber": "BATCH-2026-0011",
      "priceType": "TP",
      "quantity": 2,
      "unitPrice": "720.00",
      "vatPercentage": "0.00",
      "discountPercentage": "0.00"
    }
  ]
}

Response (201 Created):
{
  "id": 81,
  "orderNumber": "ORD-2026-0104",
  "status": "PENDING",
  "paymentStatus": "UNPAID",
  "totalAmount": "1440.00",
  ...
}
```

#### Check-in
```json
POST /api/attendance/check-in/
{
  "latitude": 23.6993239,
  "longitude": 90.4344554,
  "shift": 1,
  "check_in_method": "GPS",
  "check_in_location_name": "Dhanmondi, Dhaka",
  "check_out_location_name": "Dhanmondi, Dhaka",
  "notes": "On-time arrival"
}

Response (201 Created):
{
  "message": "Check-in recorded successfully.",
  "data": {
    "id": 12,
    "shift": 1,
    "checkInTime": "2026-09-11T03:18:21.403873Z",
    "checkInLocationName": "Dhanmondi, Dhaka",
    ...
  }
}
```

---

## 8. State Management Patterns

### 8.1 Provider Pattern (UI State)

Used for simple UI state that needs to be shared across widgets.

```dart
// Define provider
class MarketingProvider extends ChangeNotifier {
  bool _isGpsTrackingActive = false;
  bool get isGpsTrackingActive => _isGpsTrackingActive;
  
  set isGpsTrackingActive(bool value) {
    _isGpsTrackingActive = value;
    notifyListeners();
  }
  
  // Multi-shift attendance tracking
  Map<int, int?> _shiftAttendanceIds = {};
  Map<int, bool> _shiftCheckedInStatus = {};
  
  int? getAttendanceIdForShift(int shiftNumber) => _shiftAttendanceIds[shiftNumber];
  bool isShiftCheckedIn(int shiftNumber) => _shiftCheckedInStatus[shiftNumber] ?? false;
  
  void setAttendanceIdForShift(int shiftNumber, int? id) {
    _shiftAttendanceIds[shiftNumber] = id;
    notifyListeners();
  }
}

// Register in main.dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => MarketingProvider()),
  ],
  child: MyApp(),
)

// Use in widget
final provider = context.watch<MarketingProvider>();
final isActive = provider.isGpsTrackingActive;

// Update state
context.read<MarketingProvider>().isGpsTrackingActive = true;
```

### 8.2 RxDart Pattern (API Responses)

Used for API calls that need reactive updates.

```dart
// Define Rx class
class GetProductsRx extends RxResponseInt<List<ProductModel>> {
  GetProductsRx({required super.empty, required super.dataFetcher});
  
  ValueStream<List<ProductModel>> get getProductsData => dataFetcher.stream;
  
  Future<void> fetchProducts({String? searchQuery}) async {
    try {
      String path = Endpoints.listProducts();
      if (searchQuery != null) {
        path += '?search=$searchQuery';
      }
      
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> results = data['data'] ?? data['results'] ?? [];
        final parsed = results.map((e) => ProductModel.fromJson(e)).toList();
        handleSuccessWithReturn(parsed);
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }
}

// Register singleton in api_access.dart
GetProductsRx getProductsRx = GetProductsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<ProductModel>>(),
);

// Use in widget with StreamBuilder
StreamBuilder<List<ProductModel>>(
  stream: getProductsRx.getProductsData,
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return CircularProgressIndicator();
    }
    
    final products = snapshot.data ?? [];
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ListTile(title: Text(product.name ?? ''));
      },
    );
  },
)

// Trigger fetch
await getProductsRx.fetchProducts(searchQuery: 'paracetamol');
```

### 8.3 When to Use Which

| Scenario | Pattern | Why |
|----------|---------|-----|
| Simple boolean/flag | Provider | Easy, built-in |
| API responses | RxDart | Stream-based, caches last value |
| Form data | Provider | Multiple widgets need access |
| List of items from API | RxDart | Reactive updates |
| Theme/dark mode | Provider | Global state |
| User authentication | Provider + GetStorage | Persistent across restarts |

---

## 9. Storage Strategy

### 9.1 GetStorage (Main App Storage)

**Purpose:** Store app state, user preferences, tokens

**File:** `lib/helpers/di.dart`

```dart
import 'package:get_storage/get_storage.dart';

final appData = GetStorage();

// Write
await appData.write('is_gps_tracking_active', true);
await appData.write(kKeyAccessToken, 'eyJhbGciOiJIUzI1NiIs...');

// Read
final token = appData.read(kKeyAccessToken) as String?;
final isActive = appData.read('is_gps_tracking_active') ?? false;

// Remove
await appData.remove(kKeyAccessToken);

// Clear all
await appData.erase();
```

**Common Keys:**
```dart
const kKeyAccessToken = 'access_token';
const kKeyRefreshToken = 'refresh_token';
const kKeyUserID = 'user_id';
const kKeyUserName = 'username';
const kKeyIsLoggedIn = 'is_logged_in';
const kKeyCountryCode = 'country_code';
const kKeyLanguage = 'language';
```

### 9.2 SharedPreferences (Background Service Storage)

**Purpose:** Isolate-safe storage for background service

**Why separate?** Background service runs in a separate isolate and cannot access GetStorage.

```dart
import 'package:shared_preferences/shared_preferences.dart';

// Write (must be async)
final prefs = await SharedPreferences.getInstance();
await prefs.setString('access_token', token);
await prefs.setBool('is_gps_tracking_active', true);

// Read
final token = prefs.getString('access_token');
final isActive = prefs.getBool('is_gps_tracking_active') ?? false;

// Remove
await prefs.remove('access_token');
```

### 9.3 Storage Synchronization

**Critical:** Always write to BOTH storage systems for background service data:

```dart
// When toggling GPS tracking
appData.write('is_gps_tracking_active', true);
final prefs = await SharedPreferences.getInstance();
await prefs.setBool('is_gps_tracking_active', true);

// When saving token
await appData.write(kKeyAccessToken, newToken);
final prefs = await SharedPreferences.getInstance();
await prefs.setString('access_token', newToken);
```

### 9.4 What to Store Where

| Data | GetStorage | SharedPreferences | Why |
|------|------------|-------------------|-----|
| Access token | ✅ | ✅ | Background service needs it |
| User preferences | ✅ | ❌ | Only main app uses |
| GPS tracking state | ✅ | ✅ | Background service needs it |
| Theme preference | ✅ | ❌ | Only UI uses |
| Draft orders | ❌ | ❌ | Stored in database |

---

## 10. Background Services

### 10.1 GPS Tracking Service

**File:** `lib/services/background_location_service.dart`

**Purpose:** Continuously track user location even when app is in background

**Implementation:**

```dart
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';

@pragma('vm:entry-point')
Future<void> onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  
  // Read token from SharedPreferences (isolate-safe)
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  
  if (token == null) {
    service.stopSelf();
    return;
  }
  
  // Create Dio instance
  final dio = Dio(BaseOptions(
    baseUrl: 'https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io',
    headers: {'Authorization': 'Bearer $token'},
  ));
  
  // Request location permissions
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  
  // Stream GPS updates
  Geolocator.getPositionStream(
    locationSettings: LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 100, // Only send if moved 100m
    ),
  ).listen((Position position) async {
    await dio.post('/api/tracking/ping/', data: {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'accuracy': position.accuracy,
      'speed': position.speed,
      'heading': position.heading,
      'timestamp': DateTime.now().toIso8601String(),
    });
  });
  
  // Periodic fallback (every 60 seconds)
  Timer.periodic(const Duration(seconds: 60), (timer) async {
    try {
      Position currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      await dio.post('/api/tracking/ping/', data: {
        'latitude': currentPosition.latitude,
        'longitude': currentPosition.longitude,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Periodic ping error: $e');
    }
  });
}
```

**Initialization:**

```dart
Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();
  
  // Setup notification channel
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'tracking_channel',
    'GPS Tracking',
    description: 'Shows when GPS tracking is active',
    importance: Importance.low,
  );
  
  final notifications = FlutterLocalNotificationsPlugin();
  await notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
  
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'tracking_channel',
      initialNotificationTitle: 'Crescent Pharma Tracking',
      initialNotificationContent: 'GPS tracking is active',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onBackground: (service) => true,
    ),
  );
}
```

**Starting/Stopping:**

```dart
Future<bool> startBackgroundService() async {
  final service = FlutterBackgroundService();
  
  // Check permissions first
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  
  if (permission == LocationPermission.denied || 
      permission == LocationPermission.deniedForever) {
    return false;
  }
  
  final started = await service.startService();
  return started;
}

Future<void> stopBackgroundService() async {
  final service = FlutterBackgroundService();
  service.invoke('stopService');
}
```

### 10.2 Required Permissions

**AndroidManifest.xml:**

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.INTERNET"/>
```

### 10.3 Battery Optimization

**Important:** Users must disable battery optimization for the app, or Android will kill the background service.

**Show dialog:**
```dart
void _showBatteryOptimizationDialog() {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Battery Optimization'),
      content: Text(
        'For reliable GPS tracking, please disable battery optimization for this app:\n\n'
        '1. Go to Settings\n'
        '2. Apps → Crescent Pharma\n'
        '3. Battery → Unrestricted'
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('OK'),
        ),
      ],
    ),
  );
}
```

---

## 11. Authentication & Security

### 11.1 JWT Token Flow

```
1. User logs in with username/password
   ↓
2. Backend returns:
   - access_token (expires in 1 hour)
   - refresh_token (expires in 7 days)
   ↓
3. Store both tokens in GetStorage + SharedPreferences
   ↓
4. Add access_token to Dio headers:
   Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
   ↓
5. Make API calls with token
   ↓
6. When access_token expires (401 error):
   ↓
7. TokenInterceptor catches 401
   ↓
8. Calls /api/auth/refresh/ with refresh_token
   ↓
9. Backend returns new access_token
   ↓
10. Update Dio headers with new token
    ↓
11. Retry original request
    ↓
12. If refresh fails, logout user
```

### 11.2 Token Interceptor Implementation

**File:** `lib/networks/dio/token_interceptor.dart`

```dart
class TokenInterceptor extends Interceptor {
  final Dio _refreshDio = Dio(BaseOptions(baseUrl: url!));
  final Map<String, int> _retryCount = {};
  static const int maxRetries = 2;
  bool _isLoggingOut = false;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Ignore network errors
    if (err.type == DioExceptionType.connectionTimeout || 
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        err.response == null) {
      handler.next(err);
      return;
    }

    if (err.response?.statusCode == 401) {
      final path = err.requestOptions.path;
      
      // Skip auth endpoints to prevent infinite loops
      if (path.contains('/auth/login') || 
          path.contains('/auth/refresh') || 
          path.contains('/login')) {
        handler.next(err);
        return;
      }

      final requestId = err.requestOptions.hashCode.toString();
      final retries = _retryCount[requestId] ?? 0;

      if (retries >= maxRetries) {
        _retryCount.remove(requestId);
        await _logout();
        handler.next(err);
        return;
      }

      final refreshToken = appData.read('refresh_token') as String?;

      if (refreshToken != null) {
        try {
          final response = await _refreshDio.post(
            Endpoints.refreshToken(),
            data: {"refresh": refreshToken},
          );

          if (response.statusCode == 200 && response.data['access'] != null) {
            final newAccessToken = response.data['access'] as String;
            await appData.write(kKeyAccessToken, newAccessToken);

            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('access_token', newAccessToken);

            DioSingleton.instance.update(newAccessToken);

            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';

            _retryCount[requestId] = retries + 1;
            final clonedResponse = await DioSingleton.instance.dio.fetch(opts);
            _retryCount.remove(requestId);

            handler.resolve(clonedResponse);
            return;
          }
        } catch (e) {
          _retryCount.remove(requestId);
          
          if (e is DioException && e.response?.statusCode == 401) {
            await _logout();
            handler.next(err);
            return;
          }
        }
      }

      await _logout();
    }

    handler.next(err);
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      await appData.write(kKeyIsLoggedIn, false);
      await appData.remove('refresh_token');
      await appData.remove(kKeyAccessToken);
      await appData.remove(kKeyUserID);
      await appData.remove(kKeyUserName);

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('refresh_token');
      await prefs.remove('user_id');
      await prefs.remove('username');
      await prefs.setBool('is_logged_in', false);

      DioSingleton.instance.create();
      _retryCount.clear();

      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      print('Logout error: $e');
    } finally {
      _isLoggingOut = false;
    }
  }
}
```

### 11.3 Dio Singleton with Token Restoration

**File:** `lib/networks/dio/dio.dart`

```dart
final class DioSingleton {
  static final DioSingleton _singleton = DioSingleton._internal();
  DioSingleton._internal();

  static DioSingleton get instance => _singleton;

  Dio? _dio;
  Dio get dio {
    if (_dio == null) {
      create();
    }
    return _dio!;
  }

  void create() {
    // ✅ Read saved token from storage on app start
    final String? savedToken = appData.read(kKeyAccessToken) as String?;
    
    Map<String, dynamic> headers = {
      NetworkConstants.ACCEPT: NetworkConstants.ACCEPT_TYPE,
      NetworkConstants.ACCEPT_LANGUAGE: appData.read(kKeyCountryCode) ?? "pt",
      NetworkConstants.APP_KEY: NetworkConstants.APP_KEY_VALUE,
    };

    // Inject token if it exists
    if (savedToken != null && savedToken.isNotEmpty) {
      headers[NetworkConstants.AUTHORIZATION] = "Bearer $savedToken";
    }

    BaseOptions options = BaseOptions(
      baseUrl: url!,
      connectTimeout: const Duration(milliseconds: 100000),
      receiveTimeout: const Duration(milliseconds: 100000),
      responseType: ResponseType.json,
      headers: headers,
    );
    
    _dio = Dio(options)
      ..interceptors.add(Logger())
      ..interceptors.add(TokenInterceptor())
      ..interceptors.add(InternetInterceptor());
  }

  void update(String auth) {
    if (_dio != null) {
      _dio!.options.headers[NetworkConstants.AUTHORIZATION] = "Bearer $auth";
    } else {
      create();
      _dio!.options.headers[NetworkConstants.AUTHORIZATION] = "Bearer $auth";
    }
  }
}
```

### 11.4 Persistent Routing in main.dart

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await GetStorage.init();
  await diSetup();
  Get.put(InternetController());
  await initializeBackgroundService();

  // ✅ Check persistent login state
  final bool isLoggedIn = appData.read(kKeyIsLoggedIn) ?? false;
  final String initialRoute = isLoggedIn ? Routes.MARKETING_DASHBOARD : Routes.LOGIN;

  runApp(MyApp(initialRoute: initialRoute));
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CustomThemeProvider()),
        ChangeNotifierProvider(create: (_) => MarketingProvider()),
      ],
      child: Consumer<CustomThemeProvider>(
        builder: (context, themeProvider, child) {
          return GetMaterialApp(
            title: 'Crescent Pharma',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.currentTheme,
            initialRoute: initialRoute, // ✅ Use dynamic route
            getPages: AppPages.routes,
            builder: EasyLoading.init(),
          );
        },
      ),
    );
  }
}
```

### 11.5 Logout Function

```dart
Future<void> _logout() async {
  EasyLoading.show(status: 'Logging out...');

  try {
    // 1. Clear GetStorage
    await appData.remove(kKeyAccessToken);
    await appData.remove('refresh_token');
    await appData.remove(kKeyUserID);
    await appData.remove(kKeyUserName);
    await appData.write(kKeyIsLoggedIn, false);
    await appData.remove('is_gps_tracking_active');

    // 2. Clear SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.setBool('is_logged_in', false);
    await prefs.setBool('is_gps_tracking_active', false);

    // 3. Reset Dio
    DioSingleton.instance.create();

    // 4. Stop background service
    try {
      final service = FlutterBackgroundService();
      final isRunning = await service.isRunning();
      if (isRunning) {
        service.invoke('stopService');
      }
    } catch (e) {
      print('Error stopping background service: $e');
    }

    EasyLoading.dismiss();
    Get.offAllNamed(Routes.LOGIN);
  } catch (e) {
    EasyLoading.dismiss();
    AppToast.error('Logout failed: $e');
    Get.offAllNamed(Routes.LOGIN);
  }
}
```

---

## 12. Navigation & Routing

### 12.1 Route Definitions

**File:** `lib/route/app_pages.dart`

```dart
abstract class Routes {
  Routes._();
  
  static const LOGIN = '/login';
  static const MARKETING_DASHBOARD = '/marketing_dashboard';
  static const POS = '/pos';
  static const DRAFTS = '/drafts';
  static const ATTENDANCE = '/attendance';
  static const GPS_TRACKING = '/gps_tracking';
  static const ORDER_TRACKING = '/order_tracking';
  static const MONTHLY_CLOSING = '/monthly_closing';
  static const PROFILE = '/profile';
  // ... other routes
}

class AppPages {
  AppPages._();
  
  static const INITIAL = Routes.MARKETING_DASHBOARD;
  
  static final routes = [
    GetPage(
      name: Routes.LOGIN,
      page: () => const LoginScreen(),
    ),
    GetPage(
      name: Routes.MARKETING_DASHBOARD,
      page: () => const MarketingDashboard(),
    ),
    GetPage(
      name: Routes.POS,
      page: () => const PosScreen(),
    ),
    GetPage(
      name: Routes.DRAFTS,
      page: () => const DraftsScreen(),
    ),
    GetPage(
      name: Routes.ATTENDANCE,
      page: () => const AttendanceScreen(),
    ),
    GetPage(
      name: Routes.GPS_TRACKING,
      page: () => const GpsTrackingScreen(),
    ),
    GetPage(
      name: Routes.ORDER_TRACKING,
      page: () => const OrderTrackingScreen(),
    ),
    GetPage(
      name: Routes.MONTHLY_CLOSING,
      page: () => const MonthlyClosingScreen(),
    ),
    // ... other routes
  ];
}
```

### 12.2 Navigation Methods

```dart
// Navigate to route
Get.toNamed(Routes.POS);

// Navigate and remove current from stack
Get.offNamed(Routes.POS);

// Navigate and clear all history
Get.offAllNamed(Routes.LOGIN);

// Navigate with arguments
Get.toNamed(Routes.POS, arguments: {'resumeDraft': draftData});

// Go back
Get.back();

// Check current route
if (Get.currentRoute == Routes.POS) {
  // Do something
}
```

### 12.3 Passing Data Between Screens

**Method 1: Via arguments**
```dart
// Send
Get.toNamed(Routes.POS, arguments: {'draftId': 123});

// Receive
class PosScreen extends StatefulWidget {
  const PosScreen({super.key});
  
  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    final draftId = args?['draftId'] as int?;
  }
}
```

**Method 2: Via constructor (for resumeDraft)**
```dart
// Send
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => PosScreen(resumeDraft: draftData),
  ),
);

// Receive
class PosScreen extends StatefulWidget {
  final Map<String, dynamic>? resumeDraft;
  
  const PosScreen({super.key, this.resumeDraft});
  
  @override
  State<PosScreen> createState() => _PosScreenState();
}
```

---

## 13. Theme & Design System

### 13.1 Color Palette

**File:** `lib/constants/app_colors.dart`

```dart
class AppColors {
  static const Color primary = Color(0xFF1976D2); // Blue
  static const Color secondary = Color(0xFF424242); // Dark gray
  static const Color success = Color(0xFF4CAF50); // Green
  static const Color warning = Color(0xFFFF9800); // Orange
  static const Color error = Color(0xFFF44336); // Red
  static const Color info = Color(0xFF2196F3); // Light blue
  
  static const Color background = Color(0xFFF5F5F5); // Light gray
  static const Color surface = Color(0xFFFFFFFF); // White
  static const Color textPrimary = Color(0xFF212121); // Black
  static const Color textSecondary = Color(0xFF757575); // Gray
}
```

### 13.2 Theme Provider

**File:** `lib/common_wigdets/custom_theme.dart`

```dart
class CustomThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  
  ThemeMode get themeMode => _themeMode;
  
  ThemeData get currentTheme => _themeMode == ThemeMode.dark 
      ? _darkTheme 
      : _lightTheme;
  
  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light 
        ? ThemeMode.dark 
        : ThemeMode.light;
    notifyListeners();
  }
  
  final ThemeData _lightTheme = ThemeData(
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.background,
    // ... other theme properties
  );
  
  final ThemeData _darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.primary,
    // ... other theme properties
  );
}
```

### 13.3 Common Widgets

**AppToast:**
```dart
AppToast.success('Operation successful!');
AppToast.error('Something went wrong');
AppToast.info('Please note...');
AppToast.warning('Be careful!');
```

**EasyLoading:**
```dart
EasyLoading.show(status: 'Loading...');
EasyLoading.dismiss();
```

---

## 14. Business Rules & Calculations

### 14.1 POS Calculations

```dart
class _PosCartItem {
  final ProductModel product;
  final String priceType; // 'TP' or 'MRP'
  int quantity;
  double discountPercentage;
  
  // Get unit price based on price type
  double get unitPrice {
    if (priceType == 'TP') {
      return double.tryParse(product.tpPrice ?? '0.0') ?? 0.0;
    } else if (priceType == 'MRP') {
      return double.tryParse(product.mrpPrice ?? '0.0') ?? 0.0;
    }
    return double.tryParse(product.sellingPrice ?? '0.0') ?? 0.0;
  }
  
  double get vatPercentage =>
      double.tryParse(product.vatPercentage ?? '0.0') ?? 0.0;
  
  // Calculations
  double get grossAmount => unitPrice * quantity;
  double get itemDiscountAmount => grossAmount * (discountPercentage / 100);
  double get amountAfterDiscount => grossAmount - itemDiscountAmount;
  double get vatAmount => amountAfterDiscount * (vatPercentage / 100);
  double get netAmount => amountAfterDiscount + vatAmount;
}

// Order-level calculations
double get _subtotal {
  return _cartItems.fold(0.0, (sum, item) => sum + item.grossAmount);
}

double get _totalItemDiscount {
  return _cartItems.fold(0.0, (sum, item) => sum + item.itemDiscountAmount);
}

double get _subtotalAfterItemDiscount {
  return _subtotal - _totalItemDiscount;
}

double get _orderDiscountAmount {
  if (_discountType == 'percentage') {
    return _subtotalAfterItemDiscount * (_discountValue / 100);
  }
  return _discountValue.clamp(0.0, _subtotalAfterItemDiscount);
}

double get _totalVat {
  return _cartItems.fold(0.0, (sum, item) => sum + item.vatAmount);
}

double get _grandTotal {
  return _subtotalAfterItemDiscount - _orderDiscountAmount + _totalVat;
}
```

### 14.2 Attendance Time Calculation

```dart
String _calculateTimeWorked(AttendanceRecord record) {
  if (record.checkInTime == null) return 'Unknown';
  
  try {
    final checkInDateTime = DateTime.parse(record.checkInTime!).toLocal();
    final now = DateTime.now();
    final duration = now.difference(checkInDateTime);
    
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    return '${hours}h ${minutes}m';
  } catch (e) {
    return 'Unable to calculate';
  }
}
```

### 14.3 Distance Calculation (GPS)

```dart
double _calculateTotalDistance(List<latlong2.LatLng> points) {
  if (points.length < 2) return 0.0;
  
  double totalDistance = 0.0;
  for (int i = 0; i < points.length - 1; i++) {
    totalDistance += _distanceBetween(
      points[i].latitude,
      points[i].longitude,
      points[i + 1].latitude,
      points[i + 1].longitude,
    );
  }
  
  return totalDistance / 1000; // Convert to km
}

double _distanceBetween(double lat1, double lon1, double lat2, double lon2) {
  const double earthRadius = 6371000; // meters
  
  final double dLat = _degreesToRadians(lat2 - lat1);
  final double dLon = _degreesToRadians(lon2 - lon1);
  
  final double a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_degreesToRadians(lat1)) *
          cos(_degreesToRadians(lat2)) *
          sin(dLon / 2) *
          sin(dLon / 2);
  
  final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
  
  return earthRadius * c;
}

double _degreesToRadians(double degrees) {
  return degrees * pi / 180;
}
```

---

## 15. Known Issues & Bug Tracker

### 15.1 Resolved Issues

| Issue | Status | Fix Date | Description |
|-------|--------|----------|-------------|
| Geofence restriction | ✅ Fixed | Sep 10, 2026 | Removed geofence check, attendance now allowed from anywhere |
| Memory leaks | ✅ Fixed | Sep 10, 2026 | Added stream subscription cleanup in dispose() |
| setState after dispose | ✅ Fixed | Sep 10, 2026 | Added mounted checks before setState |
| Multiple check-ins | ✅ Fixed | Sep 10, 2026 | Added _isProcessing flag and _hasConfirmed tracking |
| Accidental checkouts | ✅ Fixed | Sep 10, 2026 | Added confirmation dialog with time worked |
| Token not restored on restart | ✅ Fixed | Sep 11, 2026 | Load token from storage in Dio.create() |
| False logouts | ✅ Fixed | Sep 11, 2026 | Improved token interceptor with retry logic |
| Draft workflow broken | ✅ Fixed | Sep 11, 2026 | Use as_draft flag instead of notes marker |
| Map "API key required" | ✅ Fixed | Sep 12, 2026 | Switched to OpenStreetMap tiles |
| Dropdown overflow | ✅ Fixed | Sep 13, 2026 | Added Flexible widget and maxLines |
| Manual warehouse selection | ✅ Fixed | Sep 13, 2026 | Auto-select from stock levels |
| No price type selection | ✅ Fixed | Sep 13, 2026 | Added TP/MRP selection cards |
| Location name not sent | ✅ Fixed | Sep 13, 2026 | Added reverse geocoding |
| Single shift only | ✅ Fixed | Sep 13, 2026 | Added multi-shift support |

### 15.2 Known Limitations

| Limitation | Impact | Workaround |
|------------|--------|------------|
| Monthly closing shows zeros | Low | Orders need to be confirmed by admin in Django admin |
| No offline mode | Medium | App requires internet connection for most operations |
| Background GPS drains battery | Medium | Users should disable battery optimization |
| No push notifications | Low | Users need to manually check for updates |
| Map tiles from OSM | Low | Consider self-hosted tiles for production |

### 15.3 Future Improvements

| Feature | Priority | Effort | Description |
|---------|----------|--------|-------------|
| Offline mode | High | Large | Cache data locally, sync when online |
| Push notifications | Medium | Medium | Notify when orders are confirmed/rejected |
| Barcode scanning | Medium | Small | Scan product barcodes in POS |
| Signature capture | Low | Small | Capture customer signature on delivery |
| Photo attachments | Low | Medium | Attach photos to orders/samples |
| Export to PDF | Low | Medium | Export closing sheet to PDF |
| Multi-language | Low | Large | Support Bengali and English |

---

## 16. Recent Bug Fixes

### 16.1 September 13, 2026

#### Fixed: Typo in Marketing Provider
**File:** `lib/provider/marketing_provider.dart`

**Problem:**
```dart
SellerAccount currentSeller = SellerAccount(
  id: 'S101', 
  name: 'John Doe', 
  commissionEarned = 1500,  // ❌ Wrong: using = instead of :
  totalSales = 35000        // ❌ Wrong: using = instead of :
);
```

**Solution:**
```dart
SellerAccount currentSeller = SellerAccount(
  id: 'S101', 
  name: 'John Doe', 
  commissionEarned: 1500,  // ✅ Correct: named parameters use :
  totalSales: 35000        // ✅ Correct: named parameters use :
);
```

### 16.2 September 12, 2026

#### Fixed: GPS Tracking Map Error
**File:** `lib/features/marketing_management/tracking/presentation/gps_tracking_screen.dart`

**Problem:** CartoDB tile server rejecting requests with "API key required"

**Solution:** Switched to OpenStreetMap with proper User-Agent header
```dart
flutter_map.TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'com.example.marketing_apps',
  tileProvider: _CustomTileProvider(),
)

class _CustomTileProvider extends flutter_map.TileProvider {
  @override
  ImageProvider getImage(Coordinates coordinates, TileLayer options) {
    final url = getTileUrl(coordinates, options);
    return NetworkImage(
      url,
      headers: const {
        'User-Agent': 'CrescentPharmaApp/1.0 (contact@crescentpharma.com)',
        'Accept': 'image/png,image/*',
      },
    );
  }
}
```

### 16.3 September 11, 2026

#### Fixed: Draft Workflow
**Files:** Multiple

**Problem:** Using `[DRAFT:timestamp]` marker in notes field (hack)

**Solution:** Use proper `as_draft` flag
```dart
// Save draft
final data = {
  "as_draft": true,  // ✅ Proper flag
  "customer_id": customerId,
  "items": items,
};
await postOrderRx.createOrder(data);

// Generate invoice
final data = {
  "as_draft": false,  // ✅ Creates invoice
  "customer_id": customerId,
  "items": items,
};
await postOrderRx.createOrder(data);
```

### 16.4 September 10, 2026

#### Fixed: Attendance Memory Leaks
**File:** `lib/features/marketing_management/attendance/presentation/attendance_screen.dart`

**Problem:** Stream subscriptions never cancelled, causing memory leaks and crashes

**Solution:**
```dart
class _AttendanceScreenState extends State<AttendanceScreen> {
  StreamSubscription? _officeSub;
  StreamSubscription? _todaySub;
  StreamSubscription? _summarySub;

  @override
  void dispose() {
    _officeSub?.cancel();
    _todaySub?.cancel();
    _summarySub?.cancel();
    super.dispose();
  }

  Future<void> _fetchOfficeLocations() async {
    await _officeSub?.cancel(); // Cancel old subscription
    await getOfficeLocationsRx.fetchOfficeLocations();
    _officeSub = getOfficeLocationsRx.getOfficeLocations.listen(
      (locations) {
        if (mounted) {  // ✅ Check mounted before setState
          setState(() => _officeLocations = locations);
        }
      },
    );
  }
}
```

---

## 17. Testing Strategy

### 17.1 Manual Testing Checklist

#### Authentication
- [ ] Login with valid credentials
- [ ] Login with invalid credentials (should show error)
- [ ] Logout clears all data
- [ ] App stays logged in after restart
- [ ] Token refresh works when expired

#### POS
- [ ] Search and select customer
- [ ] Search and select product
- [ ] Auto-fetch stock levels for product
- [ ] Select TP or MRP price type
- [ ] Select batch from dropdown
- [ ] Add item to cart
- [ ] Apply item discount
- [ ] Apply order discount (percentage and flat)
- [ ] VAT calculation is correct
- [ ] Save draft with `as_draft: true`
- [ ] Resume draft loads all data
- [ ] Generate invoice with `as_draft: false`
- [ ] Receipt dialog shows correct totals

#### Attendance
- [ ] Check in for morning shift
- [ ] Check in for evening shift (same day)
- [ ] Checkout shows confirmation dialog
- [ ] Time worked calculation is correct
- [ ] Location area name is sent to backend
- [ ] Monthly summary shows correct counts

#### GPS Tracking
- [ ] Start tracking creates background service
- [ ] Map shows current location
- [ ] Route polyline draws correctly
- [ ] Stop tracking stops service
- [ ] Route history loads by date

#### Orders
- [ ] View drafts list
- [ ] View all orders list
- [ ] Order details show correct status
- [ ] Delete draft works
- [ ] Status colors and icons are correct

### 17.2 API Testing (Swagger)

Test these endpoints in Swagger UI:

```
POST /api/auth/login/
POST /api/auth/refresh/
GET /api/customers/
GET /api/products/
GET /api/stock-levels/?product={id}
POST /api/customer-orders/ (with as_draft: true)
POST /api/customer-orders/ (with as_draft: false)
GET /api/customer-orders/my-drafts/
GET /api/customer-orders/my-orders/
POST /api/attendance/check-in/
GET /api/attendance/today/
GET /api/attendance/my-summary/?month=9&year=2026
POST /api/tracking/toggle/
GET /api/tracking/my-status/
POST /api/tracking/ping/
GET /api/marketing/reports/my-closing-sheet/?month=9&year=2026
```

### 17.3 Common Test Scenarios

#### Scenario 1: Full Sales Flow
1. Login
2. Create invoice (as_draft: false)
3. Check order in "My Orders" (status: PENDING)
4. Admin confirms order in Django admin
5. Check order again (status: CONFIRMED)
6. View monthly closing sheet (should show sales)

#### Scenario 2: Draft Workflow
1. Login
2. Add items to cart
3. Save draft (as_draft: true)
4. Go to drafts screen
5. Resume draft
6. Verify all items loaded
7. Generate invoice (as_draft: false)

#### Scenario 3: Multi-Shift Attendance
1. Login
2. Check in for morning shift
3. Check out from morning shift
4. Check in for evening shift (same day)
5. Check out from evening shift
6. View attendance screen (should show 2 completed shifts)

#### Scenario 4: GPS Tracking
1. Login
2. Start GPS tracking
3. Walk/move around
4. Check map shows route
5. Stop tracking
6. View route history for today

---

## 18. Development Environment Setup

### 18.1 Prerequisites

- **Flutter SDK:** 3.41.3 or higher
- **Dart SDK:** 3.6 or higher
- **Android Studio:** Latest version
- **Xcode:** Latest version (for iOS)
- **Git:** Latest version

### 18.2 Installation Steps

```bash
# 1. Clone repository
git clone https://github.com/your-org/crescent-pharma-app.git
cd crescent-pharma-app

# 2. Install dependencies
flutter pub get

# 3. Setup environment variables
# Create .env file with:
# API_BASE_URL=https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io

# 4. Run app
flutter run

# For specific device
flutter run -d <device-id>

# For release build
flutter run --release
```

### 18.3 Common Commands

```bash
# Clean build
flutter clean
flutter pub get

# Run tests
flutter test

# Analyze code
flutter analyze

# Format code
dart format lib/

# Build APK
flutter build apk --release

# Build iOS
flutter build ios --release

# Check dependencies
flutter pub outdated

# Upgrade dependencies
flutter pub upgrade
```

### 18.4 IDE Setup

**VS Code Extensions:**
- Flutter
- Dart
- Awesome Flutter Snippets
- Flutter Tree
- Error Lens

**Android Studio Plugins:**
- Flutter
- Dart
- Flutter Enhancement Suite

### 18.5 Debugging Tips

**Enable verbose logging:**
```bash
flutter run --verbose
```

**Debug network requests:**
```dart
// In dio.dart, add logging interceptor
_dio = Dio(options)
  ..interceptors.add(LogInterceptor(
    requestBody: true,
    responseBody: true,
  ));
```

**Debug state changes:**
```dart
// In provider
void setSomething(String value) {
  print('Setting value: $value');
  _something = value;
  notifyListeners();
}
```

**Debug widget rebuilds:**
```dart
@override
Widget build(BuildContext context) {
  print('Building MyWidget');
  return Container(...);
}
```

---

## 19. Build & Deployment

### 19.1 Android Build

```bash
# Debug APK
flutter build apk --debug

# Release APK
flutter build apk --release

# Split APKs by ABI (smaller size)
flutter build apk --split-per-abi --release

# App Bundle (for Play Store)
flutter build appbundle --release
```

**Output locations:**
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- Bundle: `build/app/outputs/bundle/release/app-release.aab`

### 19.2 iOS Build

```bash
# Debug build
flutter build ios --debug

# Release build
flutter build ios --release

# IPA for distribution
flutter build ipa --release
```

**Output location:**
- IPA: `build/ios/ipa/Crescent Pharma.ipa`

### 19.3 Version Management

**File:** `pubspec.yaml`

```yaml
version: 2.0.0+20

# Format: MAJOR.MINOR.PATCH+BUILD
# 2.0.0 = Version 2.0.0
# +20 = Build number 20
```

**Update version:**
```bash
# Increment build number
flutter build apk --build-number 21

# Or edit pubspec.yaml manually
```

### 19.4 Code Signing

**Android:**
```bash
# Create keystore
keytool -genkey -v -keystore ~/crescent-pharma.keystore -alias crescent -keyalg RSA -keysize 2048 -validity 10000

# Sign APK
flutter build apk --release --keystore ~/crescent-pharma.keystore --keystore-password YOUR_PASSWORD
```

**iOS:**
- Setup certificates in Apple Developer account
- Configure in Xcode
- Build with `flutter build ipa`

### 19.5 Deployment Checklist

- [ ] Update version in pubspec.yaml
- [ ] Run `flutter clean` and `flutter pub get`
- [ ] Test on real devices (Android + iOS)
- [ ] Build release APK/IPA
- [ ] Test release build thoroughly
- [ ] Upload to Play Store / App Store
- [ ] Update changelog
- [ ] Notify users of new version

---

## 20. Performance Optimization

### 20.1 Widget Optimization

**Use const constructors:**
```dart
// ❌ Bad
Container(
  padding: EdgeInsets.all(16),
  child: Text('Hello'),
)

// ✅ Good
const Padding(
  padding: EdgeInsets.all(16),
  child: Text('Hello'),
)
```

**Use RepaintBoundary for expensive widgets:**
```dart
RepaintBoundary(
  child: ExpensiveWidget(),
)
```

**Avoid rebuilds with shouldRebuild:**
```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Selector<Provider, Value>(
      selector: (_, provider) => provider.value,
      shouldRebuild: (old, newValue) => old != newValue,
      builder: (context, value, child) {
        return Text(value);
      },
    );
  }
}
```

### 20.2 List Optimization

**Use ListView.builder for long lists:**
```dart
// ❌ Bad (builds all items at once)
ListView(
  children: items.map((item) => ItemWidget(item)).toList(),
)

// ✅ Good (builds items on demand)
ListView.builder(
  itemCount: items.length,
  itemBuilder: (context, index) => ItemWidget(items[index]),
)
```

**Use keys for list items:**
```dart
ListView.builder(
  itemCount: items.length,
  itemBuilder: (context, index) => ItemWidget(
    key: ValueKey(items[index].id),
    item: items[index],
  ),
)
```

### 20.3 Image Optimization

**Use cached network images:**
```dart
CachedNetworkImage(
  imageUrl: 'https://...',
  placeholder: (context, url) => CircularProgressIndicator(),
  errorWidget: (context, url, error) => Icon(Icons.error),
)
```

**Resize images:**
```dart
Image.asset(
  'assets/image.jpg',
  width: 100,
  height: 100,
  fit: BoxFit.cover,
)
```

### 20.4 Network Optimization

**Cache API responses:**
```dart
class GetProductsRx {
  List<ProductModel>? _cachedProducts;
  DateTime? _cacheTime;
  
  Future<void> fetchProducts() async {
    // Return cached data if less than 5 minutes old
    if (_cachedProducts != null && 
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < Duration(minutes: 5)) {
      handleSuccessWithReturn(_cachedProducts!);
      return;
    }
    
    // Fetch fresh data
    Response response = await getHttp(Endpoints.listProducts());
    final parsed = ...;
    
    _cachedProducts = parsed;
    _cacheTime = DateTime.now();
    
    handleSuccessWithReturn(parsed);
  }
}
```

**Debounce search:**
```dart
Timer? _debounce;

void _searchProducts(String query) {
  if (_debounce?.isActive ?? false) _debounce!.cancel();
  _debounce = Timer(const Duration(milliseconds: 500), () {
    getProductsRx.fetchProducts(searchQuery: query);
  });
}
```

### 20.5 Memory Optimization

**Cancel stream subscriptions:**
```dart
StreamSubscription? _subscription;

@override
void dispose() {
  _subscription?.cancel();
  super.dispose();
}
```

**Dispose controllers:**
```dart
final _controller = TextEditingController();

@override
void dispose() {
  _controller.dispose();
  super.dispose();
}
```

**Clear large lists:**
```dart
void _clearData() {
  setState(() {
    _items.clear();
    _items = []; // Help GC
  });
}
```

---

## 21. Security Best Practices

### 21.1 Token Storage

**DO:**
- Store tokens in GetStorage (encrypted)
- Use SharedPreferences for background service
- Clear tokens on logout
- Refresh tokens before expiry

**DON'T:**
- Store tokens in plain text files
- Log tokens in console
- Send tokens in URL parameters
- Store tokens in code

### 21.2 API Security

**DO:**
- Use HTTPS for all API calls
- Validate SSL certificates
- Send tokens in Authorization header
- Use token refresh mechanism

**DON'T:**
- Use HTTP in production
- Disable SSL verification
- Send sensitive data in request body without encryption
- Hardcode API keys in code

### 21.3 Data Validation

**DO:**
- Validate all user input
- Sanitize data before sending to API
- Check for null values
- Use try-catch for error handling

**DON'T:**
- Trust user input
- Send unvalidated data to backend
- Assume API will always succeed
- Ignore error responses

### 21.4 Code Security

**DO:**
- Use environment variables for sensitive data
- Obfuscate code in release builds
- Remove debug logs in production
- Use ProGuard/R8 for Android

**DON'T:**
- Hardcode passwords or API keys
- Leave debug statements in production
- Commit .env files to git
- Use weak encryption

### 21.5 Example: Secure Token Storage

```dart
// ✅ Good: Using GetStorage
await appData.write(kKeyAccessToken, token);

// ❌ Bad: Storing in plain text
final file = File('token.txt');
await file.writeAsString(token);

// ❌ Bad: Logging token
print('Token: $token');

// ✅ Good: Logging without sensitive data
print('Token saved successfully');
```

---

## 22. Code Style & Conventions

### 22.1 Naming Conventions

**Files:**
- `snake_case.dart` for file names
- `my_screen.dart` for screens
- `my_model.dart` for models
- `my_rx.dart` for Rx classes

**Classes:**
- `PascalCase` for class names
- `MyScreen` for screens
- `MyModel` for models
- `GetMyDataRx` for Rx classes

**Variables:**
- `camelCase` for variables
- `_privateVariable` for private variables
- `CONSTANT_CASE` for constants

**Methods:**
- `camelCase` for methods
- `_privateMethod` for private methods

### 22.2 File Organization

```dart
// 1. Imports (alphabetically sorted)
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 2. Constants
const kMaxItems = 100;

// 3. Models
class MyModel {
  // ...
}

// 4. Main widget
class MyScreen extends StatefulWidget {
  // ...
}

// 5. State class
class _MyScreenState extends State<MyScreen> {
  // ...
}

// 6. Helper widgets
class _MyHelperWidget extends StatelessWidget {
  // ...
}
```

### 22.3 Code Formatting

**Use dart format:**
```bash
dart format lib/
```

**Line length:** 80 characters (default)

**Indentation:** 2 spaces

### 22.4 Comments

**File header:**
```dart
/// Attendance screen with multi-shift support
/// 
/// Allows users to check in/out for morning and evening shifts.
/// Uses GPS for location and reverse geocoding for area names.
```

**Method documentation:**
```dart
/// Calculates the time worked for a given attendance record
/// 
/// Returns a formatted string like "2h 30m"
String _calculateTimeWorked(AttendanceRecord record) {
  // ...
}
```

**Inline comments:**
```dart
// ✅ Check if user is logged in before making API call
if (appData.read(kKeyIsLoggedIn) ?? false) {
  await fetchData();
}
```

### 22.5 Error Handling

**Always use try-catch:**
```dart
try {
  await apiCall();
} catch (e) {
  print('Error: $e');
  AppToast.error('Failed to load data');
}
```

**Handle specific errors:**
```dart
try {
  await apiCall();
} on DioException catch (e) {
  if (e.response?.statusCode == 401) {
    // Handle unauthorized
  } else if (e.response?.statusCode == 404) {
    // Handle not found
  }
} catch (e) {
  // Handle other errors
}
```

---

## 23. Critical Code Patterns

### 23.1 Safe setState Pattern

```dart
// Always check mounted before setState
void _updateData() async {
  final data = await fetchData();
  
  if (mounted) {  // ✅ Check mounted
    setState(() {
      _data = data;
    });
  }
}
```

### 23.2 Stream Subscription Pattern

```dart
class _MyScreenState extends State<MyScreen> {
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = myStream.listen((data) {
      if (mounted) {
        setState(() => _data = data);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();  // ✅ Always cancel
    super.dispose();
  }
}
```

### 23.3 Async Button Pattern

```dart
bool _isProcessing = false;

void _onButtonPressed() async {
  if (_isProcessing) return;  // ✅ Prevent double-tap
  
  setState(() => _isProcessing = true);
  
  try {
    await performAction();
    AppToast.success('Success!');
  } catch (e) {
    AppToast.error('Error: $e');
  } finally {
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }
}

ElevatedButton(
  onPressed: _isProcessing ? null : _onButtonPressed,
  child: _isProcessing 
      ? CircularProgressIndicator() 
      : Text('Submit'),
)
```

### 23.4 Form Validation Pattern

```dart
final _formKey = GlobalKey<FormState>();
final _emailController = TextEditingController();

Form(
  key: _formKey,
  child: Column(
    children: [
      TextFormField(
        controller: _emailController,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter email';
          }
          if (!value.contains('@')) {
            return 'Please enter valid email';
          }
          return null;
        },
      ),
      ElevatedButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            // Form is valid, submit
            _submitForm();
          }
        },
        child: Text('Submit'),
      ),
    ],
  ),
)

@override
void dispose() {
  _emailController.dispose();  // ✅ Always dispose controllers
  super.dispose();
}
```

### 23.5 Provider Pattern

```dart
// Define provider
class CartProvider extends ChangeNotifier {
  final List<Item> _items = [];
  
  List<Item> get items => List.unmodifiable(_items);
  
  void addItem(Item item) {
    _items.add(item);
    notifyListeners();  // ✅ Always notify
  }
  
  void removeItem(Item item) {
    _items.remove(item);
    notifyListeners();
  }
  
  void clear() {
    _items.clear();
    notifyListeners();
  }
}

// Register in main.dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => CartProvider()),
  ],
  child: MyApp(),
)

// Use in widget (watch for rebuilds)
Widget build(BuildContext context) {
  final cart = context.watch<CartProvider>();
  return Text('${cart.items.length} items');
}

// Use in callback (read without rebuild)
void _onButtonPressed() {
  context.read<CartProvider>().addItem(item);
}
```

---

## 24. Troubleshooting Guide

### 24.1 Common Errors

#### Error: "setState() called after dispose()"
**Cause:** Calling setState on a widget that's no longer in the tree

**Solution:**
```dart
// Add mounted check
if (mounted) {
  setState(() {
    _data = newData;
  });
}
```

#### Error: "Stream already has a listener"
**Cause:** Multiple listeners on the same stream

**Solution:**
```dart
// Cancel old subscription before creating new one
await _subscription?.cancel();
_subscription = myStream.listen((data) {
  // ...
});
```

#### Error: "Bad state: Cannot add new events after calling close"
**Cause:** Adding to a closed stream

**Solution:**
```dart
// Check if stream is closed before adding
if (!myStream.isClosed) {
  myStream.add(data);
}
```

#### Error: "The method '[]' was called on null"
**Cause:** Accessing property on null object

**Solution:**
```dart
// Use null-aware operators
final name = user?.name ?? 'Unknown';

// Or check for null first
if (user != null) {
  print(user.name);
}
```

#### Error: "Failed assertion: boolean expression must not be null"
**Cause:** Using null in boolean expression

**Solution:**
```dart
// Provide default value
final isActive = data['isActive'] ?? false;

// Or check for null
if (data['isActive'] == true) {
  // ...
}
```

### 24.2 Network Issues

#### Problem: API calls failing
**Solutions:**
1. Check internet connection
2. Verify API base URL is correct
3. Check if backend server is running
4. Verify token is valid
5. Check Dio logs for request/response details

#### Problem: Token expired
**Solutions:**
1. Check if refresh token is valid
2. Verify token interceptor is working
3. Check if `/api/auth/refresh/` endpoint is accessible
4. Clear storage and login again

#### Problem: CORS errors
**Solutions:**
1. Backend needs to allow CORS
2. Check if backend has proper CORS headers
3. Use same protocol (HTTP/HTTPS) for frontend and backend

### 24.3 Build Issues

#### Problem: "Gradle build failed"
**Solutions:**
```bash
flutter clean
flutter pub get
cd android
./gradlew clean
cd ..
flutter build apk
```

#### Problem: "Pod install failed" (iOS)
**Solutions:**
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter build ios
```

#### Problem: "Version conflict"
**Solutions:**
```bash
flutter pub outdated
flutter pub upgrade
```

### 24.4 Performance Issues

#### Problem: App is slow
**Solutions:**
1. Check for unnecessary rebuilds (add print statements in build methods)
2. Use const constructors
3. Use ListView.builder instead of ListView
4. Cancel stream subscriptions
5. Dispose controllers
6. Use RepaintBoundary for expensive widgets

#### Problem: Memory leaks
**Solutions:**
1. Cancel all stream subscriptions in dispose()
2. Dispose all controllers in dispose()
3. Clear large lists when not needed
4. Use weak references where appropriate

### 24.5 Debugging Tools

**Flutter DevTools:**
```bash
flutter pub global activate devtools
flutter pub global run devtools
```

**Debug network requests:**
```dart
// Add logging interceptor
dio.interceptors.add(LogInterceptor(
  requestBody: true,
  responseBody: true,
));
```

**Debug widget tree:**
```dart
debugDumpApp();
debugDumpRenderTree();
```

**Debug layout issues:**
```dart
debugPaintSizeEnabled = true;
```

---

## 25. Monitoring & Logging

### 25.1 Console Logging

**Use print for debugging:**
```dart
print('User ID: $userId');
print('Response: ${response.data}');
```

**Use debugPrint for large output:**
```dart
debugPrint('Large data: $data', wrapWidth: 1024);
```

**Remove logs in production:**
```dart
if (kDebugMode) {
  print('Debug info: $info');
}
```

### 25.2 Error Logging

**Log errors with stack trace:**
```dart
try {
  await riskyOperation();
} catch (e, stackTrace) {
  print('Error: $e');
  print('Stack trace: $stackTrace');
  
  // Send to error tracking service
  // FirebaseCrashlytics.instance.recordError(e, stackTrace);
}
```

### 25.3 Performance Monitoring

**Measure operation time:**
```dart
final stopwatch = Stopwatch()..start();
await expensiveOperation();
stopwatch.stop();
print('Operation took: ${stopwatch.elapsedMilliseconds}ms');
```

**Monitor frame rate:**
```dart
// In main.dart
SchedulerBinding.instance.addTimingsCallback((timings) {
  for (var timing in timings) {
    if (timing.buildDuration.inMilliseconds > 16) {
      print('Slow frame: ${timing.buildDuration.inMilliseconds}ms');
    }
  }
});
```

### 25.4 Analytics (Future)

**Firebase Analytics setup:**
```dart
import 'package:firebase_analytics/firebase_analytics.dart';

final analytics = FirebaseAnalytics.instance;

// Log events
await analytics.logEvent(
  name: 'invoice_created',
  parameters: {
    'customer_id': customerId,
    'total_amount': totalAmount,
  },
);

// Log screen views
await analytics.logScreenView(screenName: 'POS Screen');
```

---

## 26. Future Roadmap

### 26.1 Q4 2026 (October - December)

#### High Priority
- **Offline Mode:** Cache data locally, sync when online
- **Push Notifications:** Notify when orders are confirmed/rejected
- **Barcode Scanning:** Scan product barcodes in POS

#### Medium Priority
- **Multi-language Support:** Bengali and English
- **Export to PDF:** Export closing sheet to PDF
- **Advanced Reporting:** Charts and graphs

### 26.2 Q1 2027 (January - March)

#### High Priority
- **Signature Capture:** Capture customer signature on delivery
- **Photo Attachments:** Attach photos to orders/samples
- **Route Optimization:** Suggest optimal visit routes

#### Medium Priority
- **Customer Portal:** Web portal for customers to view orders
- **Inventory Alerts:** Notify when stock is low
- **Advanced Analytics:** Predictive sales analysis

### 26.3 Q2 2027 (April - June)

#### High Priority
- **AI Assistant:** Chatbot for common questions
- **Voice Commands:** Voice-activated POS
- **Integration:** Connect with accounting software

#### Medium Priority
- **Gamification:** Rewards for top performers
- **Training Module:** In-app training videos
- **Feedback System:** Collect customer feedback

### 26.4 Long-term Vision

- **Marketplace:** Allow customers to order directly
- **Delivery Tracking:** Real-time delivery tracking
- **Payment Gateway:** Integrated payment processing
- **Multi-tenant:** Support multiple pharma companies

---

## 27. Appendices

### Appendix A: Environment Variables

```bash
# .env file
API_BASE_URL=https://server-crescentpharmabackend-l4ajai-5ed25b-62-84-177-235.sslip.io
APP_KEY=your_app_key_here
MAPBOX_TOKEN=your_mapbox_token_here  # Not used (using OSM)
```

### Appendix B: Dependencies

**File:** `pubspec.yaml`

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  provider: ^6.1.2
  rxdart: ^0.27.7
  
  # Navigation
  get: ^4.6.6
  
  # Network
  dio: ^5.4.1
  
  # Storage
  get_storage: ^2.1.1
  shared_preferences: ^2.2.2
  
  # Location
  geolocator: ^11.0.0
  geocoding: ^3.0.0
  flutter_map: ^6.1.0
  latlong2: ^0.9.0
  
  # Background Service
  flutter_background_service: ^5.0.5
  flutter_local_notifications: ^17.0.0
  
  # UI
  flutter_easyloading: ^3.0.5
  permission_handler: ^11.3.0
  
  # Utils
  http: ^1.2.0
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

### Appendix C: Android Permissions

**File:** `android/app/src/main/AndroidManifest.xml`

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
```

### Appendix D: Backend Admin Tasks

**Required Setup (via Django Admin):**

1. **Create Office Locations:**
   - HR → Office locations
   - Add offices with latitude, longitude, radius
   - Note: Geofence validation is disabled, but locations are still tracked

2. **Create Stock Batches:**
   - Inventory → Stock levels
   - Add batches for each product with warehouse
   - Example: Product 17 (Omeprazole) → Batch BATCH-2026-0011 → Warehouse 1

3. **Create Sales Targets:**
   - Marketing → Targets
   - Assign to MPOs
   - Set target amounts and periods

4. **Create Warehouses:**
   - Inventory → Warehouses
   - Example: Central Warehouse Dhaka (ID: 1)

5. **Create Customers:**
   - Customers → Customers
   - Or let MPOs add via app

6. **Create Products:**
   - Inventory → Products
   - Set prices (TP, MRP, selling), VAT, categories

7. **Approve Orders:**
   - Orders → Customer orders
   - Change status from PENDING to CONFIRMED
   - This makes orders appear in monthly closing sheet

### Appendix E: API Error Codes

| Code | Meaning | Action |
|------|---------|--------|
| 200 | OK | Success |
| 201 | Created | Success (POST) |
| 204 | No Content | Success (DELETE) |
| 400 | Bad Request | Check request format |
| 401 | Unauthorized | Token expired or invalid |
| 403 | Forbidden | No permission |
| 404 | Not Found | Resource doesn't exist |
| 500 | Internal Server Error | Backend error |

### Appendix F: Contact Information

**Backend Team:**
- Email: backend@crescentpharma.com
- Slack: #backend-support

**Mobile Team:**
- Email: mobile@crescentpharma.com
- Slack: #mobile-support

**Project Manager:**
- Email: pm@crescentpharma.com
- Slack: @project-manager

---

## ✅ Final Notes for the Next Developer

### Critical Things to Remember

1. **Always test in release mode** for background service issues
2. **Always add `==` and `hashCode`** to models used in dropdowns
3. **Always add `@pragma('vm:entry-point')`** to background isolate functions
4. **Save auth tokens to BOTH** GetStorage and SharedPreferences
5. **Use `Get.offAllNamed(Routes.LOGIN)`** for logout (clears navigation stack)
6. **Check `mounted` before `setState`** after async operations
7. **Use `as_draft` flag** for draft vs invoice creation
8. **Stock must exist in database** before POS can create orders (use Django admin)
9. **Use import aliases** when there are duplicate model classes
10. **Check response format** before parsing (could be `data`, `results`, or direct list)
11. **Orders must be CONFIRMED** by admin to appear in monthly closing sheet
12. **Multi-shift attendance** uses shift numbers (1 = Morning, 2 = Evening)
13. **Location area names** are fetched via reverse geocoding
14. **TP/MRP prices** are stored separately in ProductModel

### Quick Reference Commands

```bash
# Run in debug mode
flutter run

# Build release APK
flutter build apk --release

# Run tests
flutter test

# Clean and rebuild
flutter clean && flutter pub get

# Check for outdated packages
flutter pub outdated

# Format code
dart format lib/

# Analyze code
flutter analyze
```


**Document Version:** 2.0 (Complete Rewrite with September 2026 Updates)  
**Last Updated:** September 14, 2026  
