import '../models/fuel_log.dart';
import '../models/vehicle.dart';

const sampleExampleVehicleId = 'sample-contoh-uji';
const sampleWarningVehicleId = 'sample-peringatan';

List<Vehicle> sampleVehicles() {
  return [
    Vehicle(
      id: sampleExampleVehicleId,
      name: 'Contoh Uji',
      plateNumber: 'DK 1021 YG',
      fuelType: 'Pertalite',
      createdAt: DateTime(2026, 10, 25),
    ),
    Vehicle(
      id: sampleWarningVehicleId,
      name: 'Motor Harian',
      plateNumber: 'DK 4545 AB',
      fuelType: 'Pertamax',
      createdAt: DateTime(2026, 10, 1),
    ),
  ];
}

List<FuelLog> sampleLogs() {
  return [
    // Pembuka periode. Liternya tidak masuk hitungan 9 L.
    FuelLog(
      id: 'sample-contoh-1',
      vehicleId: sampleExampleVehicleId,
      date: DateTime(2026, 10, 25),
      odometer: 10000,
      liters: 6,
      pricePerLiter: 10000,
      isFull: true,
    ),
    FuelLog(
      id: 'sample-contoh-2',
      vehicleId: sampleExampleVehicleId,
      date: DateTime(2026, 11, 8),
      odometer: 10150,
      liters: 5,
      pricePerLiter: 10000,
      isFull: false,
    ),
    FuelLog(
      id: 'sample-contoh-3',
      vehicleId: sampleExampleVehicleId,
      date: DateTime(2026, 11, 20),
      odometer: 10400,
      liters: 4,
      pricePerLiter: 10000,
      isFull: true,
    ),
    // Dua periode 45 km/L, lalu 37 km/L supaya peringatan muncul.
    FuelLog(
      id: 'sample-peringatan-1',
      vehicleId: sampleWarningVehicleId,
      date: DateTime(2026, 10, 1),
      odometer: 1000,
      liters: 8,
      pricePerLiter: 12000,
      isFull: true,
    ),
    FuelLog(
      id: 'sample-peringatan-2',
      vehicleId: sampleWarningVehicleId,
      date: DateTime(2026, 10, 10),
      odometer: 1450,
      liters: 10,
      pricePerLiter: 12000,
      isFull: true,
    ),
    FuelLog(
      id: 'sample-peringatan-3',
      vehicleId: sampleWarningVehicleId,
      date: DateTime(2026, 10, 20),
      odometer: 1900,
      liters: 10,
      pricePerLiter: 12000,
      isFull: true,
    ),
    FuelLog(
      id: 'sample-peringatan-4',
      vehicleId: sampleWarningVehicleId,
      date: DateTime(2026, 11, 2),
      odometer: 2270,
      liters: 10,
      pricePerLiter: 12000,
      isFull: true,
    ),
  ];
}
