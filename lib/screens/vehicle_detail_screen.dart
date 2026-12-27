import 'package:flutter/material.dart';

import '../app.dart';
import '../logic/formatters.dart';
import '../models/consumption.dart';
import '../models/fuel_log.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'fuel_form_screen.dart';
import 'report_screen.dart';
import 'vehicle_form_screen.dart';

class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final vehicle = repository.vehicleById(vehicleId);
    if (vehicle == null) {
      return const Scaffold(
        body: Center(child: Text('Kendaraan tidak ditemukan.')),
      );
    }

    final logs = repository.logsFor(vehicleId);
    final periods = repository.periodsFor(vehicleId);
    final latest = periods.isEmpty ? null : periods.last;
    final fullCount = logs.where((log) => log.isFull).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(vehicle.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Ubah kendaraan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => VehicleFormScreen(vehicle: vehicle),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus kendaraan',
            onPressed: () => _deleteVehicle(context, vehicle.name),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => FuelFormScreen(vehicleId: vehicleId),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Pengisian'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 128),
        children: [
          Text(
            '${vehicle.plateNumber} · ${vehicle.fuelType}',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          if (latest != null && latest.hasWarning) ...[
            NoteBox(
              tone: NoteTone.warning,
              text:
                  'Peringatan. Sekarang ${formatKmPerLiter(latest.kmPerLiter)} km/L, '
                  'turun ${formatPercent(latest.dropRatio!)} dari rata-rata '
                  '${formatKmPerLiter(latest.previousAverageKmPerLiter!)} km/L.',
            ),
            const SizedBox(height: 12),
          ],
          _ConsumptionHero(
            period: latest,
            fullCount: fullCount,
            hasLogs: logs.isNotEmpty,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ReportScreen(vehicleId: vehicleId),
                ),
              );
            },
            icon: const Icon(Icons.bar_chart),
            label: const Text('Laporan bulanan'),
          ),
          const SectionHeading('Riwayat pengisian'),
          if (logs.isEmpty)
            const NoteBox(text: 'Belum ada pengisian untuk kendaraan ini.')
          else ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Ketuk untuk mengubah. Tahan untuk menghapus.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            for (final log in logs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LogTile(log: log),
              ),
          ],
          const SectionHeading('Periode konsumsi'),
          if (periods.isEmpty)
            const NoteBox(
              text: 'Isi tangki penuh sekali lagi agar konsumsi muncul.',
            )
          else
            for (final period in periods.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PeriodCard(period: period),
              ),
        ],
      ),
    );
  }

  Future<void> _deleteVehicle(BuildContext context, String name) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hapus kendaraan?',
      message: '$name dan semua catatan pengisiannya akan dihapus.',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await AppScope.of(context).deleteVehicle(vehicleId);
      if (!context.mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kendaraan gagal dihapus.')));
    }
  }
}

class _ConsumptionHero extends StatelessWidget {
  const _ConsumptionHero({
    required this.period,
    required this.fullCount,
    required this.hasLogs,
  });

  final ConsumptionPeriod? period;
  final int fullCount;
  final bool hasLogs;

  @override
  Widget build(BuildContext context) {
    final current = period;
    if (current == null) {
      return NoteBox(
        text: hasLogs
            ? fullCount == 0
                  ? 'Tandai satu pengisian sebagai tangki penuh.'
                  : 'Isi tangki penuh sekali lagi agar konsumsi muncul.'
            : 'Catat pengisian pertama, lalu tandai tangki penuh.',
      );
    }

    final warning = current.hasWarning;
    return SurfaceCard(
      borderColor: warning ? const Color(0xFFF0C4C0) : AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KONSUMSI TERAKHIR',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatKmPerLiter(current.kmPerLiter),
            style: TextStyle(
              fontSize: 56,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.5,
              color: warning ? AppColors.danger : AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text('km/liter', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 14),
          Text(
            '${formatQuantity(current.startOdometer)} → ${formatQuantity(current.endOdometer)} km',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: MetricBlock(
                  label: 'Jarak',
                  value: '${formatQuantity(current.distanceKm)} km',
                ),
              ),
              Expanded(
                child: MetricBlock(
                  label: 'Liter',
                  value: '${formatQuantity(current.liters)} L',
                ),
              ),
              Expanded(
                child: MetricBlock(
                  label: 'Biaya',
                  value: '${formatRupiah(current.costPerKm)}/km',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.period});

  final ConsumptionPeriod period;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDate(period.endDate),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (period.hasWarning)
                const Text(
                  'Peringatan',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${formatQuantity(period.startOdometer)} → ${formatQuantity(period.endOdometer)} km',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Text(
            '${formatQuantity(period.distanceKm)} km ÷ ${formatQuantity(period.liters)} L = ${formatKmPerLiter(period.kmPerLiter)} km/L',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${formatRupiah(period.costPerKm)}/km · total ${formatRupiah(period.totalCost)}',
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.log});

  final FuelLog log;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: () => _edit(context),
      onLongPress: () => _showActions(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  formatDate(log.date),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              _FullBadge(isFull: log.isFull),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatQuantity(log.odometer)} km · ${formatQuantity(log.liters)} L · ${formatRupiah(log.pricePerLiter)}/L',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            formatRupiah(log.cost),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FuelFormScreen(vehicleId: log.vehicleId, existing: log),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Ubah pengisian'),
                onTap: () => Navigator.pop(context, 'edit'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                ),
                title: const Text('Hapus pengisian'),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ],
          ),
        );
      },
    );
    if (!context.mounted || action == null) return;
    if (action == 'edit') {
      _edit(context);
    } else if (action == 'delete') {
      await _delete(context);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hapus pengisian?',
      message:
          'Catatan ${formatQuantity(log.odometer)} km pada ${formatDate(log.date)} akan dihapus.',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await AppScope.of(context).deleteLog(log.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pengisian gagal dihapus.')));
    }
  }
}

class _FullBadge extends StatelessWidget {
  const _FullBadge({required this.isFull});

  final bool isFull;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isFull ? AppColors.greenSoft : AppColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isFull ? 'Penuh' : 'Tidak penuh',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: isFull ? AppColors.green : AppColors.muted,
        ),
      ),
    );
  }
}
