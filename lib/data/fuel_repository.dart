import 'package:flutter/foundation.dart';

import '../logic/fuel_calculator.dart';
import '../models/consumption.dart';
import '../models/fuel_log.dart';
import '../models/vehicle.dart';
import 'fuel_store.dart';
import 'sample_data.dart';

class FuelRepository extends ChangeNotifier {
  FuelRepository(this._store);

  final FuelStore _store;
  bool isReady = false;
  Object? loadError;
  List<Vehicle> _vehicles = [];
  List<FuelLog> _logs = [];

  List<Vehicle> get vehicles {
    final items = [..._vehicles];
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  List<FuelLog> logsFor(String vehicleId) {
    final items = _logs.where((log) => log.vehicleId == vehicleId).toList();
    items.sort((a, b) => b.odometer.compareTo(a.odometer));
    return items;
  }

  Vehicle? vehicleById(String id) {
    for (final vehicle in _vehicles) {
      if (vehicle.id == id) return vehicle;
    }
    return null;
  }

  List<ConsumptionPeriod> periodsFor(String vehicleId) {
    return calculatePeriods(logsFor(vehicleId));
  }

  ConsumptionPeriod? latestPeriod(String vehicleId) {
    final periods = periodsFor(vehicleId);
    if (periods.isEmpty) return null;
    return periods.last;
  }

  List<MonthReport> reportFor(String vehicleId) {
    final logs = logsFor(vehicleId);
    return buildMonthlyReport(logs, calculatePeriods(logs));
  }

  Future<void> load() async {
    try {
      final vehicles = await _store.fetchVehicles();
      final logs = await _store.fetchLogs();
      _vehicles = vehicles;
      _logs = logs;
      loadError = null;
    } catch (error) {
      loadError = error;
    } finally {
      isReady = true;
      notifyListeners();
    }
  }

  Future<String?> addVehicle(Vehicle vehicle) async {
    final error = validateVehicle(
      name: vehicle.name,
      plate: vehicle.plateNumber,
    );
    if (error != null) return error;
    await _store.insertVehicle(vehicle);
    _vehicles = [..._vehicles, vehicle];
    notifyListeners();
    return null;
  }

  Future<String?> updateVehicle(Vehicle vehicle) async {
    final error = validateVehicle(
      name: vehicle.name,
      plate: vehicle.plateNumber,
    );
    if (error != null) return error;
    await _store.updateVehicle(vehicle);
    _vehicles = [
      for (final item in _vehicles)
        if (item.id == vehicle.id) vehicle else item,
    ];
    notifyListeners();
    return null;
  }

  Future<void> deleteVehicle(String id) async {
    await _store.deleteVehicle(id);
    _vehicles = _vehicles.where((item) => item.id != id).toList();
    _logs = _logs.where((item) => item.vehicleId != id).toList();
    notifyListeners();
  }

  String? validateNewLog(FuelLog log, {String? editingId}) {
    final litersError = validateLiters(log.liters);
    if (litersError != null) return litersError;
    final priceError = validatePrice(log.pricePerLiter);
    if (priceError != null) return priceError;
    return validateOdometer(
      odometer: log.odometer,
      logs: logsFor(log.vehicleId),
      editingId: editingId,
    );
  }

  Future<String?> addLog(FuelLog log) async {
    final error = validateNewLog(log);
    if (error != null) return error;
    await _store.insertLog(log);
    _logs = [..._logs, log];
    notifyListeners();
    return null;
  }

  Future<String?> updateLog(FuelLog log) async {
    final error = validateNewLog(log, editingId: log.id);
    if (error != null) return error;
    await _store.updateLog(log);
    _logs = [
      for (final item in _logs)
        if (item.id == log.id) log else item,
    ];
    notifyListeners();
    return null;
  }

  Future<void> deleteLog(String id) async {
    await _store.deleteLog(id);
    _logs = _logs.where((item) => item.id != id).toList();
    notifyListeners();
  }

  Future<bool> loadSample() async {
    var added = false;
    final vehicleIds = _vehicles.map((vehicle) => vehicle.id).toSet();
    for (final vehicle in sampleVehicles()) {
      if (vehicleIds.contains(vehicle.id)) continue;
      await _store.insertVehicle(vehicle);
      _vehicles = [..._vehicles, vehicle];
      vehicleIds.add(vehicle.id);
      added = true;
    }

    final logIds = _logs.map((log) => log.id).toSet();
    for (final log in sampleLogs()) {
      if (logIds.contains(log.id)) continue;
      if (!vehicleIds.contains(log.vehicleId)) continue;
      await _store.insertLog(log);
      _logs = [..._logs, log];
      logIds.add(log.id);
      added = true;
    }

    if (added) notifyListeners();
    return added;
  }
}
