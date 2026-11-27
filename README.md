# Lampu Jalan Otomatis (PJU IoT Flutter)

Aplikasi mobile Flutter (Material 3) untuk mengontrol dan memantau sistem **Penerangan Jalan Umum (PJU) otomatis** berbasis **Arduino Uno (ATmega328P)**, **sensor LDR**, **modul relay/lampu**, modul Wi-Fi **ESP8266**, dan **Firebase Realtime Database**.

---

## 1. Struktur Folder

```text
├── android/app/src/main/AndroidManifest.xml   # Izin INTERNET, GPS, POST_NOTIFICATIONS, ALARM
├── android/app/build.gradle.kts               # Konfigurasi Android & coreLibraryDesugaring
├── firebase/database.rules.json               # Contoh aturan keamanan Firebase RTDB
├── lib/
│   ├── firebase_options.dart                  # Hasil `flutterfire configure` (placeholder siap pakai)
│   ├── main.dart                              # Entrypoint & switch USE_MOCK / Firebase
│   ├── models/
│   │   ├── app_settings.dart                  # Pengaturan saklar notifikasi & ID perangkat
│   │   ├── device_state.dart                  # Status, Info, Location, Command, SyncStatus
│   │   └── history_entry.dart                 # Model tabel SQLite `riwayat` & filter
│   ├── providers/
│   │   └── pju_provider.dart                  # State management Provider, round-trip, offline check
│   ├── repositories/
│   │   ├── device_repository.dart             # Kelas abstrak DeviceRepository
│   │   ├── firebase_device_repository.dart    # Implementasi Firebase RTDB + Auth Anonim
│   │   └── mock_device_repository.dart        # Implementasi simulasi (--dart-define=USE_MOCK=true)
│   ├── screens/
│   │   ├── main_shell.dart                    # Bottom navigation 4 tab
│   │   ├── home_screen.dart                   # Layar Beranda
│   │   ├── control_screen.dart                # Layar Kontrol & Kalibrasi
│   │   ├── history_screen.dart                # Layar Riwayat
│   │   └── device_screen.dart                 # Layar Perangkat & GPS
│   ├── services/
│   │   ├── db_service.dart                    # SQLite lokal (riwayat & kalkulasi durasi menyala)
│   │   ├── location_service.dart              # GPS (geolocator + permission_handler + geocoding)
│   │   ├── notification_service.dart          # Notifikasi lokal & jadwal harian 07.00 WIB
│   │   └── preferences_service.dart           # SharedPreferences
│   ├── theme/
│   │   ├── app_colors.dart                    # Palet pastel & helper kontras 0xFF14193A
│   │   └── app_theme.dart                     # Material 3 Light & Dark theme + Plus Jakarta Sans
│   └── widgets/
│       ├── hero_status_card.dart
│       ├── pastel_segmented_control.dart
│       ├── pju_bottom_nav.dart
│       ├── pole_map_illustration.dart
│       ├── power_halo_button.dart
│       ├── screen_header.dart
│       └── sync_status_card.dart
├── test/pju_test.dart
└── pubspec.yaml
```

---

## 2. Arsitektur Data & Protokol Serial

```text
Aplikasi Flutter <-> Firebase Realtime Database <-> ESP8266 <-> Arduino Uno (9600 baud)
```

Node pada Firebase Realtime Database (`/devices/ARD-LMP-001`):
- `status`: `ldr_raw` (0–1023), `ldr_percent` (0–100), `lamp` (`"ON"`/`"OFF"`), `mode` (`"AUTO"`/`"MANUAL"`), `threshold` (0–100), `last_seen` (epoch ms/ServerValue.timestamp, heartbeat tiap 5 detik dari ESP8266).
- `command` (ditulis aplikasi): `id` (string unik) + field yang diubah (`lamp`, `mode`, atau `threshold`).
- `ack` (ditulis ESP8266): `command_id`.
- `info`: `board`, `sensor`, `ssid`, `rssi`.
- `location`: `lat`, `lng`, `label`.

