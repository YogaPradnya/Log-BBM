import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../logic/formatters.dart';
import '../models/consumption.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.vehicleId});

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
    final months = repository.reportFor(vehicleId);
    final totalExpense = logs.fold<double>(0, (sum, log) => sum + log.cost);
    final totalLiters = logs.fold<double>(0, (sum, log) => sum + log.liters);
    final average = periods.isEmpty
        ? null
        : periods.map((period) => period.kmPerLiter).reduce((a, b) => a + b) /
              periods.length;
    final consumptionMonths = months
        .where((month) => month.averageKmPerLiter != null)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan bulanan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(
            vehicle.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            vehicle.plateNumber,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          if (logs.isEmpty)
            const NoteBox(
              text: 'Belum ada pengisian, jadi laporan bulan ini masih kosong.',
            )
          else ...[
            SurfaceCard(
              child: Row(
                children: [
                  Expanded(
                    child: MetricBlock(
                      label: 'Pengeluaran',
                      value: formatRupiah(totalExpense),
                    ),
                  ),
                  Expanded(
                    child: MetricBlock(
                      label: 'Liter',
                      value: '${formatQuantity(totalLiters)} L',
                    ),
                  ),
                  Expanded(
                    child: MetricBlock(
                      label: 'Rata-rata',
                      value: average == null
                          ? '—'
                          : '${formatKmPerLiter(average)} km/L',
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeading('Pengeluaran per bulan'),
            _MonthLineChart(
              labels: [
                for (final month in months)
                  formatMonth(month.year, month.month),
              ],
              values: [for (final month in months) month.expense],
              color: AppColors.tealDark,
              zeroBased: true,
              formatValue: formatCompactRupiah,
            ),
            const SizedBox(height: 8),
            const Text(
              'Pengeluaran menjumlahkan semua isi pada bulan itu, termasuk pengisian penuh yang membuka periode.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SectionHeading('Konsumsi per bulan'),
            if (consumptionMonths.isEmpty)
              const NoteBox(
                text: 'Isi tangki penuh sekali lagi agar rata-rata dan grafik muncul.',
              )
            else
              _MonthLineChart(
                labels: [
                  for (final month in consumptionMonths)
                    formatMonth(month.year, month.month),
                ],
                values: [
                  for (final month in consumptionMonths)
                    month.averageKmPerLiter!,
                ],
                color: AppColors.green,
                zeroBased: false,
                formatValue: (value) => formatKmPerLiter(value),
              ),
            const SizedBox(height: 8),
            const Text(
              'Konsumsi bulan ini adalah rata-rata km/L dari periode yang ditutup pada bulan tersebut.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SectionHeading('Rincian'),
            const _TableHeader(),
            for (final month in months) _MonthRow(month: month),
          ],
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'Bulan',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Liter',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'Biaya',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'km/L',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({required this.month});

  final MonthReport month;

  @override
  Widget build(BuildContext context) {
    final km = month.averageKmPerLiter;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatMonth(month.year, month.month),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${month.fillCount} isi',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              formatQuantity(month.liters),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              formatRupiah(month.expense),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              km == null ? '—' : formatKmPerLiter(km),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthLineChart extends StatefulWidget {
  const _MonthLineChart({
    required this.labels,
    required this.values,
    required this.color,
    required this.zeroBased,
    required this.formatValue,
  });

  final List<String> labels;
  final List<double> values;
  final Color color;
  final bool zeroBased;
  final String Function(double value) formatValue;

  @override
  State<_MonthLineChart> createState() => _MonthLineChartState();
}

class _MonthLineChartState extends State<_MonthLineChart> {
  var _drawn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _drawn = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.values;
    if (values.isEmpty) return const SizedBox.shrink();

    final lowest = values.reduce(math.min).toDouble();
    final highest = values.reduce(math.max).toDouble();
    final minY = widget.zeroBased
        ? 0.0
        : math.max(0, lowest - _pad(lowest, highest)).toDouble();
    final maxY = math
        .max(
          highest + (widget.zeroBased ? highest * 0.2 : _pad(lowest, highest)),
          minY + 1,
        )
        .toDouble();
    final interval = _axisInterval(maxY - minY);
    final labelInterval = widget.labels.length > 6 ? 2.0 : 1.0;
    final spots = [
      for (var i = 0; i < values.length; i++)
        FlSpot(i.toDouble(), _drawn ? values[i] : minY),
    ];

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: math.max(1, values.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: true,
            horizontalInterval: interval,
            verticalInterval: 1,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.line, strokeWidth: 1),
            getDrawingVerticalLine: (_) =>
                const FlLine(color: AppColors.line, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => AppColors.ink,
              getTooltipItems: (spots) {
                return [
                  for (final spot in spots)
                    LineTooltipItem(
                      '${_labelFor(spot.x)}\n${widget.formatValue(spot.y)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                ];
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      widget.formatValue(value),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: labelInterval,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if ((value - index).abs() > 0.01 ||
                      index < 0 ||
                      index >= widget.labels.length) {
                    return const SizedBox.shrink();
                  }
                  final short = widget.labels[index].split(' ').first;
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      short,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.28,
              preventCurveOverShooting: true,
              color: widget.color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) {
                  return FlDotCirclePainter(
                    radius: 4.5,
                    color: widget.color,
                    strokeWidth: 2,
                    strokeColor: AppColors.surface,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: widget.color.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  String _labelFor(double x) {
    final index = x.round();
    if (index < 0 || index >= widget.labels.length) return '';
    return widget.labels[index];
  }

  double _pad(double lowest, double highest) {
    final span = (highest - lowest).abs();
    return span < 1 ? 5 : span * 0.35;
  }
}

double _axisInterval(double range) {
  if (range <= 0 || range.isNaN || range.isInfinite) return 1;
  final rough = range / 4;
  final exponent = (math.log(rough) / math.ln10).floor();
  final magnitude = math.pow(10, exponent).toDouble();
  if (magnitude <= 0 || magnitude.isNaN || magnitude.isInfinite) return 1;
  final residual = rough / magnitude;
  final nice = residual <= 1
      ? 1.0
      : residual <= 2
      ? 2.0
      : residual <= 5
      ? 5.0
      : 10.0;
  final interval = nice * magnitude;
  if (interval <= 0 || interval.isNaN) return 1;
  return interval;
}
