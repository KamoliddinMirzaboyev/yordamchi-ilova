plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "uz.yordamchi.yordamchi"
    compileSdk = 37 // permission_handler_android requires 37+
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true // BuildConfig.FLAVOR tells the app which feature set it has
    }

    // "play": only what Google Play allows (no SEND_SMS, no device admin, no battery-exemption permission).
    // "full": the same app plus automatic SMS sending and "lock the phone", for direct installation.
    flavorDimensions += "dist"
    productFlavors {
        create("full") { dimension = "dist" }
        create("play") { dimension = "dist" }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "uz.yordamchi.yordamchi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26 // Android 8.0, per project spec
        targetSdk = flutter.targetSdkVersion
        // libtinyasr.so is built for these ABIs only (scripts/build_native.sh).
        ndk {
            abiFilters += listOf("arm64-v8a", "x86_64")
        }
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
