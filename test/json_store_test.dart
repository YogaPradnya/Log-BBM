import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:log_bbm/data/json_fuel_store.dart';
import 'package:log_bbm/models/fuel_log.dart';
import 'package:log_bbm/models/vehicle.dart';

void main() {
  test('data tersimpan dan penghapusan kendaraan ikut menghapus log', () async {
    final directory = Directory.systemTemp.createTempSync('log_bbm_test');
    addTearDown(() {
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });

    final store = JsonFuelStore(directory: directory);
    final vehicle = Vehicle(
      id: 'v1',
      name: 'Vario',
      plateNumber: 'DK 1 YG',
      fuelType: 'Pertalite',
      createdAt: DateTime(2026, 11, 1),
    );
    final log = FuelLog(
      id: 'l1',
      vehicleId: 'v1',
      date: DateTime(2026, 11, 8),
      odometer: 10150,
      liters: 5,
      pricePerLiter: 10000,
      isFull: false,
    );

    await store.insertVehicle(vehicle);
    await store.insertLog(log);

    final reopened = JsonFuelStore(directory: directory);
    expect((await reopened.fetchVehicles()).single.name, 'Vario');
    expect((await reopened.fetchLogs()).single.odometer, 10150);
    expect((await reopened.fetchLogs()).single.date, DateTime(2026, 11, 8));

    await reopened.deleteVehicle('v1');
    expect(await reopened.fetchVehicles(), isEmpty);
    expect(await reopened.fetchLogs(), isEmpty);
  });
}
