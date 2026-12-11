import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:log_bbm/app.dart';
import 'package:log_bbm/data/fuel_repository.dart';
import 'package:log_bbm/data/memory_fuel_store.dart';

void main() {
  testWidgets('contoh uji, laporan, dan peringatan mengikuti aturan bisnis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = FuelRepository(MemoryFuelStore());
    await repository.load();
    await repository.loadSample();

    await tester.pumpWidget(LogBbmApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Contoh Uji'), findsOneWidget);
    expect(find.text('Motor Harian'), findsOneWidget);
    expect(find.textContaining('44,4'), findsWidgets);
    expect(find.textContaining('Rp225/km'), findsWidgets);
    expect(find.textContaining('Peringatan'), findsWidgets);

    await tester.tap(find.text('Contoh Uji'));
    await tester.pumpAndSettle();

    expect(find.text('400 km ÷ 9 L = 44,4 km/L'), findsOneWidget);
    expect(find.textContaining('Rp225/km'), findsWidgets);

    await tester.tap(find.text('Laporan bulanan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengeluaran per bulan'), findsOneWidget);
    expect(find.text('Konsumsi per bulan'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Rp90.000'), 300);
    expect(find.textContaining('Rp90.000'), findsWidgets);

    await _goBack(tester);

    await tester.tap(find.text('Pengisian'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9900');
    await tester.enterText(fields.at(1), '5');
    await tester.enterText(fields.at(2), '10000');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('catatan sebelumnya (10.400 km)'),
      findsOneWidget,
    );

    await _goBack(tester);
    await _goBack(tester);

    await tester.tap(find.text('Motor Harian'));
    await tester.pumpAndSettle();
    expect(find.textContaining('17,8%'), findsOneWidget);
    expect(find.textContaining('37,0'), findsWidgets);
    expect(find.textContaining('45,0'), findsWidgets);
  });
}

Future<void> _goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).last);
  await tester.pumpAndSettle();
}
