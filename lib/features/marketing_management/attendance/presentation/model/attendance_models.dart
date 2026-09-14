class OfficeLocationModel {
  int? id;
  String? name;
  double? latitude;
  double? longitude;
  int? radiusMeters;
  String? address;
  bool? isActive;

  OfficeLocationModel({
    this.id,
    this.name,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.address,
    this.isActive,
  });

  OfficeLocationModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    latitude = _parseDouble(json['latitude']);
    longitude = _parseDouble(json['longitude']);
    radiusMeters = json['radiusMeters'] ?? json['radius_meters'] ?? json['radius'];
    address = json['address'];
    isActive = json['isActive'] ?? true;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      'address': address,
      'isActive': isActive,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OfficeLocationModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// ✅ ENHANCED: Multi-shift support
class TodayAttendanceModel {
  String? date;
  bool? hasCheckedIn;
  List<AttendanceRecord>? records;

  TodayAttendanceModel({
    this.date,
    this.hasCheckedIn,
    this.records,
  });

  TodayAttendanceModel.fromJson(Map<String, dynamic> json) {
    date = json['date'];
    hasCheckedIn = json['hasCheckedIn'] ?? false;

    if (json['records'] != null && json['records'] is List) {
      records = <AttendanceRecord>[];
      for (var record in json['records']) {
        records!.add(AttendanceRecord.fromJson(record));
      }
    } else {
      records = [];
    }
  }

  // ✅ NEW: Get record by shift number
  AttendanceRecord? getRecordByShift(int shiftNumber) {
    if (records == null || records!.isEmpty) return null;
    try {
      return records!.firstWhere((r) => r.shift == shiftNumber);
    } catch (e) {
      return null;
    }
  }

  // ✅ NEW: Morning shift (shift = 1)
  AttendanceRecord? get morningShift => getRecordByShift(1);

  // ✅ NEW: Evening shift (shift = 2)
  AttendanceRecord? get eveningShift => getRecordByShift(2);

  // ✅ NEW: Check if specific shift is checked in
  bool isShiftCheckedIn(int shiftNumber) {
    final record = getRecordByShift(shiftNumber);
    return record != null && record.checkInTime != null && record.checkOutTime == null;
  }

  // ✅ NEW: Check if specific shift is completed
  bool isShiftCompleted(int shiftNumber) {
    final record = getRecordByShift(shiftNumber);
    return record != null && record.checkInTime != null && record.checkOutTime != null;
  }

  // ✅ NEW: Get active record ID for specific shift
  int? getActiveRecordIdForShift(int shiftNumber) {
    final record = getRecordByShift(shiftNumber);
    if (record != null && record.checkInTime != null && record.checkOutTime == null) {
      return record.id;
    }
    return null;
  }

  // Legacy getters (for backward compatibility)
  bool get isCheckedIn => hasCheckedIn == true && checkOutTime == null;
  bool get isCheckedOut => hasCheckedIn == true && checkOutTime != null;
  bool get isCompleted => isCheckedOut;

  String? get checkInTime {
    if (records == null || records!.isEmpty) return null;
    return records!.first.checkInTime;
  }

  String? get checkOutTime {
    if (records == null || records!.isEmpty) return null;
    return records!.first.checkOutTime;
  }

  int? get activeRecordId {
    if (records == null || records!.isEmpty) return null;
    final activeRecord = records!.firstWhere(
          (r) => r.checkInTime != null && r.checkOutTime == null,
      orElse: () => records!.first,
    );
    return activeRecord.id;
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'hasCheckedIn': hasCheckedIn,
      'records': records?.map((r) => r.toJson()).toList(),
    };
  }
}

class AttendanceRecord {
  int? id;
  String? username;
  String? employeeId;
  String? date;
  int? shift;
  String? status;
  String? checkInMethod;
  String? checkInTime;
  String? checkOutTime;
  String? latitude;
  String? longitude;
  String? notes;
  String? checkInLocationName;
  String? checkOutLocationName;
  String? createdAt;
  String? updatedAt;
  int? userId;

