import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // com.google.gms.google-services TIDAK dideklarasikan di sini: versinya
    // sudah ditetapkan di android/settings.gradle.kts (4.4.4) dan plugin
    // di-apply kondisional di bawah. Menambahkan version di sini akan
    // membuat build gagal ("plugin request must not include a version").
}

// Firebase Cloud Messaging (push notifikasi ke notif bar HP).
// Diterapkan kondisional: build tetap jalan walau google-services.json
// belum diisi (mis. build CI tanpa kredensial Firebase).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Signing release dibaca dari android/key.properties (tidak di-commit; lihat
// android/key.properties.example). Kalau file itu belum ada, release build
// tetap jalan memakai debug signing untuk uji coba, TAPI APK hasilnya tidak
// boleh diunggah ke Play Store.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.bumdesma.absensi_bumdesma"
    // Android SDK di mesin ini hanya punya platform android-37.0.
    compileSdk = 37
    // NDK yang terpasang di mesin ini (Flutter 3.50.0 default-nya
    // 28.2.13676358, yang tidak terpasang dan akan memicu unduhan besar).
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Wajib untuk flutter_local_notifications (push notifikasi).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.bumdesma.absensi_bumdesma"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                // storeFile relatif terhadap android/app (mis. upload-keystore.jks)
                // atau path absolut.
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseKeystore) {
                    signingConfigs.getByName("release")
                } else {
                    println(
                        "PERINGATAN: android/key.properties tidak ditemukan. " +
                            "Build release memakai debug signing dan tidak siap dirilis. " +
                            "Lihat android/key.properties.example.",
                    )
                    signingConfigs.getByName("debug")
                }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Pasangan isCoreLibraryDesugaringEnabled di atas.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // firebase-bom / firebase-analytics TIDAK perlu ditambah manual:
    // plugin FlutterFire (firebase_core, firebase_messaging) sudah membawa
    // native Firebase SDK-nya sendiri dengan versi yang cocok.
}
