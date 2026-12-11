const fuelTypes = <String>[
  'Pertalite',
  'Pertamax',
  'Pertamax Turbo',
  'Solar',
  'Dexlite',
  'Pertamina Dex',
];

class Vehicle {
  const Vehicle({
    required this.id,
    required this.name,
    required this.plateNumber,
    required this.fuelType,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String plateNumber;
  final String fuelType;
  final DateTime createdAt;
}
