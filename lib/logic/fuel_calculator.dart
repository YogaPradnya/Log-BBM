import '../models/consumption.dart';
import '../models/fuel_log.dart';
import 'formatters.dart';

/// Konsumsi resmi memakai satu angka di belakang koma.
double roundTo1Decimal(double value) {
  return double.parse(value.toStringAsFixed(1));
}

/// Turun lebih dari 15% berarti konsumsi sekarang < 85% rata-rata.
///
/// Batas tepat 15% tidak memunculkan peringatan. Perbandingan memakai
/// bilangan bulat supaya 34 dari 40 (tepat 15%) tidak kena galat pecahan.
bool isDropOver15Percent(double average, double current) {
  if (average <= 0) return false;
  final averageMilli = (average * 1000).round();
  final currentMilli = (current * 1000).round();
  return currentMilli * 20 < averageMilli * 17;
}

String? validateVehicle({required String name, required String plate}) {
  if (name.trim().isEmpty) return 'Nama kendaraan wajib diisi.';
  if (plate.trim().isEmpty) return 'Nomor plat wajib diisi.';
  return null;
}

String? validateLiters(double liters) {
  if (liters.isNaN || liters.isInfinite || liters <= 0) {
    return 'Liter harus lebih dari 0.';
  }
  return null;
}

String? validatePrice(double price) {
  if (price.isNaN || price.isInfinite || price <= 0) {
    return 'Harga per liter harus lebih dari 0.';
  }
  return null;
}

int compareLogsByDate(FuelLog a, FuelLog b) {
  final byDate = DateTime(
    a.date.year,
    a.date.month,
    a.date.day,
  ).compareTo(DateTime(b.date.year, b.date.month, b.date.day));
  if (byDate != 0) return byDate;
  return a.odometer.compareTo(b.odometer);
}

/// Tanggal tidak boleh mundur dari catatan terakhir.
/// Odometer harus naik mengikuti urutan tanggal.
String? validateOdometer({
  required double odometer,
  required DateTime date,
  required List<FuelLog> logs,
  String? editingId,
}) {
  if (odometer.isNaN || odometer.isInfinite || odometer < 0) {
    return 'Odometer tidak boleh negatif.';
  }

  final day = DateTime(date.year, date.month, date.day);
  final ordered = [...logs]..sort(compareLogsByDate);

  if (editingId == null) {
    if (ordered.isEmpty) return null;
    final last = ordered.last;
    final lastDay = DateTime(last.date.year, last.date.month, last.date.day);
    if (day.isBefore(lastDay)) {
      return 'Tanggal tidak boleh lebih awal dari catatan terakhir (${formatDate(last.date)}).';
    }
    if (odometer <= last.odometer) {
      return 'Odometer harus lebih besar dari catatan terakhir (${formatQuantity(last.odometer)} km pada ${formatDate(last.date)}).';
    }
    return null;
  }

  final index = ordered.indexWhere((log) => log.id == editingId);
  final previous = index > 0 ? ordered[index - 1] : null;
  final next = index >= 0 && index < ordered.length - 1
      ? ordered[index + 1]
      : null;

  if (previous != null) {
    final previousDay = DateTime(
      previous.date.year,
      previous.date.month,
      previous.date.day,
    );
    if (day.isBefore(previousDay)) {
      return 'Tanggal tidak boleh lebih awal dari catatan sebelumnya (${formatDate(previous.date)}).';
    }
    if (odometer <= previous.odometer) {
      return 'Odometer harus lebih besar dari catatan sebelumnya (${formatQuantity(previous.odometer)} km pada ${formatDate(previous.date)}).';
    }
  }
  if (next != null) {
    final nextDay = DateTime(next.date.year, next.date.month, next.date.day);
    if (day.isAfter(nextDay)) {
      return 'Tanggal tidak boleh lebih akhir dari catatan sesudahnya (${formatDate(next.date)}).';
    }
    if (odometer >= next.odometer) {
      return 'Odometer harus lebih kecil dari catatan sesudahnya (${formatQuantity(next.odometer)} km pada ${formatDate(next.date)}).';
    }
  }
  return null;
}

