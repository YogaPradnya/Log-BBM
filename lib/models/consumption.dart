class ConsumptionPeriod {
  const ConsumptionPeriod({
    required this.startDate,
    required this.endDate,
    required this.startOdometer,
    required this.endOdometer,
    required this.distanceKm,
    required this.liters,
    required this.totalCost,
    required this.kmPerLiter,
    required this.costPerKm,
    required this.previousAverageKmPerLiter,
    required this.dropRatio,
    required this.hasWarning,
  });

  final DateTime startDate;
  final DateTime endDate;
  final double startOdometer;
  final double endOdometer;
  final double distanceKm;
  final double liters;
  final double totalCost;
  final double kmPerLiter;
  final int costPerKm;
  final double? previousAverageKmPerLiter;
  final double? dropRatio;
  final bool hasWarning;
}

class MonthReport {
  const MonthReport({
    required this.year,
    required this.month,
    required this.expense,
    required this.liters,
    required this.fillCount,
    required this.averageKmPerLiter,
    required this.periodCount,
  });

  final int year;
  final int month;
  final double expense;
  final double liters;
  final int fillCount;
  final double? averageKmPerLiter;
  final int periodCount;
}
