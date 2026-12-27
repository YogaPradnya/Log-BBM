import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../models/fuel_log.dart';
import '../models/vehicle.dart';
import 'fuel_store.dart';

// Exact IDs shipped by the old "Muat contoh uji" menu.
const _legacyDemoLogs = {
  'sample-contoh-uji': {
    'sample-contoh-1',
    'sample-contoh-2',
    'sample-contoh-3',
  },
  'sample-peringatan': {
    'sample-peringatan-1',
    'sample-peringatan-2',
    'sample-peringatan-3',
    'sample-peringatan-4',
  },
};

class JsonFuelStore implements FuelStore {
  JsonFuelStore({this.directory});

  final Directory? directory;
  File? _file;
  _Snapshot? _cache;

  @override
  Future<List<Vehicle>> fetchVehicles() async {
    final snapshot = await _read();
    return List<Vehicle>.of(snapshot.vehicles);
  }

  @override
  Future<List<FuelLog>> fetchLogs() async {
    final snapshot = await _read();
    return List<FuelLog>.of(snapshot.logs);
  }

  @override
  Future<void> insertVehicle(Vehicle vehicle) async {
    final snapshot = await _read();
    snapshot.vehicles.add(vehicle);
    await _write(snapshot);
  }

  @override
  Future<void> updateVehicle(Vehicle vehicle) async {
    final snapshot = await _read();
    final index = snapshot.vehicles.indexWhere((item) => item.id == vehicle.id);
    if (index >= 0) snapshot.vehicles[index] = vehicle;
    await _write(snapshot);
  }

  @override
  Future<void> deleteVehicle(String id) async {
    final snapshot = await _read();
    snapshot.vehicles.removeWhere((item) => item.id == id);
    snapshot.logs.removeWhere((item) => item.vehicleId == id);
    await _write(snapshot);
  }

  @override
  Future<void> insertLog(FuelLog log) async {
    final snapshot = await _read();
    snapshot.logs.add(log);
    await _write(snapshot);
  }

  @override
  Future<void> updateLog(FuelLog log) async {
    final snapshot = await _read();
    final index = snapshot.logs.indexWhere((item) => item.id == log.id);
    if (index >= 0) snapshot.logs[index] = log;
    await _write(snapshot);
  }

  @override
  Future<void> deleteLog(String id) async {
    final snapshot = await _read();
    snapshot.logs.removeWhere((item) => item.id == id);
    await _write(snapshot);
  }

  Future<_Snapshot> _read() async {
    final cached = _cache;
    if (cached != null) return cached;

    final file = await _dataFile();
    if (!await file.exists()) {
      final empty = _Snapshot();
      _cache = empty;
      return empty;
    }

    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map) {
      throw const FormatException('Berkas data Log BBM tidak valid.');
    }
    final snapshot = _Snapshot(
      vehicles: [
        for (final item in decoded['vehicles'] as List? ?? const [])
          if (item is Map) _vehicleFromJson(item),
      ],
      logs: [
        for (final item in decoded['logs'] as List? ?? const [])
          if (item is Map) _logFromJson(item),
      ],
    );

    final cleanedLogs = snapshot.logs
        .where(
          (log) => !(_legacyDemoLogs[log.vehicleId]?.contains(log.id) ?? false),
        )
        .toList();
    // Keep a demo vehicle if the user later added their own logs to it.
    final vehiclesWithUserLogs = cleanedLogs
        .map((log) => log.vehicleId)
        .toSet();
    final cleanedVehicles = snapshot.vehicles
        .where(
          (vehicle) =>
              !_legacyDemoLogs.containsKey(vehicle.id) ||
              vehiclesWithUserLogs.contains(vehicle.id),
        )
        .toList();
    if (cleanedLogs.length != snapshot.logs.length ||
        cleanedVehicles.length != snapshot.vehicles.length) {
      final cleaned = _Snapshot(vehicles: cleanedVehicles, logs: cleanedLogs);
      await _write(cleaned);
      return cleaned;
    }

    _cache = snapshot;
    return snapshot;
  }

  Future<void> _write(_Snapshot snapshot) async {
    final file = await _dataFile();
    await file.parent.create(recursive: true);
    final payload = {
      'vehicles': [
        for (final vehicle in snapshot.vehicles) _vehicleToJson(vehicle),
      ],
      'logs': [for (final log in snapshot.logs) _logToJson(log)],
    };
    final staging = await file.parent.createTemp('.log_bbm-');
    try {
      final nextFile = File(p.join(staging.path, 'log_bbm.json'));
      await nextFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
        flush: true,
      );
      await nextFile.rename(file.path);
      _cache = snapshot;
    } finally {
      await staging.delete(recursive: true);
    }
  }

  Future<File> _dataFile() async {
    final existing = _file;
    if (existing != null) return existing;
    final folder = directory ?? await _defaultDirectory();
    final file = File(p.join(folder.path, 'log_bbm.json'));
    _file = file;
    return file;
  }

  Future<Directory> _defaultDirectory() async {
    if (Platform.isAndroid) {
      const channel = MethodChannel('log_bbm/storage');
      final path = await channel.invokeMethod<String>('filesDir');
      if (path == null || path.isEmpty) {
        throw StateError('Folder penyimpanan Android tidak ditemukan.');
      }
      return Directory(path);
    }

    final base =
        Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['APPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.current.path;
    return Directory(p.join(base, 'LogBBM'));
  }
}

class _Snapshot {
  _Snapshot({List<Vehicle>? vehicles, List<FuelLog>? logs})
    : vehicles = vehicles ?? [],
      logs = logs ?? [];

  final List<Vehicle> vehicles;
  final List<FuelLog> logs;
}

Map<String, Object> _vehicleToJson(Vehicle vehicle) {
  return {
    'id': vehicle.id,
    'name': vehicle.name,
    'plateNumber': vehicle.plateNumber,
    'fuelType': vehicle.fuelType,
    'createdAt': vehicle.createdAt.toIso8601String(),
  };
}

Vehicle _vehicleFromJson(Map<dynamic, dynamic> json) {
  return Vehicle(
    id: json['id'] as String,
    name: json['name'] as String,
    plateNumber: json['plateNumber'] as String,
    fuelType: json['fuelType'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

Map<String, Object> _logToJson(FuelLog log) {
  return {
    'id': log.id,
    'vehicleId': log.vehicleId,
    'date': _dateKey(log.date),
    'odometer': log.odometer,
    'liters': log.liters,
    'pricePerLiter': log.pricePerLiter,
    'isFull': log.isFull,
  };
}

FuelLog _logFromJson(Map<dynamic, dynamic> json) {
  return FuelLog(
    id: json['id'] as String,
    vehicleId: json['vehicleId'] as String,
    date: _dateFromKey(json['date'] as String),
    odometer: (json['odometer'] as num).toDouble(),
    liters: (json['liters'] as num).toDouble(),
    pricePerLiter: (json['pricePerLiter'] as num).toDouble(),
    isFull: json['isFull'] as bool,
  );
}

String _dateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime _dateFromKey(String key) {
  final parts = key.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}
