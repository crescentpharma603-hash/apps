class LoginResponseModel {
  String? access;
  String? refresh;
  UserModel? user;

  LoginResponseModel({this.access, this.refresh, this.user});

  LoginResponseModel.fromJson(Map<String, dynamic> json) {
    access = json['access'];
    refresh = json['refresh'];

    // ✅ Backend sends user data in 'data' field, but accept both 'user' and 'data'
    final userData = json['user'] ?? json['data'];
    user = userData != null ? UserModel.fromJson(userData) : null;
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
  bool? isSuperuser;
  bool? isStaff;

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
      this.locationBoundedAttendance,
      this.isSuperuser,
      this.isStaff});

  UserModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    username = json['username'];
    email = json['email'];

    // ✅ Handle both nested (firstName/lastName) and flat (fullName/mpoFullName) structures
    firstName = json['firstName'] ?? json['first_name'];
    lastName = json['lastName'] ?? json['last_name'];

    // If firstName/lastName are missing, try to extract from fullName
    if ((firstName == null || firstName!.isEmpty) && json['fullName'] != null) {
      final parts = (json['fullName'] as String).split(' ');
      firstName = parts.isNotEmpty ? parts[0] : null;
      lastName = parts.length > 1 ? parts.sublist(1).join(' ') : null;
    }
    if ((firstName == null || firstName!.isEmpty) && json['mpoFullName'] != null) {
      final parts = (json['mpoFullName'] as String).split(' ');
      firstName = parts.isNotEmpty ? parts[0] : null;
      lastName = parts.length > 1 ? parts.sublist(1).join(' ') : null;
    }

    employeeId = json['employeeId'] ?? json['employee_id'];

    if (json['role'] is String) {
      roleStr = json['role'];
    } else if (json['role'] is Map) {
      roleObj = RoleModel.fromJson(json['role']);
    } else if (json['roleName'] != null) {
      roleStr = json['roleName'];
    }

    contact = json['contact'];
    locationBoundedAttendance =
        json['locationBoundedAttendance'] ?? json['location_bounded_attendance'];
    final rawSuperuser = json['isSuperuser'] ?? json['is_superuser'] ?? false;
    final isRoleSuperAdmin = (roleStr != null && roleStr!.toLowerCase().contains('super admin'));
    isSuperuser = (rawSuperuser == true) || isRoleSuperAdmin;
    isStaff = json['isStaff'] ?? json['is_staff'] ?? false;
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
    data['isSuperuser'] = isSuperuser;
    data['isStaff'] = isStaff;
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
