const monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatDate(DateTime date) {
  return '${date.day} ${monthNames[date.month - 1]} ${date.year}';
}

String formatMonth(int year, int month) {
  return '${monthNames[month - 1]} $year';
}

String formatGrouped(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return negative ? '-${buffer.toString()}' : buffer.toString();
}

String formatRupiah(num value) {
  return 'Rp${formatGrouped(value.round())}';
}

String formatCompactRupiah(num value) {
  final rounded = value.round();
  final magnitude = rounded.abs();
  if (magnitude >= 1000000) {
    final millions = (rounded / 1000000)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    final trimmed = millions.endsWith(',0')
        ? millions.substring(0, millions.length - 2)
        : millions;
    return '$trimmed jt';
  }
  if (magnitude >= 1000) {
    return '${(rounded / 1000).round()} rb';
  }
  return formatRupiah(rounded);
}

/// Angka jumlah: 10000 menjadi 10.000, 10.5 menjadi 10,5.
String formatQuantity(double value) {
  final negative = value < 0;
  var text = value.abs().toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  final parts = text.split('.');
  final whole = formatGrouped(int.parse(parts[0]));
  final body = parts.length == 1 ? whole : '$whole,${parts[1]}';
  return negative ? '-$body' : body;
}

/// Konsumsi resmi: satu angka di belakang koma. 44.444... menjadi 44,4.
String formatKmPerLiter(double value) {
  final fixed = value.toStringAsFixed(1);
  final parts = fixed.split('.');
  final whole = int.parse(parts[0]);
  final sign = whole < 0 ? '-' : '';
  return '$sign${formatGrouped(whole.abs())},${parts[1]}';
}

String formatPercent(double ratio) {
  final percent = (ratio * 1000).round() / 10;
  final fixed = percent.toStringAsFixed(1).replaceAll('.', ',');
  return '$fixed%';
}

/// Menambah titik ribuan saat mengetik. 10350 menjadi 10.350.
String formatTypedInteger(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  return formatGrouped(int.parse(digits));
}

/// Harga saat diketik. 10000 menjadi Rp10.000.
String formatTypedRupiah(String raw) {
  final grouped = formatTypedInteger(raw);
  if (grouped.isEmpty) return '';
  return 'Rp$grouped';
}

/// Menerima 10400, 10.000, 10,5, dan Rp10.000.
double? parseNumber(String raw) {
  var text = raw.trim().toLowerCase().replaceAll('rp', '').replaceAll(' ', '');
  text = text.replaceAll(RegExp(r'[^0-9,.\-]'), '');
  if (text.isEmpty) return null;

  final negative = text.startsWith('-');
  if (negative) text = text.substring(1);
  if (text.isEmpty) return null;

  if (text.contains(',')) {
    text = text.replaceAll('.', '').replaceAll(',', '.');
  } else {
    final dots = '.'.allMatches(text).length;
    if (dots > 1) {
      text = text.replaceAll('.', '');
    } else if (dots == 1) {
      final fraction = text.split('.').last;
      if (fraction.length == 3) {
        text = text.replaceAll('.', '');
      }
    }
  }

  final value = double.tryParse(text);
  if (value == null) return null;
  return negative ? -value : value;
}
