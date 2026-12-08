pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"

    // https://developer.android.com/studio/releases/gradle-plugin#updating-gradle
    // AGP (gradle plugin)
    id("com.android.application") version "9.5.3" apply false

    // START: FlutterFire Configuration
    // https://mvnrepository.com/artifact/com.google.gms/google-services
    id("com.google.gms.google-services") version ("4.6.0") apply false
    // https://mvnrepository.com/artifact/com.google.firebase/firebase-crashlytics-gradle
    id("com.google.firebase.crashlytics") version ("3.0.8") apply false
    // END: FlutterFire Configuration

    // Kotlin Version: never applied (AGP built-in Kotlin, see gradle.properties);
    // declaring it pins the KGP version AGP compiles with.
    // https://plugins.gradle.org/plugin/org.jetbrains.kotlin.android
    id("org.jetbrains.kotlin.android") version "2.5.0" apply false
}

include(":app")
