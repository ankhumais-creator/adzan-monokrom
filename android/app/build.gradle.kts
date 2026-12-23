import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("org.jlleitschuh.gradle.ktlint")
    id("io.gitlab.arturbosch.detekt")
}

// Kunci rilis: android/key.properties (tidak ikut git). Tanpa berkas itu, rilis memakai kunci debug.
val kunci =
    Properties().apply {
        val berkas = rootProject.file("key.properties")
        if (berkas.exists()) berkas.inputStream().use { load(it) }
    }

android {
    namespace = "com.example.adzan_monokrom"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Enable core library desugaring for Java 8+ APIs (required by flutter_local_notifications)
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "id.adzan.monokrom"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Enable multidex for large app
        multiDexEnabled = true
    }

    signingConfigs {
        if (kunci.containsKey("storeFile")) {
            create("release") {
                storeFile = file(kunci.getProperty("storeFile"))
                storePassword = kunci.getProperty("storePassword")
                keyAlias = kunci.getProperty("keyAlias")
                keyPassword = kunci.getProperty("keyPassword")
            }
        }
    }

    // Pustaka dikompres di dalam APK: unduhannya lebih kecil 8 MB.
    packaging {
        jniLibs.useLegacyPackaging = true
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // Coroutines untuk AdzanService playback monitor
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3")

    // AndroidX Core KTX untuk SharedPreferences.edit extension
    implementation("androidx.core:core-ktx:1.12.0")

    // Testing
    testImplementation("io.mockk:mockk:1.13.9")
    testImplementation("junit:junit:4.13.2")
    androidTestImplementation("io.mockk:mockk-android:1.13.9")

    // Debugging
    debugImplementation("com.squareup.leakcanary:leakcanary-android:2.12")
}
