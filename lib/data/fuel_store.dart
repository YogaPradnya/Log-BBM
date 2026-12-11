import '../models/fuel_log.dart';
import '../models/vehicle.dart';

abstract class FuelStore {
  Future<List<Vehicle>> fetchVehicles();
  Future<List<FuelLog>> fetchLogs();
  Future<void> insertVehicle(Vehicle vehicle);
  Future<void> updateVehicle(Vehicle vehicle);
  Future<void> deleteVehicle(String id);
  Future<void> insertLog(FuelLog log);
  Future<void> updateLog(FuelLog log);
  Future<void> deleteLog(String id);
}
