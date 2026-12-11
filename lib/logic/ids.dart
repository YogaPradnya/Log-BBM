import 'dart:math';

String createId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  final salt = Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
  return '$time$salt';
}
