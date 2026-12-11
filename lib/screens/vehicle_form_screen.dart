import 'package:flutter/material.dart';

import '../app.dart';
import '../logic/fuel_calculator.dart';
import '../logic/ids.dart';
import '../models/vehicle.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  late final TextEditingController _name;
  late final TextEditingController _plate;
  late String _fuelType;
  String? _nameError;
  String? _plateError;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _name = TextEditingController(text: vehicle?.name ?? '');
    _plate = TextEditingController(text: vehicle?.plateNumber ?? '');
    _fuelType = vehicle?.fuelType ?? fuelTypes.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.vehicle != null;
    final types = {...fuelTypes, if (!fuelTypes.contains(_fuelType)) _fuelType};

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Ubah kendaraan' : 'Kendaraan baru'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nama kendaraan',
              hintText: 'Misalnya Honda Vario',
              errorText: _nameError,
            ),
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _plate,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nomor plat',
              hintText: 'DK 1021 YG',
              errorText: _plateError,
            ),
            onChanged: (_) {
              if (_plateError != null) setState(() => _plateError = null);
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _fuelType,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Jenis BBM'),
            items: [
              for (final type in types)
                DropdownMenuItem(value: type, child: Text(type)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _fuelType = value);
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final plate = _plate.text.trim().toUpperCase();
    final error = validateVehicle(name: name, plate: plate);
    if (error != null) {
      setState(() {
        _nameError = name.isEmpty ? error : null;
        _plateError = name.isNotEmpty && plate.isEmpty ? error : null;
      });
      return;
    }

    setState(() => _saving = true);
    final existing = widget.vehicle;
    final vehicle = Vehicle(
      id: existing?.id ?? createId(),
      name: name,
      plateNumber: plate,
      fuelType: _fuelType,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    final repository = AppScope.of(context);

    try {
      final saveError = existing == null
          ? await repository.addVehicle(vehicle)
          : await repository.updateVehicle(vehicle);
      if (!mounted) return;
      if (saveError != null) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(saveError)));
        return;
      }
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kendaraan gagal disimpan.')),
      );
    }
  }
}
