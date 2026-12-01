import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../../networks/dio/dio.dart';
import '../../../../../networks/endpoints.dart';
import '../../../../../networks/rx_base.dart';
import '../presentation/model/closing_model.dart';

class GetMonthlyClosingRx extends RxResponseInt<MonthlyClosingModel> {
  GetMonthlyClosingRx({required super.empty, required super.dataFetcher});

  ValueStream<MonthlyClosingModel> get getClosingData => dataFetcher.stream;

  Future<void> fetchMonthlyClosing(int month, int year) async {
    try {
      String path = "${Endpoints.monthlyClosingSheet()}?month=$month&year=$year";
      Response response = await getHttp(path);
      if (response.statusCode == 200) {
        final parsed = MonthlyClosingModel.fromJson(response.data);
        handleSuccessWithReturn(parsed);
      } else {
        handleErrorWithReturn('Failed to fetch monthly closing');
      }
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }

  /// Fetches closing sheet across any custom date range (e.g. 21st to 20th or 25th),
  /// merging multiple calendar months if the range crosses month boundaries and
  /// recalculating period totals and cumulative figures for the selected dates.
  Future<void> fetchMonthlyClosingRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      DateTime start = DateTime(startDate.year, startDate.month, startDate.day);
      DateTime end = DateTime(endDate.year, endDate.month, endDate.day);
      if (end.isBefore(start)) {
        final tmp = start;
        start = end;
        end = tmp;
      }

      // Build list of unique (year, month) pairs spanned by [start, end]
      final List<({int month, int year})> monthsToFetch = [];
      DateTime cursor = DateTime(start.year, start.month, 1);
      final DateTime endMonth = DateTime(end.year, end.month, 1);
      while (!cursor.isAfter(endMonth) && monthsToFetch.length < 12) {
        monthsToFetch.add((month: cursor.month, year: cursor.year));
        cursor = DateTime(cursor.year, cursor.month + 1, 1);
      }

      final responses = await Future.wait(
        monthsToFetch.map((m) async {
          final path =
              "${Endpoints.monthlyClosingSheet()}?month=${m.month}&year=${m.year}";
          final response = await getHttp(path);
          return (meta: m, response: response);
        }),
      );

      MonthlyClosingModel? baseModel;
      final Map<String, ({DateTime date, TimelineDay day})> mergedDays = {};

      for (final item in responses) {
        if (item.response.statusCode != 200) continue;
        final parsed = MonthlyClosingModel.fromJson(item.response.data);
        baseModel = parsed; // Keep latest month's MPO/due info

        for (final day in parsed.timeline ?? <TimelineDay>[]) {
          final dayDate = _resolveDayDate(
            day,
            fallbackMonth: item.meta.month,
            fallbackYear: item.meta.year,
          );
          if (dayDate == null) continue;
          if (dayDate.isBefore(start) || dayDate.isAfter(end)) continue;

          final key = DateFormat('yyyy-MM-dd').format(dayDate);
          mergedDays[key] = (date: dayDate, day: day);
        }
      }

      if (baseModel == null) {
        handleErrorWithReturn('Failed to fetch closing data for selected dates');
        return;
      }

      final sortedEntries = mergedDays.values.toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      double totalSales = 0.0;
      double totalCollections = 0.0;
      int totalInvoices = 0;
      int totalReceipts = 0;
      final List<TimelineDay> filteredTimeline = [];

      for (final entry in sortedEntries) {
        final d = entry.day;
        final dailySales = double.tryParse(d.dailySalesAmount ?? '0') ?? 0.0;
        final dailyCollections =
            double.tryParse(d.dailyCollectionsAmount ?? '0') ?? 0.0;

        totalSales += dailySales;
        totalCollections += dailyCollections;
        totalInvoices += d.invoicesCount ?? d.invoices?.length ?? 0;
        totalReceipts += d.receiptsCount ?? d.collections?.length ?? 0;

        filteredTimeline.add(
          TimelineDay(
            date: d.date,
            dayName: d.dayName,
            dayNumber: d.dayNumber,
            dailySalesAmount: d.dailySalesAmount,
            dailyCollectionsAmount: d.dailyCollectionsAmount,
            cumulativeSalesAmount: totalSales.toStringAsFixed(2),
            cumulativeCollectionsAmount: totalCollections.toStringAsFixed(2),
            runningOutstandingBalance: d.runningOutstandingBalance,
            invoicesCount: d.invoicesCount,
            receiptsCount: d.receiptsCount,
            invoices: d.invoices,
            collections: d.collections,
          ),
        );
      }

      final labelFmt = DateFormat('dd MMM yyyy');
      final rangeLabel =
          '${labelFmt.format(start)} – ${labelFmt.format(end)}';

      final result = MonthlyClosingModel(
        mpo: baseModel.mpo,
        period: PeriodInfo(
          month: end.month,
          monthName: baseModel.period?.monthName,
          year: end.year,
          daysInMonth: end.difference(start).inDays + 1,
          rangeLabel: rangeLabel,
        ),
        summary: SummaryInfo(
          totalMonthlySales: totalSales.toStringAsFixed(2),
          totalMonthlyCollections: totalCollections.toStringAsFixed(2),
          totalMarketDue: baseModel.summary?.totalMarketDue ??
              (filteredTimeline.isNotEmpty
                  ? filteredTimeline.last.runningOutstandingBalance
                  : '0.00'),
          totalInvoicesCount: totalInvoices,
          totalReceiptsCount: totalReceipts,
        ),
        timeline: filteredTimeline,
      );

      handleSuccessWithReturn(result);
    } catch (e) {
      handleErrorWithReturn(e);
    }
  }

  DateTime? _resolveDayDate(
    TimelineDay day, {
    required int fallbackMonth,
    required int fallbackYear,
  }) {
    final raw = day.date?.trim();
    if (raw != null && raw.isNotEmpty) {
      final iso = DateTime.tryParse(raw);
      if (iso != null) {
        return DateTime(iso.year, iso.month, iso.day);
      }
      for (final pattern in ['dd-MM-yyyy', 'dd/MM/yyyy', 'yyyy/MM/dd']) {
        try {
          final parsed = DateFormat(pattern).parseStrict(raw);
          return DateTime(parsed.year, parsed.month, parsed.day);
        } catch (_) {}
      }
    }
    if (day.dayNumber != null && day.dayNumber! >= 1 && day.dayNumber! <= 31) {
      return DateTime(fallbackYear, fallbackMonth, day.dayNumber!);
    }
    return null;
  }
}
