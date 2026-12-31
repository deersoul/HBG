import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

if (file("google-services.json").isFile) {
    apply(plugin = "com.google.gms.google-services")
}

dependencies {
    implementation("com.google.firebase:firebase-messaging:26.0.3")
}

val signingInfo = rootProject.file("signing/keystore-info.txt")
val upload = Properties().apply {
    if (signingInfo.isFile) {
        signingInfo.reader(Charsets.UTF_8).use { load(it) }
    }
}

android {
    namespace = "com.deershop.hbg"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.deershop.hbg"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            storeType = "JKS"
            storeFile = signingInfo.parentFile.resolve(upload.getProperty("storeFile", "hbg-upload.jks"))
            storePassword = upload.getProperty("storePassword")
            keyAlias = upload.getProperty("keyAlias")
            keyPassword = upload.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("upload")
        }
    }
}

// Keep debug builds usable on a fresh checkout. Never ship an unsigned release.
if (listOf("storeFile", "storePassword", "keyAlias", "keyPassword").any {
        upload.getProperty(it).isNullOrBlank()
    }) {
    tasks.matching { it.name == "preReleaseBuild" }.configureEach {
        doFirst { error("Restore android/signing/keystore-info.txt and the upload JKS before building a release.") }
    }
}

flutter {
    source = "../.."
}

