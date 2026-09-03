class ConsolidatedReportModel {
  List<TeamLeaderboardItem>? leaderboard;
  ConsolidatedPerformance? performance;

  ConsolidatedReportModel({this.leaderboard, this.performance});

  ConsolidatedReportModel.fromJson(Map<String, dynamic> json) {
    if (json['leaderboard'] != null) {
      leaderboard = (json['leaderboard'] as List)
          .map((e) => TeamLeaderboardItem.fromJson(e))
          .toList();
    }
    performance = json['performance'] != null
        ? ConsolidatedPerformance.fromJson(json['performance'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['leaderboard'] = leaderboard?.map((e) => e.toJson()).toList();
    data['performance'] = performance?.toJson();
    return data;
  }
}

class TeamLeaderboardItem {
  int? id;
  String? name;
  String? mpoName;
  double? achievedAmount;
  double? targetAmount;
  double? percentage;
  int? rank;

  TeamLeaderboardItem({this.id, this.name, this.mpoName, this.achievedAmount, this.targetAmount, this.percentage, this.rank});

  TeamLeaderboardItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    mpoName = json['mpo_name'] ?? json['name'];
    achievedAmount = (json['achieved_amount'] ?? json['achieved'] ?? 0).toDouble();
    targetAmount = (json['target_amount'] ?? json['target'] ?? 0).toDouble();
    percentage = (json['percentage'] ?? json['achievement_percentage'] ?? 0).toDouble();
    rank = json['rank'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['mpo_name'] = mpoName;
    data['achieved_amount'] = achievedAmount;
    data['target_amount'] = targetAmount;
    data['percentage'] = percentage;
    data['rank'] = rank;
    return data;
  }
}

class ConsolidatedPerformance {
  double? totalAchieved;
  double? totalTarget;
  double? overallPercentage;
  int? totalMembers;
  int? activeMembers;

  ConsolidatedPerformance({this.totalAchieved, this.totalTarget, this.overallPercentage, this.totalMembers, this.activeMembers});

  ConsolidatedPerformance.fromJson(Map<String, dynamic> json) {
    totalAchieved = (json['total_achieved'] ?? json['achieved'] ?? 0).toDouble();
    totalTarget = (json['total_target'] ?? json['target'] ?? 0).toDouble();
    overallPercentage = (json['overall_percentage'] ?? json['percentage'] ?? 0).toDouble();
    totalMembers = json['total_members'] ?? json['team_size'];
    activeMembers = json['active_members'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['total_achieved'] = totalAchieved;
    data['total_target'] = totalTarget;
    data['overall_percentage'] = overallPercentage;
    data['total_members'] = totalMembers;
    data['active_members'] = activeMembers;
    return data;
  }
}

class ReportingModel {
  // TODO: Add properties
}
