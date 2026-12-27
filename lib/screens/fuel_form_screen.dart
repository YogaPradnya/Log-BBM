import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../logic/formatters.dart';
import '../logic/fuel_calculator.dart';
import '../logic/ids.dart';
import '../models/fuel_log.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class FuelFormScreen extends StatefulWidget {
  const FuelFormScreen({super.key, required this.vehicleId, this.existing});

  final String vehicleId;
  final FuelLog? existing;

  @override
  State<FuelFormScreen> createState() => _FuelFormScreenState();
}

class _FuelFormScreenState extends State<FuelFormScreen> {
  late final TextEditingController _odometer;
  late final TextEditingController _liters;
  late final TextEditingController _price;
  late DateTime _date;
  late bool _isFull;
  String? _odometerError;
  String? _litersError;
  String? _priceError;
  var _saving = false;
  var _dateReady = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _date = existing?.date ?? DateTime.now();
    _isFull = existing?.isFull ?? true;
    _odometer = TextEditingController(
      text: existing == null
          ? ''
          : formatTypedInteger(existing.odometer.round().toString()),
    );
    _liters = TextEditingController(
      text: existing == null ? '' : formatQuantity(existing.liters),
    );
    _price = TextEditingController(
      text: existing == null
          ? ''
          : formatTypedRupiah(existing.pricePerLiter.round().toString()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dateReady || widget.existing != null) return;
    _dateReady = true;
    final logs = AppScope.of(context).logsFor(widget.vehicleId);
    if (logs.isEmpty) return;
    final last = logs.first;
    final lastDay = DateTime(last.date.year, last.date.month, last.date.day);
    if (_date.isBefore(lastDay)) _date = lastDay;
    if (_price.text.isEmpty) {
      _price.text = formatTypedRupiah(last.pricePerLiter.round().toString());
    }
  }

  @override
  void dispose() {
    _odometer.dispose();
    _liters.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final liters = parseNumber(_liters.text);
    final price = parseNumber(_price.text);
    final preview = liters != null && price != null && liters > 0 && price > 0
        ? liters * price
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Ubah pengisian' : 'Catat pengisian'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const NoteBox(
            text: 'Konsumsi dihitung dari pengisian penuh sebelumnya sampai pengisian penuh ini. Isi yang tidak penuh di antaranya tetap dijumlahkan.',
          ),
          const SizedBox(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Tanggal'),
              child: Text(formatDate(_date)),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _odometer,
            keyboardType: TextInputType.number,
            inputFormatters: const [_GroupedIntegerFormatter()],
            decoration: InputDecoration(
              labelText: 'Odometer (km)',
              hintText: '10.400',
              helperText: _odometerHint(),
              errorText: _odometerError,
            ),
            onChanged: (_) {
              if (_odometerError != null) setState(() => _odometerError = null);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _liters,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Liter',
              hintText: '5 atau 5,5',
              errorText: _litersError,
            ),
            onChanged: (_) => setState(() => _litersError = null),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: const [_RupiahFormatter()],
            decoration: InputDecoration(
              labelText: 'Harga per liter',
              hintText: 'Rp10.000',
              errorText: _priceError,
            ),
            onChanged: (_) => setState(() => _priceError = null),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Tangki penuh')),
                ButtonSegment(value: false, label: Text('Tidak penuh')),
              ],
              selected: {_isFull},
              onSelectionChanged: (value) =>
                  setState(() => _isFull = value.first),
            ),
          ),
          if (preview != null) ...[
            const SizedBox(height: 14),
            Text(
              'Biaya isi ini ${formatRupiah(preview)}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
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

  String _odometerHint() {
    final logs = AppScope.of(context).logsFor(widget.vehicleId);
    if (widget.existing != null) {
      return 'Harus tetap lebih besar dari catatan sebelumnya.';
    }
    if (logs.isEmpty) return 'Catatan pertama kendaraan ini.';
    final last = logs.first;
    return 'Setelah ${formatDate(last.date)}, odometer di atas ${formatQuantity(last.odometer)} km.';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Tanggal pengisian',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    final odometer = parseNumber(_odometer.text);
    final liters = parseNumber(_liters.text);
    final price = parseNumber(_price.text);
    final repository = AppScope.of(context);
    final existing = widget.existing;

    final odometerError = odometer == null
        ? 'Isi odometer dengan angka.'
        : validateOdometer(
            odometer: odometer,
            date: _date,
            logs: repository.logsFor(widget.vehicleId),
            editingId: existing?.id,
          );
    final litersError = liters == null
        ? 'Isi jumlah liter dengan angka.'
        : validateLiters(liters);
    final priceError = price == null
        ? 'Isi harga per liter dengan angka.'
        : validatePrice(price);

    if (odometerError != null || litersError != null || priceError != null) {
      setState(() {
        _odometerError = odometerError;
        _litersError = litersError;
        _priceError = priceError;
      });
      return;
    }

    setState(() => _saving = true);
    final log = FuelLog(
      id: existing?.id ?? createId(),
      vehicleId: widget.vehicleId,
      date: DateTime(_date.year, _date.month, _date.day),
      odometer: odometer!,
      liters: liters!,
      pricePerLiter: price!,
      isFull: _isFull,
    );

    try {
      final error = existing == null
          ? await repository.addLog(log)
          : await repository.updateLog(log);
      if (!mounted) return;
      if (error != null) {
        setState(() {
          _saving = false;
          _odometerError = error;
        });
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Pengisian tersimpan.' : 'Pengisian diperbarui.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengisian gagal disimpan.')),
      );
    }
  }
}

class _GroupedIntegerFormatter extends TextInputFormatter {
  const _GroupedIntegerFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatTypedInteger(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _RupiahFormatter extends TextInputFormatter {
  const _RupiahFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatTypedRupiah(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
