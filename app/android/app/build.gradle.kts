import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyProps = Properties().apply {
    // Upload key: kept outside the repository (~/yordamchi-keys), path in YORDAMCHI_KEYS or default.
    val f = file(System.getenv("YORDAMCHI_KEYS") ?: (System.getProperty("user.home") + "/yordamchi-keys/key.properties"))
    if (f.exists()) f.inputStream().use { load(it) }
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

    // The speech recognizer (libtinyasr.so) exists only for 64-bit phones. Without this, plugins
    // still ship 32-bit libraries, Play offers the app to 32-bit phones, and recognition fails there.
    packaging {
        jniLibs {
            excludes += listOf("lib/armeabi-v7a/**", "lib/armeabi/**", "lib/x86/**")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "uz.koma.asist"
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

    signingConfigs {
        create("upload") {
            if (keyProps.containsKey("storeFile")) {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyProps.containsKey("storeFile")) {
                signingConfigs.getByName("upload")
            } else {
                signingConfigs.getByName("debug") // no key on this machine: still buildable
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
