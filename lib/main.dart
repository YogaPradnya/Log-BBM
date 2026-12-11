import 'package:flutter/material.dart';

import 'app.dart';
import 'data/fuel_repository.dart';
import 'data/json_fuel_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LogBbmApp(repository: FuelRepository(JsonFuelStore())));
}
