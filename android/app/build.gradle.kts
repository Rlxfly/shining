plugins {
    id("com.android.application")
    id("kotlin-android")
    // Flutter Gradle Plugin harus diterapkan setelah Android & Kotlin Gradle plugin
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.lampujalan.lampu_jalan_otomatis"
    // compileSdk 35 dibutuhkan oleh flutter_local_notifications & permission_handler terbaru
    compileSdk = 35
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Wajib diaktifkan untuk flutter_local_notifications (java.time API pada Android lama)
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.lampujalan.lampu_jalan_otomatis"
        // minSdk minimal 23 agar semua plugin (Bluetooth Classic, SQLite, Notifikasi) berjalan stabil
        minSdk = 23
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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
    // Pustaka desugaring untuk flutter_local_notifications
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
