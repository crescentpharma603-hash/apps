class CheckInResponseModel {
  int? id;
  String? date;
  int? shift;
  String? checkInTime;
  String? status;
  String? checkInLocationName;
  bool? isLate;

  CheckInResponseModel(
      {this.id,
      this.date,
      this.shift,
      this.checkInTime,
      this.status,
      this.checkInLocationName,
      this.isLate});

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
