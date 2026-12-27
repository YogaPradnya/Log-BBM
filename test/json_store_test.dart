import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:log_bbm/data/json_fuel_store.dart';
import 'package:log_bbm/models/fuel_log.dart';
import 'package:log_bbm/models/vehicle.dart';

import 'fixtures/legacy_demo.dart';

void main() {
  test('pembaruan hanya membersihkan data demo dari berkas lama', () async {
    final directory = Directory.systemTemp.createTempSync('log_bbm_migration');
    addTearDown(() => directory.deleteSync(recursive: true));

    final file = File.fromUri(directory.uri.resolve('log_bbm.json'));
    await file.writeAsString(
      jsonEncode({
        'vehicles': [
          for (final vehicle in demoVehicles)
            {
              'id': vehicle.id,
              'name': vehicle.name,
              'plateNumber': vehicle.plateNumber,
              'fuelType': vehicle.fuelType,
              'createdAt': vehicle.createdAt.toIso8601String(),
            },
          {
            'id': 'user-car',
            'name': 'Contoh Uji', // Same name does not make it demo data.
            'plateNumber': 'DK 7777 YG',
            'fuelType': 'Pertalite',
            'createdAt': '2026-12-01',
          },
        ],
        'logs': [
          for (final log in demoLogs)
            {
              'id': log.id,
              'vehicleId': log.vehicleId,
              'date': log.date.toIso8601String().substring(0, 10),
              'odometer': log.odometer,
              'liters': log.liters,
              'pricePerLiter': log.pricePerLiter,
              'isFull': log.isFull,
            },
          for (final (id, vehicleId) in [
            ('user-log', 'user-car'),
            ('user-log-on-demo', warningId),
          ])
            {
              'id': id,
              'vehicleId': vehicleId,
              'date': '2026-12-01',
              'odometer': 2500,
              'liters': 5,
              'pricePerLiter': 10000,
              'isFull': true,
            },
        ],
      }),
    );

    final store = JsonFuelStore(directory: directory);
    final vehicles = await store.fetchVehicles();
    expect(vehicles.map((vehicle) => vehicle.id), [warningId, 'user-car']);
    expect(vehicles.last.name, 'Contoh Uji');
    expect((await store.fetchLogs()).map((log) => log.id), [
      'user-log',
      'user-log-on-demo',
    ]);

    final saved = jsonDecode(await file.readAsString()) as Map;
    expect(saved['vehicles'], hasLength(2));
    expect(saved['logs'], hasLength(2));
    final reopened = JsonFuelStore(directory: directory);
    expect((await reopened.fetchLogs()).last.vehicleId, warningId);
  });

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
