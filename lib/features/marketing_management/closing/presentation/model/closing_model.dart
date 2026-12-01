class MonthlyClosingModel {
  MpoInfo? mpo;
  PeriodInfo? period;
  SummaryInfo? summary;
  List<TimelineDay>? timeline;

  MonthlyClosingModel({this.mpo, this.period, this.summary, this.timeline});

  MonthlyClosingModel.fromJson(Map<String, dynamic> json) {
    // ✅ Handle FLAT structure from backend (mpoId, mpoUsername, mpoFullName at root)
    if (json['mpo'] != null) {
      mpo = MpoInfo.fromJson(json['mpo']);
    } else {
      // Construct from flat fields
      mpo = MpoInfo(
        id: json['mpoId'],
        name: json['mpoFullName'] ?? json['mpoUsername'],
        employeeId: json['employeeId'],
        territory: json['territory'],
      );
    }

    // ✅ Handle FLAT period (month, monthName, year at root)
    if (json['period'] != null) {
      period = PeriodInfo.fromJson(json['period']);
    } else {
      period = PeriodInfo(
        month: json['month'],
        monthName: json['monthName'],
        year: json['year'],
        daysInMonth: json['daysInMonth'],
      );
    }

    summary = json['summary'] != null ? SummaryInfo.fromJson(json['summary']) : null;

    // ✅ Backend sends 'dailyTimeline' instead of 'timeline'
    final timelineData = json['timeline'] ?? json['dailyTimeline'];
    if (timelineData != null) {
      timeline = <TimelineDay>[];
      timelineData.forEach((v) {
        timeline!.add(TimelineDay.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (mpo != null) data['mpo'] = mpo!.toJson();
    if (period != null) data['period'] = period!.toJson();
    if (summary != null) data['summary'] = summary!.toJson();
    if (timeline != null) data['timeline'] = timeline!.map((v) => v.toJson()).toList();
    return data;
  }
}

class MpoInfo {
  int? id;
  String? name;
  String? employeeId;
  String? territory;

  MpoInfo({this.id, this.name, this.employeeId, this.territory});

  MpoInfo.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    employeeId = json['employeeId'];
    territory = json['territory'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['employeeId'] = employeeId;
    data['territory'] = territory;
    return data;
  }
}

class PeriodInfo {
  int? month;
  String? monthName;
  int? year;
  int? daysInMonth;
  String? rangeLabel;

  PeriodInfo({
    this.month,
    this.monthName,
    this.year,
    this.daysInMonth,
    this.rangeLabel,
  });

  PeriodInfo.fromJson(Map<String, dynamic> json) {
    month = json['month'];
    monthName = json['monthName'];
    year = json['year'];
    daysInMonth = json['daysInMonth'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['month'] = month;
    data['monthName'] = monthName;
    data['year'] = year;
    data['daysInMonth'] = daysInMonth;
    return data;
  }
}

class SummaryInfo {
  String? totalMonthlySales;
  String? totalMonthlyCollections;
  String? totalMarketDue;
  int? totalInvoicesCount;
  int? totalReceiptsCount;

  SummaryInfo(
      {this.totalMonthlySales,
      this.totalMonthlyCollections,
      this.totalMarketDue,
      this.totalInvoicesCount,
      this.totalReceiptsCount});

  SummaryInfo.fromJson(Map<String, dynamic> json) {
    totalMonthlySales = json['totalMonthlySales'];
    totalMonthlyCollections = json['totalMonthlyCollections'];
    totalMarketDue = json['totalMarketDue'];
    totalInvoicesCount = json['totalInvoicesCount'];
    totalReceiptsCount = json['totalReceiptsCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalMonthlySales'] = totalMonthlySales;
    data['totalMonthlyCollections'] = totalMonthlyCollections;
    data['totalMarketDue'] = totalMarketDue;
    data['totalInvoicesCount'] = totalInvoicesCount;
    data['totalReceiptsCount'] = totalReceiptsCount;
    return data;
  }
}

class TimelineDay {
  String? date;
  String? dayName;
  int? dayNumber;
  String? dailySalesAmount;
  String? dailyCollectionsAmount;
  String? cumulativeSalesAmount;
  String? cumulativeCollectionsAmount;
  String? runningOutstandingBalance;
  int? invoicesCount;
  int? receiptsCount;
  List<dynamic>? invoices;
  List<dynamic>? collections;

  TimelineDay(
      {this.date,
      this.dayName,
      this.dayNumber,
      this.dailySalesAmount,
      this.dailyCollectionsAmount,
      this.cumulativeSalesAmount,
      this.cumulativeCollectionsAmount,
      this.runningOutstandingBalance,
      this.invoicesCount,
      this.receiptsCount,
      this.invoices,
      this.collections});

  TimelineDay.fromJson(Map<String, dynamic> json) {
    date = json['date'];
    dayName = json['dayName'];
    dayNumber = json['dayNumber'];
    dailySalesAmount = json['dailySalesAmount'];
    dailyCollectionsAmount = json['dailyCollectionsAmount'];
    cumulativeSalesAmount = json['cumulativeSalesAmount'];
    cumulativeCollectionsAmount = json['cumulativeCollectionsAmount'];
    runningOutstandingBalance = json['runningOutstandingBalance'];
    invoicesCount = json['invoicesCount'];
    receiptsCount = json['receiptsCount'];
    invoices = json['invoices'] ?? [];
    collections = json['collections'] ?? [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['date'] = date;
    data['dayName'] = dayName;
    data['dayNumber'] = dayNumber;
    data['dailySalesAmount'] = dailySalesAmount;
    data['dailyCollectionsAmount'] = dailyCollectionsAmount;
    data['cumulativeSalesAmount'] = cumulativeSalesAmount;
    data['cumulativeCollectionsAmount'] = cumulativeCollectionsAmount;
    data['runningOutstandingBalance'] = runningOutstandingBalance;
    data['invoicesCount'] = invoicesCount;
    data['receiptsCount'] = receiptsCount;
    data['invoices'] = invoices;
    data['collections'] = collections;
    return data;
  }
}
