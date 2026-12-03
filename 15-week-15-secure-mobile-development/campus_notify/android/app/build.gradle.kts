import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Production credentials are read only from an explicitly supplied external file.
// An invalid external configuration fails instead of falling back to debug signing.
val externalSigningPath = System.getenv("ANDROID_KEY_PROPERTIES")
val externalSigningFile = externalSigningPath?.let { path ->
    val propertiesFile = File(path)
    if (path.isBlank() || !propertiesFile.isAbsolute || !propertiesFile.isFile) {
        throw GradleException("ANDROID_KEY_PROPERTIES must reference an existing absolute properties file.")
    }
    propertiesFile
}
val releaseSigningProperties = Properties().apply {
    externalSigningFile?.inputStream()?.use { load(it) }
}
fun requiredSigningProperty(name: String): String =
    releaseSigningProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("Required external signing property is missing: $name")

android {
    namespace = "com.example.campus_notify"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.campus_notify"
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

    signingConfigs {
        if (externalSigningFile != null) {
            create("externalRelease") {
                keyAlias = requiredSigningProperty("keyAlias")
                keyPassword = requiredSigningProperty("keyPassword")
                storePassword = requiredSigningProperty("storePassword")
                val configuredStore = File(requiredSigningProperty("storeFile"))
                val resolvedStore = if (configuredStore.isAbsolute) configuredStore
                    else File(externalSigningFile.parentFile, configuredStore.path)
                if (!resolvedStore.isFile) {
                    throw GradleException("The external release keystore is unavailable.")
                }
                storeFile = resolvedStore
            }
        }
    }

    buildTypes {
        release {
            // Default builds are internal candidates, never production releases.
            signingConfig = signingConfigs.getByName(
                if (externalSigningFile != null) "externalRelease" else "debug"
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
