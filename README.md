# Lampu Jalan Otomatis (Flutter + Arduino Uno + HC-05/HC-06)

Aplikasi mobile Flutter (Material 3) berbahasa Indonesia untuk memantau dan mengendalikan rangkaian **Sistem Penerangan Jalan Otomatis** berbasis Arduino Uno (ATmega328P), sensor cahaya LDR, modul relay/LED, dan modul Bluetooth Classic HC-05/HC-06.

## Struktur Folder

```text
├── android/
│   └── app/
│       ├── build.gradle.kts                  # Konfigurasi minSdk 23, compileSdk 35, desugaring
│       └── src/main/AndroidManifest.xml      # Izin Bluetooth Classic (Android <= 11 & 12+) + Notifikasi
├── arduino/
│   └── lampu_jalan_otomatis.ino              # Sketsa Arduino Uno siap unggah (9600 baud)
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── app_settings.dart
│   │   ├── bluetooth_device_info.dart
│   │   ├── device_status.dart
│   │   └── riwayat_item.dart
│   ├── repositories/
│   │   └── riwayat_repository.dart           # Abstraksi repositori (siap migrasi ke Firebase)
│   ├── services/
│   │   ├── bluetooth_service.dart            # Abstract DeviceService + BluetoothDeviceService + MockDeviceService
│   │   ├── db_service.dart                   # SQLite tabel `riwayat`
│   │   ├── notification_service.dart         # Notifikasi lokal perubahan status & putus koneksi
│   │   ├── preferences_service.dart          # shared_preferences
│   │   └── report_service.dart               # Statistik, ringkasan teks, ekspor CSV, share_plus
│   ├── providers/
│   │   ├── lamp_provider.dart
│   │   ├── riwayat_provider.dart
│   │   └── settings_provider.dart
│   ├── screens/
│   │   ├── home_screen.dart
│   │   ├── main_navigation_screen.dart
│   │   ├── report_screen.dart
│   │   └── settings_screen.dart
│   ├── widgets/
│   │   ├── connection_chip.dart
│   │   ├── device_picker_sheet.dart
│   │   ├── error_banner_card.dart
│   │   ├── light_chart_card.dart
│   │   ├── metric_small_card.dart
│   │   ├── power_button.dart
│   │   ├── riwayat_list_tile.dart
│   │   └── status_hero_card.dart
│   └── theme/
│       └── app_theme.dart
└── test/
    ├── device_protocol_test.dart
    └── widget_test.dart
```

## Catatan Platform Bluetooth Classic

Komunikasi Bluetooth Classic (RFCOMM/SPP untuk modul HC-05 / HC-06) melalui paket `flutter_bluetooth_classic_serial` hanya ditujukan untuk **Android**. Untuk demonstrasi aplikasi tanpa perangkat keras atau di luar Android, aktifkan **Mode Simulasi (Demo)** pada menu **Pengaturan**.

## Protokol Serial (9600 baud, diakhiri `\n`)

- **Aplikasi -> Arduino:**
  - `STATUS?`
  - `LAMP:ON` *(otomatis mengubah mode ke MANUAL)*
  - `LAMP:OFF` *(otomatis mengubah mode ke MANUAL)*
  - `MODE:AUTO`
  - `MODE:MANUAL`
  - `THR:500` *(rentang 100 - 900)*
- **Arduino -> Aplikasi:**
  - `STATUS,LDR=312,LAMP=ON,MODE=AUTO,THR=500`

## Langkah Menjalankan Aplikasi

1. Pastikan Flutter SDK (`>= 3.27.0`) dan Android Studio / Android SDK sudah terpasang.
2. Jika folder `android/` belum memiliki file Gradle wrapper (`gradlew`, `settings.gradle.kts`, `MainActivity.kt`), inisialisasi runner Android di folder proyek dengan:
   - Jalankan `flutter create --platforms=android --org com.lampujalan .` di direktori sementara, lalu salin file runner (`android/gradlew*`, `android/gradle/`, `android/build.gradle.kts`, `android/settings.gradle.kts`, `android/gradle.properties`, `android/app/src/main/kotlin/.../MainActivity.kt`, `android/app/src/main/res/`) ke proyek ini tanpa menimpa `lib/`, `pubspec.yaml`, `android/app/build.gradle.kts`, dan `android/app/src/main/AndroidManifest.xml`.
3. Unduh seluruh dependensi:
   ```sh
   flutter pub get
   ```
4. Jalankan pengujian unit & widget (opsional):
   ```sh
   flutter test
   ```
5. Sambungkan HP Android (Android USB Debugging aktif) lalu jalankan aplikasi:
   ```sh
   flutter run
   ```
6. Pasangkan modul **HC-05 / HC-06** terlebih dahulu lewat pengaturan Bluetooth Android (PIN standar `1234` atau `0000`), atau langsung aktifkan **Mode Simulasi** di tab **Pengaturan**.
