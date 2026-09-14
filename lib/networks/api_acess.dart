import '../features/auth/login/data/rx.dart';
import '../features/auth/login/presentation/model/login_model.dart';
import '../features/marketing_management/dashboard/data/rx.dart';
import '../features/marketing_management/dashboard/presentation/model/report_models.dart';
import '../features/marketing_management/closing/data/rx.dart';
import '../features/marketing_management/closing/presentation/model/closing_model.dart';
import '../features/marketing_management/pos/data/rx.dart';
import '../features/marketing_management/pos/presentation/model/pos_models.dart';
import '../features/marketing_management/booking/data/rx.dart';
import '../features/marketing_management/booking/presentation/model/order_model.dart';
import '../features/marketing_management/distribution/data/rx.dart';
import '../features/marketing_management/distribution/presentation/model/distribution_models.dart';
import '../features/marketing_management/attendance/data/rx.dart';
import '../features/marketing_management/attendance/presentation/model/attendance_models.dart';
import '../features/marketing_management/target_tracking/presentation/data/rx.dart';
import '../features/marketing_management/tracking/data/rx.dart';
import '../features/marketing_management/reporting/presentation/data/rx.dart';
import '../features/marketing_management/reporting/presentation/model/reporting_model.dart';
import '../features/profile/data/rx.dart';
import 'package:rxdart/rxdart.dart';

PostLoginRx postLoginRx = PostLoginRx(
  empty: LoginResponseModel(),
  dataFetcher: BehaviorSubject<LoginResponseModel>(),
);

GetProfileRx getProfileRx = GetProfileRx(
  empty: UserModel(),
  dataFetcher: BehaviorSubject<UserModel>(),
);

PatchProfileRx patchProfileRx = PatchProfileRx(
  empty: UserModel(),
  dataFetcher: BehaviorSubject<UserModel>(),
);
// Add this near the other product/warehouse Rx registrations:
GetStockLevelsRx getStockLevelsRx = GetStockLevelsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<StockLevelModel>>(),
);
PostChangePasswordRx postChangePasswordRx = PostChangePasswordRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

GetLiveSalesRx getLiveSalesRx = GetLiveSalesRx(
  empty: LiveSalesCommissionModel(),
  dataFetcher: BehaviorSubject<LiveSalesCommissionModel>(),
);

GetTargetAchievementRx getTargetAchievementRx = GetTargetAchievementRx(
  empty: TargetAchievementModel(),
  dataFetcher: BehaviorSubject<TargetAchievementModel>(),
);

GetMonthlyClosingRx getMonthlyClosingRx = GetMonthlyClosingRx(
  empty: MonthlyClosingModel(),
  dataFetcher: BehaviorSubject<MonthlyClosingModel>(),
);

GetCustomersRx getCustomersRx = GetCustomersRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<CustomerModel>>(),
);

PostCustomerRx postCustomerRx = PostCustomerRx(
  empty: CustomerModel(),
  dataFetcher: BehaviorSubject<CustomerModel>(),
);

GetProductsRx getProductsRx = GetProductsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<ProductModel>>(),
);

GetWarehousesRx getWarehousesRx = GetWarehousesRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<WarehouseModel>>(),
);

GetOrdersRx getOrdersRx = GetOrdersRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<OrderModel>>(),
);

PostOrderRx postOrderRx = PostOrderRx(
  empty: OrderModel(),
  dataFetcher: BehaviorSubject<OrderModel>(),
);

GetOrdersCountRx getOrdersCountRx = GetOrdersCountRx(
  empty: 0,
  dataFetcher: BehaviorSubject<int>(),
);

GetSamplesCountRx getSamplesCountRx = GetSamplesCountRx(
  empty: 0,
  dataFetcher: BehaviorSubject<int>(),
);

GetBookingsCountRx getBookingsCountRx = GetBookingsCountRx(
  empty: 0,
  dataFetcher: BehaviorSubject<int>(),
);

GetDoctorsRx getDoctorsRx = GetDoctorsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<DoctorModel>>(),
);

PostDoctorRx postDoctorRx = PostDoctorRx(
  empty: DoctorModel(),
  dataFetcher: BehaviorSubject<DoctorModel>(),
);

PostDoctorSampleRx postDoctorSampleRx = PostDoctorSampleRx(
  empty: DoctorSampleModel(),
  dataFetcher: BehaviorSubject<DoctorSampleModel>(),
);

GetDoctorSamplesRx getDoctorSamplesRx = GetDoctorSamplesRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<DoctorSampleModel>>(),
);

// Add this:
PostAttendanceRx postAttendanceRx = PostAttendanceRx(
  empty: CheckInResponseModel(),
  dataFetcher: BehaviorSubject<CheckInResponseModel>(),
);

GetTodayAttendanceRx getTodayAttendanceRx = GetTodayAttendanceRx(
  empty: TodayAttendanceModel(),
  dataFetcher: BehaviorSubject<TodayAttendanceModel>(),
);

GetAttendanceSummaryRx getAttendanceSummaryRx = GetAttendanceSummaryRx(
  empty: AttendanceSummaryModel(),
  dataFetcher: BehaviorSubject<AttendanceSummaryModel>(),
);

GetOfficeLocationsRx getOfficeLocationsRx = GetOfficeLocationsRx(
  empty: [],
  dataFetcher: BehaviorSubject<List<OfficeLocationModel>>(),
);

GetTrackingStatusRx getTrackingStatusRx = GetTrackingStatusRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

PostToggleTrackingRx postToggleTrackingRx = PostToggleTrackingRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);
// ✅ ADD THIS:

PostPingRx postPingRx = PostPingRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

PostBatchSyncRx postBatchSyncRx = PostBatchSyncRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

GetRouteHistoryRx getRouteHistoryRx = GetRouteHistoryRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

GetConsolidatedReportRx getConsolidatedReportRx = GetConsolidatedReportRx(
  empty: ConsolidatedReportModel(),
  dataFetcher: BehaviorSubject<ConsolidatedReportModel>(),
);

// Add this at the very bottom of the file
PostTargetRx postTargetRx = PostTargetRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

DeleteOrderRx deleteOrderRx = DeleteOrderRx(
  empty: false,
  dataFetcher: BehaviorSubject<bool>(),
);