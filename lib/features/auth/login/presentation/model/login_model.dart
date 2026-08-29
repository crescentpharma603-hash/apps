class LoginResponseModel {
  String? access;
  String? refresh;
  UserModel? user;

  LoginResponseModel({this.access, this.refresh, this.user});

  LoginResponseModel.fromJson(Map<String, dynamic> json) {
    access = json['access'];
    refresh = json['refresh'];
    user = json['user'] != null ? UserModel.fromJson(json['user']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['access'] = access;
    data['refresh'] = refresh;
    if (user != null) {
      data['user'] = user!.toJson();
    }
    return data;
  }
}

class UserModel {
  int? id;
  String? username;
  String? email;
  String? firstName;
  String? lastName;
  String? employeeId;
  String? roleStr;
  RoleModel? roleObj;
  String? contact;
  bool? locationBoundedAttendance;

  UserModel(
      {this.id,
      this.username,
      this.email,
      this.firstName,
      this.lastName,
      this.employeeId,
      this.roleStr,
      this.roleObj,
      this.contact,
      this.locationBoundedAttendance});

  UserModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    username = json['username'];
    email = json['email'];
    firstName = json['firstName'];
    lastName = json['lastName'];
    employeeId = json['employeeId'];
    if (json['role'] is String) {
      roleStr = json['role'];
    } else if (json['role'] is Map) {
      roleObj = RoleModel.fromJson(json['role']);
    }
    contact = json['contact'];
    locationBoundedAttendance = json['locationBoundedAttendance'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['username'] = username;
    data['email'] = email;
    data['firstName'] = firstName;
    data['lastName'] = lastName;
    data['employeeId'] = employeeId;
    if (roleObj != null) {
      data['role'] = roleObj!.toJson();
    } else if (roleStr != null) {
      data['role'] = roleStr;
    }
    data['contact'] = contact;
    data['locationBoundedAttendance'] = locationBoundedAttendance;
    return data;
  }
}

class RoleModel {
  int? id;
  String? roleName;

  RoleModel({this.id, this.roleName});

  RoleModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    roleName = json['roleName'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['roleName'] = roleName;
    return data;
  }
}
