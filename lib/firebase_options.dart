// File placeholder konfigurasi Firebase.
// Jalankan perintah `flutterfire configure` di terminal untuk mengganti file ini
// dengan konfigurasi asli proyek Firebase Anda.
//
// Selama menjalankan mode simulasi (`--dart-define=USE_MOCK=true`),
// file ini tidak dipanggil sehingga aplikasi tetap dapat langsung berjalan.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions belum dikonfigurasi untuk web. '
        'Jalankan `flutterfire configure`.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk platform ini. '
          'Jalankan `flutterfire configure`.',
        );
    }
  }

  // Ganti nilai-nilai di bawah lewat `flutterfire configure` sebelum memakai Firebase asli.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'GANTI_DENGAN_API_KEY_ANDROID',
    appId: 'GANTI_DENGAN_APP_ID_ANDROID',
    messagingSenderId: 'GANTI_DENGAN_SENDER_ID',
    projectId: 'GANTI_DENGAN_PROJECT_ID',
    databaseURL: 'https://GANTI_DENGAN_PROJECT_ID-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'GANTI_DENGAN_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'GANTI_DENGAN_API_KEY_IOS',
    appId: 'GANTI_DENGAN_APP_ID_IOS',
    messagingSenderId: 'GANTI_DENGAN_SENDER_ID',
    projectId: 'GANTI_DENGAN_PROJECT_ID',
    databaseURL: 'https://GANTI_DENGAN_PROJECT_ID-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'GANTI_DENGAN_PROJECT_ID.appspot.com',
    iosBundleId: 'com.pju.lampuJalanOtomatis',
  );
}
