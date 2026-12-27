import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:log_bbm/app.dart';
import 'package:log_bbm/data/fuel_repository.dart';
import 'package:log_bbm/data/memory_fuel_store.dart';

import 'fixtures/legacy_demo.dart';

void main() {
  testWidgets('instalasi baru langsung membuka beranda tanpa menu demo', (
    tester,
  ) async {
    final repository = FuelRepository(MemoryFuelStore());
    await tester.pumpWidget(LogBbmApp(repository: repository));
    await tester.pump();

    expect(find.text('Belum ada kendaraan'), findsOneWidget);
    expect(find.text('Kendaraan'), findsOneWidget);
    expect(find.text('Muat contoh uji'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(find.text('Tentang aplikasi'), findsOneWidget);
    expect(find.text('Muat contoh uji'), findsNothing);
  });

  testWidgets('contoh uji, laporan, dan peringatan mengikuti aturan bisnis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryFuelStore();
    for (final vehicle in demoVehicles) {
      await store.insertVehicle(vehicle);
    }
    for (final log in demoLogs) {
      await store.insertLog(log);
    }
    final repository = FuelRepository(store);

    await tester.pumpWidget(LogBbmApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Contoh Uji'), findsOneWidget);
    expect(find.text('Motor Harian'), findsOneWidget);
    expect(find.text('Belum ada'), findsNothing);
    expect(find.textContaining('44,4'), findsWidgets);
    expect(find.textContaining('Rp225/km'), findsWidgets);
    expect(find.textContaining('Peringatan'), findsWidgets);

    await tester.tap(find.text('Contoh Uji'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Rp225/km'), findsWidgets);

    await tester.tap(find.text('Laporan bulanan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengeluaran per bulan'), findsOneWidget);
    expect(find.text('Konsumsi per bulan'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Rp90.000'), 300);
    expect(find.textContaining('Rp90.000'), findsWidgets);

    await _goBack(tester);
    await tester.scrollUntilVisible(
      find.text('400 km ÷ 9 L = 44,4 km/L'),
      300,
    );
    expect(find.text('400 km ÷ 9 L = 44,4 km/L'), findsOneWidget);

    await tester.tap(find.text('Pengisian'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9900');
    await tester.enterText(fields.at(1), '5');
    await tester.enterText(fields.at(2), '10000');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('10.400 km'), findsOneWidget);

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
