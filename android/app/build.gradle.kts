plugins {
    id("com.android.application")
    id("kotlin-android")
    // Plugin Flutter harus diterapkan setelah plugin Android dan Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
    // Aktifkan baris di bawah setelah menjalankan `flutterfire configure`:
    // id("com.google.gms.google-services")
}

android {
    namespace = "com.pju.lampu_jalan_otomatis"
    compileSdk = 35
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Diperlukan oleh flutter_local_notifications untuk notifikasi terjadwal
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.pju.lampu_jalan_otomatis"
        minSdk = 23
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