  AttendanceRecord({
    this.id,
    this.username,
    this.employeeId,
    this.date,
    this.shift,
    this.status,
    this.checkInMethod,
    this.checkInTime,
    this.checkOutTime,
    this.latitude,
    this.longitude,
    this.notes,
    this.checkInLocationName,
    this.checkOutLocationName,
    this.createdAt,
    this.updatedAt,
    this.userId,
  });

  AttendanceRecord.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    username = json['username'];
    employeeId = json['employeeId'];
    date = json['date'];
    shift = json['shift'];
    status = json['status'];
    checkInMethod = json['checkInMethod'];
    checkInTime = json['checkInTime'];
    checkOutTime = json['checkOutTime'];
    latitude = json['latitude']?.toString();
    longitude = json['longitude']?.toString();
    notes = json['notes'];
    checkInLocationName = json['checkInLocationName'];
    checkOutLocationName = json['checkOutLocationName'];
    createdAt = json['createdAt'];
    updatedAt = json['updatedAt'];
    userId = json['user'];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'employeeId': employeeId,
      'date': date,
      'shift': shift,
      'status': status,
      'checkInMethod': checkInMethod,
      'checkInTime': checkInTime,
      'checkOutTime': checkOutTime,
      'latitude': latitude,
      'longitude': longitude,
      'notes': notes,
      'checkInLocationName': checkInLocationName,
      'checkOutLocationName': checkOutLocationName,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'user': userId,
    };
  }

  // ✅ NEW: Helper to get shift name
  String get shiftName {
    switch (shift) {
      case 1:
        return 'Morning Shift';
      case 2:
        return 'Evening Shift';
      default:
        return 'Shift $shift';
    }
  }

  // ✅ NEW: Check if this record is active (checked in but not out)
  bool get isActive => checkInTime != null && checkOutTime == null;

  // ✅ NEW: Check if this record is completed
  bool get isCompleted => checkInTime != null && checkOutTime != null;
}

class AttendanceSummaryModel {
  int? month;
  int? year;
  int? presentDays;
  int? lateDays;
  int? halfDay;
  int? absentDays;
  int? onLeave;
  int? totalRecords;

  AttendanceSummaryModel({
    this.month,
    this.year,
    this.presentDays,
    this.lateDays,
    this.halfDay,
    this.absentDays,
    this.onLeave,
    this.totalRecords,
  });

  AttendanceSummaryModel.fromJson(Map<String, dynamic> json) {
    month = json['month'];
    year = json['year'];

    final summary = json['summary'] ?? json;

    presentDays = summary['present'] ?? summary['presentDays'] ?? summary['present_days'] ?? 0;
    lateDays = summary['late'] ?? summary['lateDays'] ?? summary['late_days'] ?? 0;
    halfDay = summary['halfDay'] ?? summary['half_day'] ?? 0;
    absentDays = summary['absent'] ?? summary['absentDays'] ?? summary['absent_days'] ?? 0;
    onLeave = summary['onLeave'] ?? summary['on_leave'] ?? 0;
    totalRecords = summary['totalRecords'] ?? summary['total_records'] ?? 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'month': month,
      'year': year,
      'summary': {
        'present': presentDays,
        'late': lateDays,
        'halfDay': halfDay,
        'absent': absentDays,
        'onLeave': onLeave,
        'totalRecords': totalRecords,
      },
    };
  }
}

class CheckInResponseModel {
  String? message;
  AttendanceRecord? data;

  CheckInResponseModel({
    this.message,
    this.data,
  });

  CheckInResponseModel.fromJson(Map<String, dynamic> json) {
    message = json['message'];
    if (json['data'] != null) {
      data = AttendanceRecord.fromJson(json['data']);
    }
  }

  int? get id => data?.id;
  String? get checkInTime => data?.checkInTime;
  String? get checkOutTime => data?.checkOutTime;
  String? get status => data?.status;

  Map<String, dynamic> toJson() {
    return {
      'message': message,
      'data': data?.toJson(),
    };
  }
}