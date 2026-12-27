# Log BBM

Aplikasi Flutter untuk mencatat pengisian bahan bakar dan menghitung efisiensi kendaraan.

I Putu Gede Yoga Pradnyana · 2401020021

## Menjalankan

```bash
flutter pub get
flutter run
```

Sambungkan ponsel atau nyalakan emulator Android. Data tersimpan di perangkat. Untuk jendela Windows, pasang Visual Studio dengan workload C++ lalu jalankan `flutter run -d windows`.

Pada pemakaian pertama, ketuk **+ Kendaraan** untuk mulai mencatat pengisian BBM.

## Fitur

- Data kendaraan
- Catat pengisian: tanggal, odometer, liter, harga per liter, penuh atau tidak
- Konsumsi km per liter
- Biaya BBM per km
- Laporan pengeluaran per bulan
- Grafik konsumsi per bulan
- Peringatan jika konsumsi turun lebih dari 15% dari rata-rata

## Aturan hitung

Konsumsi dihitung di antara dua pengisian penuh.

- Jarak = odometer pengisian penuh sekarang − odometer pengisian penuh sebelumnya
- Liter = semua liter setelah pengisian penuh sebelumnya sampai pengisian penuh sekarang
- Konsumsi = jarak / liter, satu angka di belakang koma
- Biaya per km = total biaya periode itu / jarak, dibulatkan ke rupiah
- Odometer baru harus lebih besar dari catatan sebelumnya
