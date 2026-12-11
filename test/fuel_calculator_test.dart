import 'package:flutter_test/flutter_test.dart';
import 'package:log_bbm/data/sample_data.dart';
import 'package:log_bbm/logic/formatters.dart';
import 'package:log_bbm/logic/fuel_calculator.dart';
import 'package:log_bbm/models/fuel_log.dart';

void main() {
  test('contoh soal: 400 km, 9 L, 44,4 km/L, Rp225/km', () {
    final periods = calculatePeriods(_sample(sampleExampleVehicleId));

    expect(periods, hasLength(1));
    final period = periods.single;
    expect(period.distanceKm, 400);
    expect(period.liters, 9);
    expect(period.totalCost, 90000);
    expect(period.kmPerLiter, 44.4);
    expect(period.costPerKm, 225);
    expect(period.hasWarning, isFalse);
    expect(formatKmPerLiter(period.kmPerLiter), '44,4');
    expect(formatRupiah(period.costPerKm), 'Rp225');
    expect(formatRupiah(period.totalCost), 'Rp90.000');
  });

  test(
    'liter pengisian penuh pembuka dan isi di luar periode tidak dihitung',
    () {
      final periods = calculatePeriods([
        _log(id: 'awal', odometer: 50, liters: 10, isFull: false),
        _log(id: 'penuh-1', odometer: 100, liters: 5),
        _log(id: 'sebagian', odometer: 150, liters: 2, isFull: false),
        _log(id: 'penuh-2', odometer: 200, liters: 3),
        _log(id: 'sisa', odometer: 250, liters: 7, isFull: false),
      ]);

      expect(periods, hasLength(1));
      expect(periods.single.distanceKm, 100);
      expect(periods.single.liters, 5);
      expect(periods.single.kmPerLiter, 20);
    },
  );

  test('harga berbeda dijumlah lalu dibagi jarak', () {
    final periods = calculatePeriods([
      _log(id: 'a', odometer: 10000, liters: 6),
      _log(id: 'b', odometer: 10150, liters: 5, price: 12000, isFull: false),
      _log(id: 'c', odometer: 10400, liters: 4, price: 8000),
    ]);

    expect(periods.single.totalCost, 92000);
    expect(periods.single.costPerKm, 230);
  });

  test('biaya per km dibulatkan ke rupiah', () {
    final periods = calculatePeriods([
      _log(id: 'a', odometer: 0, liters: 1),
      _log(id: 'b', odometer: 400, liters: 8.9),
    ]);

    expect(periods.single.totalCost, 89000);
    expect(periods.single.costPerKm, 223);
    expect(periods.single.kmPerLiter, 44.9);
  });

  test('peringatan bila konsumsi turun lebih dari 15% dari rata-rata', () {
    final periods = calculatePeriods(_sample(sampleWarningVehicleId));

    expect(periods.map((period) => period.kmPerLiter), [45, 45, 37]);
    expect(periods[0].hasWarning, isFalse);
    expect(periods[1].hasWarning, isFalse);
    expect(periods[2].hasWarning, isTrue);
    expect(periods[2].previousAverageKmPerLiter, 45);
    expect(formatPercent(periods[2].dropRatio!), '17,8%');
  });

  test('turun tepat 15% belum peringatan, lebih dari itu baru muncul', () {
    expect(isDropOver15Percent(40, 34), isFalse);
    expect(isDropOver15Percent(40, 33.9), isTrue);
    expect(isDropOver15Percent(45, 38.3), isFalse);
    expect(isDropOver15Percent(45, 38.2), isTrue);
    expect(isDropOver15Percent(45, 50), isFalse);

    final exact = calculatePeriods([
      _log(id: 'a', odometer: 0, liters: 5),
      _log(id: 'b', odometer: 400, liters: 10),
      _log(id: 'c', odometer: 740, liters: 10),
    ]);
    expect(exact.last.kmPerLiter, 34);
    expect(exact.last.hasWarning, isFalse);

    final over = calculatePeriods([
      _log(id: 'a', odometer: 0, liters: 5),
      _log(id: 'b', odometer: 400, liters: 10),
      _log(id: 'c', odometer: 739, liters: 10),
    ]);
    expect(over.last.kmPerLiter, 33.9);
    expect(over.last.hasWarning, isTrue);
  });

  test('konsumsi naik tidak memunculkan peringatan', () {
    final periods = calculatePeriods([
      _log(id: 'a', odometer: 0, liters: 5),
      _log(id: 'b', odometer: 400, liters: 10),
      _log(id: 'c', odometer: 900, liters: 10),
    ]);

    expect(periods.last.kmPerLiter, 50);
    expect(periods.last.hasWarning, isFalse);
  });

  test('odometer 9900 setelah catatan 10000 ditolak', () {
    final logs = [_log(id: 'a', odometer: 10000, liters: 5)];

    expect(
      validateOdometer(odometer: 9900, logs: logs),
      'Odometer harus lebih besar dari catatan sebelumnya (10.000 km).',
    );
    expect(validateOdometer(odometer: 10000, logs: logs), isNotNull);
    expect(validateOdometer(odometer: 10001, logs: logs), isNull);
    expect(validateOdometer(odometer: 0, logs: const []), isNull);
    expect(validateOdometer(odometer: -1, logs: const []), isNotNull);
  });

  test('perubahan odometer harus tetap di antara catatan tetangga', () {
    final logs = [
      _log(id: 'a', odometer: 10000, liters: 5),
      _log(id: 'b', odometer: 10150, liters: 5, isFull: false),
      _log(id: 'c', odometer: 10400, liters: 4),
    ];

    expect(
      validateOdometer(odometer: 9900, logs: logs, editingId: 'b'),
      isNotNull,
    );
    expect(
      validateOdometer(odometer: 10300, logs: logs, editingId: 'b'),
      isNull,
    );
    expect(
      validateOdometer(odometer: 10400, logs: logs, editingId: 'b'),
      isNotNull,
    );
    expect(validateOdometer(odometer: 10401, logs: logs), isNull);
  });

  test('liter dan harga nol ditolak', () {
    expect(validateLiters(0), isNotNull);
    expect(validateLiters(-1), isNotNull);
    expect(validateLiters(4), isNull);
    expect(validatePrice(0), isNotNull);
    expect(validatePrice(10000), isNull);
    expect(validateVehicle(name: ' ', plate: 'DK 1'), isNotNull);
    expect(validateVehicle(name: 'Vario', plate: ' '), isNotNull);
    expect(validateVehicle(name: 'Vario', plate: 'DK 1'), isNull);
  });

  test('laporan bulanan memisahkan pengeluaran dan konsumsi', () {
    final logs = _sample(sampleExampleVehicleId);
    final months = buildMonthlyReport(logs, calculatePeriods(logs));

    expect(months, hasLength(2));
    expect(months[0].month, 10);
    expect(months[0].expense, 60000);
    expect(months[0].liters, 6);
    expect(months[0].fillCount, 1);
    expect(months[0].averageKmPerLiter, isNull);

    expect(months[1].month, 11);
    expect(months[1].expense, 90000);
    expect(months[1].liters, 9);
    expect(months[1].fillCount, 2);
    expect(months[1].averageKmPerLiter, 44.4);
  });

  test('parser angka menerima format Indonesia', () {
    expect(parseNumber('10400'), 10400);
    expect(parseNumber('10.000'), 10000);
    expect(parseNumber('10.400'), 10400);
    expect(parseNumber('10,5'), 10.5);
    expect(parseNumber('10.5'), 10.5);
    expect(parseNumber('1.000.000'), 1000000);
    expect(parseNumber('Rp10.000'), 10000);
    expect(parseNumber('8,90'), 8.9);
    expect(parseNumber(''), isNull);
    expect(parseNumber('abc'), isNull);
    expect(formatQuantity(10150), '10.150');
    expect(formatQuantity(5.5), '5,5');
    expect(formatMonth(2026, 11), 'Nov 2026');
  });
}

List<FuelLog> _sample(String vehicleId) {
  return sampleLogs().where((log) => log.vehicleId == vehicleId).toList();
}

FuelLog _log({
  required String id,
  required double odometer,
  required double liters,
  double price = 10000,
  bool isFull = true,
}) {
  return FuelLog(
    id: id,
    vehicleId: 'v',
    date: DateTime(2026, 11, 1),
    odometer: odometer,
    liters: liters,
    pricePerLiter: price,
    isFull: isFull,
  );
}
