import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../logic/formatters.dart';
import '../models/vehicle.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'vehicle_detail_screen.dart';
import 'vehicle_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: repository.isReady
            ? FloatingActionButton.extended(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const VehicleFormScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Kendaraan'),
              )
            : null,
        body: repository.isReady
            ? _HomeBody(onSample: () => _loadSample(context))
            : const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_gas_station, color: AppColors.amberDark),
                    SizedBox(height: 12),
                    Text('Memuat data...'),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _loadSample(BuildContext context) async {
    final repository = AppScope.of(context);
    try {
      final added = await repository.loadSample();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(added ? 'Contoh uji dimuat.' : 'Contoh uji sudah ada.'),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Contoh uji gagal dimuat.')));
    }
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.onSample});

  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final vehicles = repository.vehicles;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _Header(onSample: onSample)),
        if (repository.loadError != null && vehicles.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Data kendaraan tidak bisa dibuka.'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: repository.load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          )
        else if (vehicles.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyVehicles(onSample: onSample),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            sliver: SliverList.separated(
              itemCount: vehicles.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _VehicleCard(vehicle: vehicles[index]);
              },
            ),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSample});

  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final vehicles = repository.vehicles;
    final warnings = vehicles
        .where(
          (vehicle) => repository.latestPeriod(vehicle.id)?.hasWarning ?? false,
        )
        .length;
    final top = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, top + 10, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Log BBM',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Efisiensi kendaraan',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: AppColors.ink),
                onSelected: (value) {
                  if (value == 'sample') {
                    onSample();
                  } else if (value == 'about') {
                    showAppInfo(context);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'sample',
                    child: Text('Muat contoh uji'),
                  ),
                  PopupMenuItem(
                    value: 'about',
                    child: Text('Tentang aplikasi'),
                  ),
                ],
              ),
            ],
          ),
          if (vehicles.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderChip(
                    icon: Icons.directions_car_outlined,
                    label: '${vehicles.length} kendaraan',
                  ),
                  if (warnings > 0)
                    _HeaderChip(
                      icon: Icons.warning_amber_rounded,
                      label: '$warnings peringatan',
                      danger: true,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.icon,
    required this.label,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.ink;
    final background = danger ? AppColors.dangerSoft : AppColors.surface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: danger ? const Color(0xFFF0C4C0) : AppColors.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyVehicles extends StatelessWidget {
  const _EmptyVehicles({required this.onSample});

  final VoidCallback onSample;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.local_gas_station_outlined,
            size: 48,
            color: AppColors.amberDark,
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada kendaraan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tambah kendaraan, lalu catat setiap pengisian. Konsumsi baru muncul setelah dua kali tangki penuh.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onSample,
            icon: const Icon(Icons.science_outlined),
            label: const Text('Muat contoh uji'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Contoh soal: penuh 10.000 km, 5 L di 10.150 km, penuh 4 L di 10.400 km → 44,4 km/L dan Rp225/km.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final logs = repository.logsFor(vehicle.id);
    final period = repository.latestPeriod(vehicle.id);
    final odometer = logs.isEmpty
        ? 'Belum ada'
        : '${formatQuantity(logs.first.odometer)} km';
    final consumption = period == null
        ? 'Butuh 2x penuh'
        : '${formatKmPerLiter(period.kmPerLiter)} km/L';
    final cost = period == null ? '—' : '${formatRupiah(period.costPerKm)}/km';
    final warning = period?.hasWarning ?? false;

    return SurfaceCard(
      borderColor: warning ? const Color(0xFFF0C4C0) : AppColors.line,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => VehicleDetailScreen(vehicleId: vehicle.id),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: warning
                      ? AppColors.dangerSoft
                      : const Color(0xFFFFF1E4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_gas_station,
                  color: warning ? AppColors.danger : AppColors.amberDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vehicle.plateNumber} · ${vehicle.fuelType}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
          if (warning) ...[const SizedBox(height: 12), const _WarningChip()],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricBlock(label: 'Odometer', value: odometer),
              ),
              Expanded(
                child: MetricBlock(
                  label: 'Konsumsi',
                  value: consumption,
                  valueColor: warning ? AppColors.danger : AppColors.ink,
                ),
              ),
              Expanded(
                child: MetricBlock(label: 'Biaya', value: cost),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WarningChip extends StatelessWidget {
  const _WarningChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Peringatan · turun lebih dari 15%',
        style: TextStyle(
          color: AppColors.danger,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
