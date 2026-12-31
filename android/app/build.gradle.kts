import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.tashil.gift"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.tashil.gift"
        minSdk = maxOf(23, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // TAG-238: always build with --flavor. dev needs --dart-define=APP_ENV=dev
    // too; the app refuses to start if the two do not match
    // (lib/core/config/firebase_env_options.dart).
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationId = "com.tashil.gift.dev"
            manifestPlaceholders["appLabel"] = "Tashil Gift"
            // TAG-244: src/dev/AndroidManifest.xml
            manifestPlaceholders["appLinkHost"] = "tashil-gift-dev.web.app"
        }
        create("prod") {
            dimension = "env"
            applicationId = "com.tashil.gift"
            manifestPlaceholders["appLabel"] = "Tashil Gift"
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            // TAG-399: Google Play asks for shrunk, obfuscated code from
            // 15/2/2027. Flutter's Gradle plugin adds proguard-android-optimize.txt
            // and its own rules, and reads proguard-rules.pro here if one exists.
            // R8 runs in release only: a profile build does not prove a change.
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
}

flutter {
    source = "../.."
}

// TAG-246: a flavor built with the other APP_ENV stops here, not on the phone.
// The app itself checks too (lib/core/config/firebase_env_options.dart). The
// local emulator mode has no environment.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?).orEmpty()
        .split(",")
        .filter { it.isNotEmpty() }
        .map { String(Base64.getDecoder().decode(it)) }
        .associate { it.substringBefore("=") to it.substringAfter("=", "") }

gradle.taskGraph.whenReady {
    val built = allTasks.filter { it.project == project }.mapNotNull {
        Regex("^(?:assemble|bundle)(Dev|Prod)(Debug|Profile|Release)$").find(it.name)
    }.map { it.groupValues[1].lowercase() to it.groupValues[2] }.toSet()
    if (dartDefines["FIREBASE_EMULATOR"] == "true") {
        // The local emulators speak plain http, which only debug builds allow.
        if (built.any { it.second != "Debug" }) {
            throw GradleException("FIREBASE_EMULATOR=true needs a debug build: use --debug.")
        }
        return@whenReady
    }
    val appEnv = dartDefines["APP_ENV"] ?: "prod"
    for ((flavor, _) in built) {
        if (flavor != appEnv) {
            throw GradleException(
                "Flavor '$flavor' was built with APP_ENV=$appEnv. " +
                    "Use --flavor dev --dart-define=APP_ENV=dev, or --flavor prod alone.",
            )
        }
    }
}
