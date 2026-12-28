@file:Suppress("DEPRECATION")

import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseSigning = if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
    val storeFileProp = keystoreProperties.getProperty("storeFile")
    val storePasswordProp = keystoreProperties.getProperty("storePassword")
    val keyAliasProp = keystoreProperties.getProperty("keyAlias")
    val keyPasswordProp = keystoreProperties.getProperty("keyPassword")

    if (!storeFileProp.isNullOrBlank() &&
        !storePasswordProp.isNullOrBlank() &&
        !keyAliasProp.isNullOrBlank() &&
        !keyPasswordProp.isNullOrBlank()
    ) {
        val keystoreFile = rootProject.file(storeFileProp)
        if (keystoreFile.exists()) {
            true
        } else {
            logger.warn("WARNING: Keystore file '${keystoreFile.absolutePath}' specified in android/key.properties does not exist.")
            false
        }
    } else {
        false
    }
} else {
    false
}

android {
    namespace = "com.app.threado"
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties["storePassword"] as String?
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }

    defaultConfig {
        applicationId = "com.app.threado"
        minSdk = flutter.minSdkVersion
        targetSdk = 37
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

// Fail release build execution gracefully if release signing is not configured or keystore is missing
gradle.taskGraph.whenReady {
    val hasReleaseTask = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = true)
    }
    if (hasReleaseTask && !hasReleaseSigning) {
        val keystorePath = keystoreProperties.getProperty("storeFile")
        val errorMsg =
            if (keystorePropertiesFile.exists() && !keystorePath.isNullOrBlank() && !rootProject.file(
                    keystorePath
                ).exists()
            ) {
                "Specified keystore file '${rootProject.file(keystorePath).absolutePath}' does not exist!"
            } else {
                "Missing or incomplete android/key.properties configuration!"
            }
        throw GradleException(
            "\n=========================================================================\n" +
                    "RELEASE BUILD ERROR: $errorMsg\n" +
                    "-------------------------------------------------------------------------\n" +
                    "To build a release APK or App Bundle, you must provide a valid release keystore and android/key.properties.\n" +
                    "\n" +
                    "1. Copy 'android/key.properties.example' to 'android/key.properties'.\n" +
                    "2. Ensure your .jks keystore file exists at the path specified in storeFile.\n" +
                    "3. Fill in the required properties in android/key.properties:\n" +
                    "   - storePassword=<your-keystore-password>\n" +
                    "   - keyPassword=<your-key-password>\n" +
                    "   - keyAlias=<your-key-alias>\n" +
                    "   - storeFile=<path-to-upload-keystore.jks>\n" +
                    "\n" +
                    "For instructions on generating a release keystore, see android/key.properties.example.\n" +
                    "=========================================================================\n"
        )
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
