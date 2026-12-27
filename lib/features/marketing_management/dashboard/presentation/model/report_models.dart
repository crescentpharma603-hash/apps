class LiveSalesCommissionModel {
  int? mpoId;
  String? employeeName;
  String? employeeId;
  String? totalTargetRevenue;
  String? totalAchievedRevenue;
  double? overallAchievementPercentage;
  String? totalEarnedCommission;
  List<CommissionBreakdown>? commissionBreakdown;

  LiveSalesCommissionModel(
      {this.mpoId,
      this.employeeName,
      this.employeeId,
      this.totalTargetRevenue,
      this.totalAchievedRevenue,
      this.overallAchievementPercentage,
      this.totalEarnedCommission,
      this.commissionBreakdown});

  LiveSalesCommissionModel.fromJson(Map<String, dynamic> json) {
    mpoId = json['mpoId'];
    employeeName = json['employeeName']?.toString();
    employeeId = json['employeeId']?.toString();
    totalTargetRevenue = json['totalTargetRevenue']?.toString();
    totalAchievedRevenue = json['totalAchievedRevenue']?.toString();
    overallAchievementPercentage = json['overallAchievementPercentage'] != null
        ? (json['overallAchievementPercentage'] as num).toDouble()
        : null;
    totalEarnedCommission = json['totalEarnedCommission']?.toString();
    if (json['commissionBreakdown'] != null) {
      commissionBreakdown = <CommissionBreakdown>[];
      json['commissionBreakdown'].forEach((v) {
        commissionBreakdown!.add(CommissionBreakdown.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['mpoId'] = mpoId;
    data['employeeName'] = employeeName;
    data['employeeId'] = employeeId;
    data['totalTargetRevenue'] = totalTargetRevenue;
    data['totalAchievedRevenue'] = totalAchievedRevenue;
    data['overallAchievementPercentage'] = overallAchievementPercentage;
    data['totalEarnedCommission'] = totalEarnedCommission;
    if (commissionBreakdown != null) {
      data['commissionBreakdown'] =
          commissionBreakdown!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class CommissionBreakdown {
  int? targetId;
  String? title;
  String? targetAmount;
  String? achievedAmount;
  double? achievementPercentage;
  String? incentiveTier;
  double? commissionRatePercentage;
  String? earnedCommissionAmount;
  bool? isAchieved;

  CommissionBreakdown(
      {this.targetId,
      this.title,
      this.targetAmount,
      this.achievedAmount,
      this.achievementPercentage,
      this.incentiveTier,
      this.commissionRatePercentage,
      this.earnedCommissionAmount,
      this.isAchieved});

  CommissionBreakdown.fromJson(Map<String, dynamic> json) {
    targetId = json['targetId'];
    title = json['title'];
    targetAmount = json['targetAmount'];
    achievedAmount = json['achievedAmount'];
    achievementPercentage = json['achievementPercentage'] != null
        ? (json['achievementPercentage'] as num).toDouble()
        : null;
    incentiveTier = json['incentiveTier'];
    commissionRatePercentage = json['commissionRatePercentage'] != null
        ? (json['commissionRatePercentage'] as num).toDouble()
        : null;
    earnedCommissionAmount = json['earnedCommissionAmount'];
    isAchieved = json['isAchieved'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['targetId'] = targetId;
    data['title'] = title;
    data['targetAmount'] = targetAmount;
    data['achievedAmount'] = achievedAmount;
    data['achievementPercentage'] = achievementPercentage;
    data['incentiveTier'] = incentiveTier;
    data['commissionRatePercentage'] = commissionRatePercentage;
    data['earnedCommissionAmount'] = earnedCommissionAmount;
    data['isAchieved'] = isAchieved;
    return data;
  }
}

class TargetAchievementModel {
  int? assignedTargetsCount;
  String? overallTargetAmount;
  String? overallActualSales;
  double? overallAchievementPercentage;
  List<TargetsBreakdown>? targetsBreakdown;

  TargetAchievementModel(
      {this.assignedTargetsCount,
      this.overallTargetAmount,
      this.overallActualSales,
      this.overallAchievementPercentage,
      this.targetsBreakdown});

  TargetAchievementModel.fromJson(Map<String, dynamic> json) {
    // ✅ Handle both old and new field names
    assignedTargetsCount = json['assignedTargetsCount'] ?? json['totalTargetsAssigned'];
    overallTargetAmount = json['overallTargetAmount'] ?? json['totalTargetRevenue'];
    overallActualSales = json['overallActualSales'] ?? json['totalAchievedRevenue'];
    overallAchievementPercentage =
        (json['overallAchievementPercentage'] as num?)?.toDouble();

    // ✅ Handle both 'targetsBreakdown' and 'targets'
    final targetsData = json['targetsBreakdown'] ?? json['targets'];
    if (targetsData != null) {
      targetsBreakdown = <TargetsBreakdown>[];
      targetsData.forEach((v) {
        targetsBreakdown!.add(TargetsBreakdown.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['assignedTargetsCount'] = assignedTargetsCount;
    data['overallTargetAmount'] = overallTargetAmount;
    data['overallActualSales'] = overallActualSales;
    data['overallAchievementPercentage'] = overallAchievementPercentage;
    if (targetsBreakdown != null) {
      data['targetsBreakdown'] =
          targetsBreakdown!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class TargetsBreakdown {
  int? targetId;
  String? title;
  String? targetAmount;
  String? actualSalesAmount;
  double? achievementPercentage;
  List<ProductBreakdown>? productBreakdown;

  TargetsBreakdown(
      {this.targetId,
      this.title,
      this.targetAmount,
      this.actualSalesAmount,
      this.achievementPercentage,
      this.productBreakdown});

  TargetsBreakdown.fromJson(Map<String, dynamic> json) {
    targetId = json['targetId'];
    title = json['title'];
    targetAmount = json['targetAmount'];
    actualSalesAmount = json['actualSalesAmount'];
    achievementPercentage = json['achievementPercentage'] != null
        ? (json['achievementPercentage'] as num).toDouble()
        : null;
    if (json['productBreakdown'] != null) {
      productBreakdown = <ProductBreakdown>[];
      json['productBreakdown'].forEach((v) {
        productBreakdown!.add(ProductBreakdown.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['targetId'] = targetId;
    data['title'] = title;
    data['targetAmount'] = targetAmount;
    data['actualSalesAmount'] = actualSalesAmount;
    data['achievementPercentage'] = achievementPercentage;
    if (productBreakdown != null) {
      data['productBreakdown'] =
          productBreakdown!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class ProductBreakdown {
  int? productId;
  String? productName;
  int? targetQuantity;
  int? actualQuantitySold;
  double? quantityAchievementPercentage;

  ProductBreakdown(
      {this.productId,
      this.productName,
      this.targetQuantity,
      this.actualQuantitySold,
      this.quantityAchievementPercentage});

  ProductBreakdown.fromJson(Map<String, dynamic> json) {
    productId = json['productId'];
    productName = json['productName'];
    targetQuantity = json['targetQuantity'];
    actualQuantitySold = json['actualQuantitySold'];
    quantityAchievementPercentage = json['quantityAchievementPercentage'] != null
        ? (json['quantityAchievementPercentage'] as num).toDouble()
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['productId'] = productId;
    data['productName'] = productName;
    data['targetQuantity'] = targetQuantity;
    data['actualQuantitySold'] = actualQuantitySold;
    data['quantityAchievementPercentage'] = quantityAchievementPercentage;
    return data;
  }
}
