import '../models/fuel_log.dart';
import '../models/vehicle.dart';
import 'fuel_store.dart';

class MemoryFuelStore implements FuelStore {
  final List<Vehicle> _vehicles = [];
  final List<FuelLog> _logs = [];

  @override
  Future<List<Vehicle>> fetchVehicles() async => List<Vehicle>.of(_vehicles);

  @override
  Future<List<FuelLog>> fetchLogs() async => List<FuelLog>.of(_logs);

  @override
  Future<void> insertVehicle(Vehicle vehicle) async {
    _vehicles.add(vehicle);
  }

  @override
  Future<void> updateVehicle(Vehicle vehicle) async {
    final index = _vehicles.indexWhere((item) => item.id == vehicle.id);
    if (index >= 0) _vehicles[index] = vehicle;
  }

  @override
  Future<void> deleteVehicle(String id) async {
    _vehicles.removeWhere((item) => item.id == id);
    _logs.removeWhere((item) => item.vehicleId == id);
  }

  @override
  Future<void> insertLog(FuelLog log) async {
    _logs.add(log);
  }

  @override
  Future<void> updateLog(FuelLog log) async {
    final index = _logs.indexWhere((item) => item.id == log.id);
    if (index >= 0) _logs[index] = log;
  }

  @override
  Future<void> deleteLog(String id) async {
    _logs.removeWhere((item) => item.id == id);
  }
}
