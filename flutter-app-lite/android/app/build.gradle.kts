import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val localSigningProperties = Properties().apply {
    val propertiesFile = rootProject.file("key.properties")
    if (propertiesFile.isFile) {
        propertiesFile.inputStream().use { load(it) }
    }
}
fun signingValue(environmentName: String, propertyName: String): String? =
    System.getenv(environmentName)?.takeIf { it.isNotBlank() }
        ?: localSigningProperties.getProperty(propertyName)?.takeIf { it.isNotBlank() }
val releaseSigning = mapOf(
    "storeFile" to signingValue("LOKAL_RELEASE_STORE_FILE", "storeFile"),
    "storePassword" to signingValue("LOKAL_RELEASE_STORE_PASSWORD", "storePassword"),
    "keyAlias" to signingValue("LOKAL_RELEASE_KEY_ALIAS", "keyAlias"),
    "keyPassword" to signingValue("LOKAL_RELEASE_KEY_PASSWORD", "keyPassword"),
)
val hasReleaseSigning = releaseSigning.values.all { !it.isNullOrBlank() }
if (releaseSigning.values.any { it != null } && !hasReleaseSigning) {
    throw GradleException("Configure all release signing values in key.properties or LOKAL_RELEASE_* environment variables.")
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
        applicationId = "io.github.agnelfranciso.lokal.lite"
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
                storeFile = file(requireNotNull(releaseSigning["storeFile"]))
                storePassword = requireNotNull(releaseSigning["storePassword"])
                keyAlias = requireNotNull(releaseSigning["keyAlias"])
                keyPassword = requireNotNull(releaseSigning["keyPassword"])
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

    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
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