/// Periode konsumsi berada di antara dua pengisian penuh.
///
/// Liter = semua liter setelah pengisian penuh sebelumnya sampai pengisian
/// penuh sekarang. Liter pengisian penuh pembuka tidak dihitung.
///
/// Contoh: penuh 10.000 km, 5 L tidak penuh di 10.150 km, penuh 4 L di
/// 10.400 km → jarak 400 km, 9 L, 44,4 km/L.
List<ConsumptionPeriod> calculatePeriods(List<FuelLog> logs) {
  final sorted = [...logs]..sort(compareLogsByDate);

  final fullIndexes = <int>[
    for (var i = 0; i < sorted.length; i++)
      if (sorted[i].isFull) i,
  ];

  final drafts = <_DraftPeriod>[];
  for (var pair = 1; pair < fullIndexes.length; pair++) {
    final startIndex = fullIndexes[pair - 1];
    final endIndex = fullIndexes[pair];
    final start = sorted[startIndex];
    final end = sorted[endIndex];

    var liters = 0.0;
    var totalCost = 0.0;
    for (var i = startIndex + 1; i <= endIndex; i++) {
      liters += sorted[i].liters;
      totalCost += sorted[i].liters * sorted[i].pricePerLiter;
    }

    final distance = end.odometer - start.odometer;
    if (distance <= 0 || liters <= 0) continue;

    drafts.add(
      _DraftPeriod(
        start: start,
        end: end,
        distance: distance,
        liters: liters,
        totalCost: totalCost,
        kmPerLiter: roundTo1Decimal(distance / liters),
        costPerKm: (totalCost / distance).round(),
      ),
    );
  }

  return [
    for (var i = 0; i < drafts.length; i++)
      drafts[i].finish(drafts.take(i).map((item) => item.kmPerLiter)),
  ];
}

List<MonthReport> buildMonthlyReport(
  List<FuelLog> logs,
  List<ConsumptionPeriod> periods,
) {
  final buckets = <String, _MonthBucket>{};

  _MonthBucket bucketFor(int year, int month) {
    return buckets.putIfAbsent(
      '$year-$month',
      () => _MonthBucket(year: year, month: month),
    );
  }

  for (final log in logs) {
    final bucket = bucketFor(log.date.year, log.date.month);
    bucket.expense += log.cost;
    bucket.liters += log.liters;
    bucket.fillCount += 1;
  }

  final kmByMonth = <String, List<double>>{};
  for (final period in periods) {
    final key = '${period.endDate.year}-${period.endDate.month}';
    bucketFor(period.endDate.year, period.endDate.month);
    kmByMonth.putIfAbsent(key, () => []).add(period.kmPerLiter);
  }

  final reports = buckets.values.map((bucket) {
    final values = kmByMonth['${bucket.year}-${bucket.month}'];
    double? average;
    var periodCount = 0;
    if (values != null && values.isNotEmpty) {
      periodCount = values.length;
      average = values.reduce((a, b) => a + b) / values.length;
    }
    return MonthReport(
      year: bucket.year,
      month: bucket.month,
      expense: bucket.expense,
      liters: bucket.liters,
      fillCount: bucket.fillCount,
      averageKmPerLiter: average,
      periodCount: periodCount,
    );
  }).toList();

  reports.sort((a, b) {
    final byYear = a.year.compareTo(b.year);
    if (byYear != 0) return byYear;
    return a.month.compareTo(b.month);
  });
  return reports;
}

class _DraftPeriod {
  const _DraftPeriod({
    required this.start,
    required this.end,
    required this.distance,
    required this.liters,
    required this.totalCost,
    required this.kmPerLiter,
    required this.costPerKm,
  });

  final FuelLog start;
  final FuelLog end;
  final double distance;
  final double liters;
  final double totalCost;
  final double kmPerLiter;
  final int costPerKm;

  ConsumptionPeriod finish(Iterable<double> previousValues) {
    final previous = previousValues.toList();
    double? average;
    double? drop;
    var warning = false;
    if (previous.isNotEmpty) {
      final mean = previous.reduce((a, b) => a + b) / previous.length;
      average = roundTo1Decimal(mean);
      if (average > 0) {
        drop = (average - kmPerLiter) / average;
        warning = isDropOver15Percent(average, kmPerLiter);
      }
    }

    return ConsumptionPeriod(
      startDate: start.date,
      endDate: end.date,
      startOdometer: start.odometer,
      endOdometer: end.odometer,
      distanceKm: distance,
      liters: liters,
      totalCost: totalCost,
      kmPerLiter: kmPerLiter,
      costPerKm: costPerKm,
      previousAverageKmPerLiter: average,
      dropRatio: drop,
      hasWarning: warning,
    );
  }
}

class _MonthBucket {
  _MonthBucket({required this.year, required this.month});

  final int year;
  final int month;
  double expense = 0;
  double liters = 0;
  int fillCount = 0;
}
