import 'package:log_bbm/models/fuel_log.dart';
import 'package:log_bbm/models/vehicle.dart';

const exampleId = 'sample-contoh-uji';
const warningId = 'sample-peringatan';

final demoVehicles = [
  Vehicle(
    id: exampleId,
    name: 'Contoh Uji',
    plateNumber: 'DK 1021 YG',
    fuelType: 'Pertalite',
    createdAt: DateTime(2026, 10, 25),
  ),
  Vehicle(
    id: warningId,
    name: 'Motor Harian',
    plateNumber: 'DK 4545 AB',
    fuelType: 'Pertamax',
    createdAt: DateTime(2026, 10, 1),
  ),
];

final demoLogs = [
  _log(exampleId, 'sample-contoh-1', 10, 25, 10000, 6, 10000),
  _log(exampleId, 'sample-contoh-2', 11, 8, 10150, 5, 10000, isFull: false),
  _log(exampleId, 'sample-contoh-3', 11, 20, 10400, 4, 10000),
  _log(warningId, 'sample-peringatan-1', 10, 1, 1000, 8, 12000),
  _log(warningId, 'sample-peringatan-2', 10, 10, 1450, 10, 12000),
  _log(warningId, 'sample-peringatan-3', 10, 20, 1900, 10, 12000),
  _log(warningId, 'sample-peringatan-4', 11, 2, 2270, 10, 12000),
];

FuelLog _log(
  String vehicleId,
  String id,
  int month,
  int day,
  double odometer,
  double liters,
  double price, {
  bool isFull = true,
}) {
  return FuelLog(
    id: id,
    vehicleId: vehicleId,
    date: DateTime(2026, month, day),
    odometer: odometer,
    liters: liters,
    pricePerLiter: price,
    isFull: isFull,
  );
}
