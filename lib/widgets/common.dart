import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class NoteBox extends StatelessWidget {
  const NoteBox({super.key, required this.text, this.tone = NoteTone.neutral});

  final String text;
  final NoteTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      NoteTone.neutral => (AppColors.surface, AppColors.line, AppColors.ink),
      NoteTone.warning => (
        AppColors.dangerSoft,
        const Color(0xFFF0C4C0),
        AppColors.danger,
      ),
      NoteTone.good => (
        AppColors.greenSoft,
        const Color(0xFFC9E6D6),
        AppColors.green,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.$2),
      ),
      child: Text(text, style: TextStyle(color: colors.$3, height: 1.4)),
    );
  }
}

enum NoteTone { neutral, warning, good }

class MetricBlock extends StatelessWidget {
  const MetricBlock({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor = AppColors.line,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(borderRadius: radius),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Hapus',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

void showAppInfo(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Log BBM'),
        content: const SingleChildScrollView(
          child: Text(
            'Aplikasi untuk mencatat pengisian bahan bakar dan menghitung konsumsi kendaraan.\n\n'
            'Aturan bisnis\n'
            '• Konsumsi dihitung di antara dua pengisian penuh.\n'
            '• Jarak = odometer penuh sekarang − odometer penuh sebelumnya.\n'
            '• Liter = semua liter setelah pengisian penuh sebelumnya sampai pengisian penuh sekarang.\n'
            '• Konsumsi = jarak / liter, satu angka di belakang koma.\n'
            '• Biaya per km = total biaya periode itu / jarak, dibulatkan ke rupiah.\n'
            '• Odometer harus lebih besar dari catatan sebelumnya.\n'
            '• Peringatan muncul jika konsumsi turun lebih dari 15% dari rata-rata.\n\n'
            'Contoh uji\n'
            'Penuh di 10.000 km, isi 5 L (tidak penuh) di 10.150 km, penuh 4 L di 10.400 km.\n'
            'Hasil: jarak 400 km, 9 L, 44,4 km/L, biaya Rp225/km.\n\n'
            'I Putu Gede Yoga Pradnyana\n'
            '2401020021',
            style: TextStyle(height: 1.4),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      );
    },
  );
}
