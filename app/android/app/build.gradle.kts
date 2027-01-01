import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter eklentisi Android ve Kotlin eklentilerinden sonra gelmelidir.
    id("dev.flutter.flutter-gradle-plugin")
}

// Mağaza imzası: android/key.properties varsa kullanılır (depoya konmaz).
val imza = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "net.balkay.matematik"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "net.balkay.matematik"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (imza.containsKey("storeFile")) {
            create("release") {
                storeFile = file(imza.getProperty("storeFile"))
                storePassword = imza.getProperty("storePassword")
                keyAlias = imza.getProperty("keyAlias")
                keyPassword = imza.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Anahtar yoksa deneme (debug) anahtarıyla imzalanır: telefona kurulur, mağazaya yüklenemez.
            signingConfig = signingConfigs.getByName(if (imza.containsKey("storeFile")) "release" else "debug")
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
