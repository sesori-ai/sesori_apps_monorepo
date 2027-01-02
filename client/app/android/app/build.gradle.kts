import com.android.build.api.dsl.SigningConfig
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    // START: FlutterFire Configuration (disabled for debug and profile builds -- end of file)
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
}

fun loadPropertiesOrNull(path: String): Properties? {
    val file = rootProject.file(path)
    if (!file.exists()) return null

    val props = Properties()
    file.inputStream().use { props.load(it) }
    return props
}

fun SigningConfig.applyFromPropertiesFile(propsPath: String) {
    val props = loadPropertiesOrNull(propsPath) ?: run {
        // Properties file missing — skip configuration.
        // Gradle will fail at build time if this signing config is actually used.
        logger.warn("Signing properties file '$propsPath' not found — skipping signing config setup.")
        return
    }

    val storeFilePath = props.getProperty("storeFile")
        ?: throw GradleException("Missing 'storeFile' in signing properties")

    val resolvedStoreFile = file(storeFilePath)
    if (!resolvedStoreFile.exists()) {
        throw GradleException("Key store file does not exist at path $storeFilePath")
    }

    storeFile = resolvedStoreFile
    storePassword = props.getProperty("storePassword")
        ?: throw GradleException("Missing 'storePassword' in signing properties")

    keyAlias = props.getProperty("keyAlias")
        ?: throw GradleException("Missing 'keyAlias' in signing properties")

    keyPassword = props.getProperty("keyPassword")
        ?: throw GradleException("Missing 'keyPassword' in signing properties")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21
    }
}

android {
    signingConfigs {
        create("release") {
            applyFromPropertiesFile("release.properties")
        }

        create("debugTeam") {
            applyFromPropertiesFile("debug.properties")
        }
    }
    // Print values during configuration phase
    println("Flutter Compile SDK Version: ${flutter.compileSdkVersion}")
    println("Flutter Target SDK Version: ${flutter.targetSdkVersion}")
    println("Flutter Min SDK Version: ${flutter.minSdkVersion}")
    println("Flutter NDK Version: ${flutter.ndkVersion}")
    println("Flutter Version Code: ${flutter.versionCode}")
    println("Flutter Version Name: ${flutter.versionName}")

    namespace = "com.sesori.app"
    // flutter_local_notifications 23 requires compileSdk 37; Flutter 3.50 defaults to 36.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
        // Required by flutter_local_notifications for java.time APIs on Android API < 26
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.sesori.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            resValue("string", "app_name", "Sesori")

            proguardFiles.add(getDefaultProguardFile("proguard-android-optimize.txt"))
            proguardFiles.add(file("proguard-rules.pro"))
            isMinifyEnabled = true
        }

        debug {
            signingConfig = signingConfigs.getByName("debugTeam")
            applicationIdSuffix = ".debug"
            resValue("string", "app_name", "Sesori DEBUG")

            isMinifyEnabled = false
        }

        getByName("profile") {
            signingConfig = signingConfigs.getByName("debugTeam")
            // The ".profile" application id suffix and app name are set in
            // androidComponents below: Flutter 3.50 copies this build type into
            // every plugin library project, where neither is allowed.

            proguardFiles.add(getDefaultProguardFile("proguard-android-optimize.txt"))
//            proguardFiles.add(getDefaultProguardFile("proguard-rules.pro"))
            isMinifyEnabled = false
        }
    }
}

androidComponents {
    onVariants(selector().withBuildType("profile")) { variant ->
        variant.applicationId.set(variant.applicationId.get() + ".profile")
        variant.resValues.put(
            variant.makeResValueKey("string", "app_name"),
            com.android.build.api.variant.ResValue("Sesori PROFILE"),
        )
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Required by flutter_local_notifications for java.time APIs on Android API < 26
    // Published on Google Maven: https://dl.google.com/dl/android/maven2/com/android/tools/desugar_jdk_libs/maven-metadata.xml
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")

    // https://developer.android.com/jetpack/androidx/versions/all-channel
    implementation("androidx.core:core-splashscreen:1.2.0")
    implementation("androidx.activity:activity-ktx:1.13.1")
    // The launch and normal themes extend Theme.AppCompat.DayNight
    implementation("androidx.appcompat:appcompat:1.8.0")

    // Google Play In-App Review, behind the app_review channel
    // https://developer.android.com/guide/playcore/in-app-review/kotlin-java
    implementation("com.google.android.play:review:2.0.2")

    // On-device dictation on ML Kit's advanced model, used only by AdvancedSpeechModel
    // https://developers.google.com/ml-kit/genai/speech-recognition/android
    implementation("com.google.mlkit:genai-speech-recognition:1.0.0-beta1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")

    // GroupingMessagingService extends FlutterFire's service, which ships Google's library without exposing it.
    // FlutterFire's own version of it, so the two can't drift apart.
    val firebaseVersion = rootProject.project(":firebase_core").property("FirebaseSDKVersion")
    compileOnly(platform("com.google.firebase:firebase-bom:$firebaseVersion"))
    compileOnly("com.google.firebase:firebase-messaging")
    testImplementation("junit:junit:4.13.2")
}

// Fail fast if the signing properties file for the requested build type is missing.
// Maps build type keywords (in task names) to required properties files.
val buildTypeToSigningProps = mapOf(
    "Release" to "release.properties",
    "Debug" to "debug.properties",
    "Profile" to "debug.properties",
)

gradle.taskGraph.whenReady {
    val requestedProps = buildTypeToSigningProps.filter { (buildType, _) ->
        allTasks.any { it.name.contains(buildType) }
    }.values.toSet()

    for (propsPath in requestedProps) {
        val file = rootProject.file(propsPath)
        if (!file.exists()) {
            throw GradleException(
                "Missing '$propsPath'. This file is required for the requested build."
            )
        }
    }
}

// Only profile builds are excluded from Firebase on Android.
tasks.matching { task ->
    task.name == "processProfileGoogleServices" ||
        (task.name.contains("Crashlytics") && !task.name.contains("Release"))
}.configureEach {
    enabled = false
}
