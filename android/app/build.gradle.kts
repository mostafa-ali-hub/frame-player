plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // PLACEHOLDER package name (brief section 12): the final package name
    // must be unique for the Play Store. Change it in three places:
    //  - here (namespace + applicationId)
    //  - android/app/src/main/kotlin/com/frame/player/*.kt (package line)
    //  - the Kotlin source directory name itself
    // See README-DEVELOPER.md ("How to change the package name").
    namespace = "com.frame.player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.frame.player"
        // Minimum Android 8.0 (API 26) per the brief.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // arm64 only: the APK must stay under the 35 MB ceiling, and the
        // FFmpeg decoder ships a .so for every ABI.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    packaging {
        jniLibs {
            // Only the arm64 slice ships. The FFmpeg decoder AAR carries a .so
            // for every ABI; the others would cost ~3.3 MB of the 35 MB ceiling.
            excludes += listOf("lib/armeabi-v7a/**", "lib/x86_64/**")
        }
    }

    buildTypes {
        release {
            // R8 shrinking is off: the shrinker runs out of Metaspace on this
            // build box, and an unshrunk release APK is still a valid signed APK.
            isMinifyEnabled = false
            isShrinkResources = false
            
            // Signing is configured OUTSIDE source control:
            // create android/key.properties (see README-DEVELOPER.md) with
            // storeFile / storePassword / keyAlias / keyPassword, then
            // uncomment the signingConfig below. Until then the debug
            // key signs release builds so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Media3 1.11.2 (latest stable, verified 2026-12-21 on
    // developer.android.com/jetpack/androidx/releases/media3).
    // No other native media libraries: no FFmpeg yet (evaluated
    // separately, per the brief).
    val media3Version = "1.11.2"
    implementation("androidx.media3:media3-exoplayer:$media3Version")
    implementation("androidx.media3:media3-session:$media3Version")
    implementation("androidx.media3:media3-common:$media3Version")
    implementation("androidx.media3:media3-ui:$media3Version")
    // FFmpeg audio decoders (AC-3, E-AC-3, DTS, TrueHD, MLP...). Google does not
    // publish the media3 FFmpeg extension as a binary; this is a third-party
    // build of it. It adds AUDIO decoding only, never video codecs.
    implementation("io.put:media3-ffmpeg-decoder:1.11.1+1")
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.documentfile:documentfile:1.0.1")
    // Coroutines for Pigeon suspend APIs (PlayerEventsApi, async SAF).
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")
}

flutter {
    source = "../.."
}