Protokol serial ESP8266 <-> Arduino (9600 baud, diakhiri `\n`):
- **ESP8266 -> Arduino**: `LAMP:ON` | `LAMP:OFF` | `MODE:AUTO` | `MODE:MANUAL` | `THR:30` | `STATUS?`
- **Arduino -> ESP8266**: `STATUS,RAW=312,PCT=30,LAMP=ON,MODE=AUTO,THR=30`
- Catatan: perintah `LAMP:ON` / `LAMP:OFF` otomatis memindahkan mode ke `MANUAL`.

---

## 3. Keamanan Firebase & Akses Perangkat ESP8266

File aturan keamanan tersedia di `firebase/database.rules.json`:
- Hanya pengguna terautentikasi (`auth != null`) yang boleh membaca data, mengirim `command`, dan memperbarui `location`.
- Node `status`, `ack`, dan `info` hanya boleh ditulis oleh akun perangkat yang memiliki klaim token `role == 'device'` atau `device_id == $deviceId`.

### Cara ESP8266 Mengakses Database Tanpa Membuka Publik (`".read": true`)
Jangan pernah membuka database publik atau memakai *legacy database secret*. Gunakan **akun khusus perangkat**:
1. Di **Firebase Console -> Authentication -> Sign-in method**, aktifkan **Anonymous** (untuk aplikasi Flutter) dan **Email/Password** (untuk perangkat ESP8266).
2. Buat akun khusus untuk tiap perangkat/tiang, misalnya `ard-lmp-001@pju-device.local` dengan kata sandi kuat.
3. Opsional (direkomendasikan untuk produksi): tetapkan *Custom Claims* via Firebase Admin SDK (`{ "role": "device", "device_id": "ARD-LMP-001" }`) agar perangkat hanya bisa menulis status tiangnya sendiri dan tidak bisa memodifikasi node perangkat lain.
4. Pada firmware ESP8266:
   - Gunakan library **Firebase-ESP-Client** (Mobizt) dengan konfigurasi `auth.user.email` + `auth.user.password` + `config.api_key`, **atau** lakukan HTTP POST ke Firebase Auth REST API (`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=WEB_API_KEY`) untuk memperoleh `idToken` (berlaku 1 jam) dan `refreshToken`.
   - Sertakan `?auth=<idToken>` pada setiap permintaan HTTP PATCH/PUT/GET ke Realtime Database, dan perbarui token secara berkala menggunakan `securetoken.googleapis.com/v1/token`.

---

## 4. Langkah Menyiapkan Proyek Firebase

1. Buat proyek baru di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan **Realtime Database** (pilih lokasi terdekat, mis. `asia-southeast1`), lalu tempel isi `firebase/database.rules.json` ke tab **Rules**.
3. Aktifkan **Authentication** -> **Anonymous** (dan **Email/Password** untuk ESP8266).
4. Pasang CLI FlutterFire dan jalankan di root folder proyek:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah ini akan mengisi `lib/firebase_options.dart` dan meletakkan `android/app/google-services.json`.
5. Buka `android/app/build.gradle.kts`, lalu aktifkan baris plugin Google Services:
   ```kotlin
   id("com.google.gms.google-services")
   ```
   Pastikan `android/settings.gradle.kts` juga mendeklarasikan plugin `com.google.gms.google-services` jika proyek dibuat manual.

---

## 5. Cara Menjalankan Aplikasi

### A. Mode Simulasi Tanpa Hardware (Direkomendasikan untuk Demo Cepat)
1. Pastikan Flutter SDK terpasang (`flutter --version`).
2. Jika folder `android/` baru dibuat sebagian, lengkapi file platform standar Flutter dengan menjalankan:
   ```bash
   flutter create . --platforms=android
   ```
   *(Jangan menimpa `AndroidManifest.xml` dan `build.gradle.kts` yang sudah berisi izin serta desugaring; atau salin ulang izin dari file yang sudah disediakan).*
3. Unduh dependensi:
   ```bash
   flutter pub get
   ```
4. Jalankan dalam mode simulasi:
   ```bash
   flutter run --dart-define=USE_MOCK=true
   ```

### B. Mode Produksi (Terhubung ke Firebase & ESP8266/Arduino)
Setelah `flutterfire configure` selesai:
```bash
flutter pub get
flutter run
```
Atau eksplisit:
```bash
flutter run --dart-define=USE_MOCK=false
```

### C. Menjalankan Pengujian Unit & Widget
```bash
flutter test
```
