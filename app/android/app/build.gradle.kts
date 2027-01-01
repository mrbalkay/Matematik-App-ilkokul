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
    // flutter_local_notifications en az 37 ister
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Zamanlanmış bildirimler java.time kullanır; Android 7'de de çalışsın
        isCoreLibraryDesugaringEnabled = true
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}

flutter {
    source = "../.."
}
