class DoctorModel {
  int? id;
  String? doctorCode;
  String? name;
  String? degrees;
  String? specialty;
  String? bmdcRegNumber;
  String? chamberOrHospitalName;
  String? visitingShift;
  String? phone;
  String? address;

  DoctorModel(
      {this.id,
      this.doctorCode,
      this.name,
      this.degrees,
      this.specialty,
      this.bmdcRegNumber,
      this.chamberOrHospitalName,
      this.visitingShift,
      this.phone,
      this.address});

  DoctorModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    doctorCode = json['doctorCode'];
    name = json['name'];
    degrees = json['degrees'];
    specialty = json['specialty'];
    bmdcRegNumber = json['bmdcRegNumber'];
    chamberOrHospitalName = json['chamberOrHospitalName'];
    visitingShift = json['visitingShift'];
    phone = json['phone'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['doctorCode'] = doctorCode;
    data['name'] = name;
    data['degrees'] = degrees;
    data['specialty'] = specialty;
    data['bmdcRegNumber'] = bmdcRegNumber;
    data['chamberOrHospitalName'] = chamberOrHospitalName;
    data['visitingShift'] = visitingShift;
    data['phone'] = phone;
    data['address'] = address;
    return data;
  }
}

class DoctorSampleModel {
  int? id;
  String? distributionNumber;
  String? doctorName;
  String? doctorSpecialty;
  String? distributionDate;
  String? status;
  List<SampleItem>? items;

  DoctorSampleModel(
      {this.id,
      this.distributionNumber,
      this.doctorName,
      this.doctorSpecialty,
      this.distributionDate,
      this.status,
      this.items});

  DoctorSampleModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    distributionNumber = json['distributionNumber'];
    doctorName = json['doctorName'];
    doctorSpecialty = json['doctorSpecialty'];
    distributionDate = json['distributionDate'];
    status = json['status'];
    if (json['items'] != null) {
      items = <SampleItem>[];
      json['items'].forEach((v) {
        items!.add(SampleItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['distributionNumber'] = distributionNumber;
    data['doctorName'] = doctorName;
    data['doctorSpecialty'] = doctorSpecialty;
    data['distributionDate'] = distributionDate;
    data['status'] = status;
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class SampleItem {
  String? productName;
  String? batchNumber;
  int? quantity;

  SampleItem({this.productName, this.batchNumber, this.quantity});

  SampleItem.fromJson(Map<String, dynamic> json) {
    productName = json['productName'];
    batchNumber = json['batchNumber'];
    quantity = json['quantity'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['productName'] = productName;
    data['batchNumber'] = batchNumber;
    data['quantity'] = quantity;
    return data;
  }
}
