class OfficeLocationModel {
  int? id;
  String? name;
  double? latitude;
  double? longitude;
  int? radiusMeters;
  String? address;

  OfficeLocationModel({this.id, this.name, this.latitude, this.longitude, this.radiusMeters, this.address});

  OfficeLocationModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    latitude = json['latitude']?.toDouble();
    longitude = json['longitude']?.toDouble();
    radiusMeters = json['radius_meters'] ?? json['radius'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['radius_meters'] = radiusMeters;
    data['address'] = address;
    return data;
  }
}

class TodayAttendanceModel {
  int? id;
  String? date;
  int? shift;
  String? checkInTime;
  String? checkOutTime;
  String? status;
  String? checkInLocationName;
  String? checkOutLocationName;
  bool? isLate;

  TodayAttendanceModel({this.id, this.date, this.shift, this.checkInTime, this.checkOutTime, this.status, this.checkInLocationName, this.checkOutLocationName, this.isLate});

  TodayAttendanceModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    date = json['date'];
    shift = json['shift'];
    checkInTime = json['checkInTime'];
    checkOutTime = json['checkOutTime'];
    status = json['status'];
    checkInLocationName = json['checkInLocationName'];
    checkOutLocationName = json['checkOutLocationName'];
    isLate = json['isLate'];
  }

  bool get isCheckedIn => checkInTime != null && checkOutTime == null;
  bool get isCheckedOut => checkInTime != null && checkOutTime != null;
}

class AttendanceSummaryModel {
  int? presentDays;
  int? lateDays;
  int? absentDays;
  int? totalDays;
  double? attendancePercentage;

  AttendanceSummaryModel({this.presentDays, this.lateDays, this.absentDays, this.totalDays, this.attendancePercentage});

  AttendanceSummaryModel.fromJson(Map<String, dynamic> json) {
    presentDays = json['present_days'] ?? json['presentDays'];
    lateDays = json['late_days'] ?? json['lateDays'];
    absentDays = json['absent_days'] ?? json['absentDays'];
    totalDays = json['total_days'] ?? json['totalDays'];
    attendancePercentage = (json['attendance_percentage'] ?? json['attendancePercentage'])?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['present_days'] = presentDays;
    data['late_days'] = lateDays;
    data['absent_days'] = absentDays;
    data['total_days'] = totalDays;
    data['attendance_percentage'] = attendancePercentage;
    return data;
  }
}

class CheckInResponseModel {
  int? id;
  String? date;
  int? shift;
  String? checkInTime;
  String? status;
  String? checkInLocationName;
  bool? isLate;

  CheckInResponseModel({this.id, this.date, this.shift, this.checkInTime, this.status, this.checkInLocationName, this.isLate});

  CheckInResponseModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    date = json['date'];
    shift = json['shift'];
    checkInTime = json['checkInTime'];
    status = json['status'];
    checkInLocationName = json['checkInLocationName'];
    isLate = json['isLate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['date'] = date;
    data['shift'] = shift;
    data['checkInTime'] = checkInTime;
    data['status'] = status;
    data['checkInLocationName'] = checkInLocationName;
    data['isLate'] = isLate;
    return data;
  }
}
