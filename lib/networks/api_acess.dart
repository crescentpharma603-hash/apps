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
import '../features/marketing_management/tracking/data/rx.dart';
import 'package:rxdart/rxdart.dart';

PostLoginRx postLoginRx = PostLoginRx(
  empty: LoginResponseModel(),
  dataFetcher: BehaviorSubject<LoginResponseModel>(),
);

GetProfileRx getProfileRx = GetProfileRx(
  empty: UserModel(),
  dataFetcher: BehaviorSubject<UserModel>(),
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

PostCheckInRx postCheckInRx = PostCheckInRx(
  empty: CheckInResponseModel(),
  dataFetcher: BehaviorSubject<CheckInResponseModel>(),
);

PostCheckOutRx postCheckOutRx = PostCheckOutRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

GetTrackingStatusRx getTrackingStatusRx = GetTrackingStatusRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

PostToggleTrackingRx postToggleTrackingRx = PostToggleTrackingRx(
  empty: null,
  dataFetcher: BehaviorSubject<dynamic>(),
);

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
