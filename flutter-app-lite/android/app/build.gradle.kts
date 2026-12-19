plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigning = listOf(
    "LOKAL_RELEASE_STORE_FILE",
    "LOKAL_RELEASE_STORE_PASSWORD",
    "LOKAL_RELEASE_KEY_ALIAS",
    "LOKAL_RELEASE_KEY_PASSWORD",
).associateWith { System.getenv(it) }
val hasReleaseSigning = releaseSigning.values.all { !it.isNullOrBlank() }
if (releaseSigning.values.any { it != null } && !hasReleaseSigning) {
    throw GradleException("Set all LOKAL_RELEASE_* environment variables to sign release builds.")
}

android {
    namespace = "app.lokal.lokal"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.lokal.lokal.lite"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (hasReleaseSigning) {
        signingConfigs {
            create("release") {
                storeFile = file(requireNotNull(releaseSigning["LOKAL_RELEASE_STORE_FILE"]))
                storePassword = requireNotNull(releaseSigning["LOKAL_RELEASE_STORE_PASSWORD"])
                keyAlias = requireNotNull(releaseSigning["LOKAL_RELEASE_KEY_ALIAS"])
                keyPassword = requireNotNull(releaseSigning["LOKAL_RELEASE_KEY_PASSWORD"])
            }
        }
    }

    buildTypes {
        getByName("release") {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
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
