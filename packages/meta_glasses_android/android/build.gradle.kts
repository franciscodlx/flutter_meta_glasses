group = "dev.franciscodlx.meta_glasses_android"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "dev.franciscodlx.meta_glasses_android"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        // Simulated glasses: MockDeviceKit in debug, a stub that throws MOCK_UNAVAILABLE otherwise.
        getByName("debug") {
            java.srcDirs("src/debug/kotlin")
        }
        getByName("release") {
            java.srcDirs("src/release/kotlin")
        }
        maybeCreate("profile").apply {
            java.srcDirs("src/profile/kotlin")
        }
    }

    defaultConfig {
        // Meta Wearables DAT for Android requires API 31.
        minSdk = 31
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

val mwdat = "1.1.1"

dependencies {
    implementation("com.meta.wearable:mwdat-core:$mwdat")
    implementation("com.meta.wearable:mwdat-camera:$mwdat")
    // Simulated glasses: debug builds only (see src/debug and src/release MockSupportImpl).
    debugImplementation("com.meta.wearable:mwdat-mockdevice:$mwdat")
    implementation("androidx.activity:activity-ktx:1.10.1")
    implementation("androidx.exifinterface:exifinterface:1.4.2")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
}
