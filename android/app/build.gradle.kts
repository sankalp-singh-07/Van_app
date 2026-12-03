import java.util.Properties

plugins {
    id("com.android.application")
    // P19. The Glance app widget is Compose UI, running in the launcher's
    // process rather than ours. Nothing else in this app uses Compose.
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is read from android/key.properties, which is gitignored and
// absent on a fresh clone. A prod release without it fails loudly in the
// taskGraph guard below rather than shipping an APK signed with a key everyone
// has; dev/staging releases keep the debug fallback so local checks still run.
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasReleaseKeystore = keystoreProperties.getProperty("storeFile") != null

// The application id, in one place.
//
// **This value can never change after the first store upload.** An
// `applicationId` and an iOS bundle identifier are the primary key of a store
// listing; changing either means a new listing with zero installs and zero
// reviews. It is read from a property so that settling the real name is a
// one-line edit here (or `-PappId=...` on the command line) rather than a
// find-and-replace across Gradle, the manifest, the pbxproj and the App Group.
//
// Settled: `com.vantera.app` (reverse-DNS for `app.vantera.com`), with the
// `.dev` / `.staging` suffixes per flavor below. The iOS
// `PRODUCT_BUNDLE_IDENTIFIER` carries the same value per flavor.
//
// See lib/app/brand.dart for the Dart half and the pre-upload checklist.
val appId = (project.findProperty("appId") as String?) ?: "com.vantera.app"

android {
    // Literal, not `appId`: `flutter run` finds the package id by regexing
    // this file for a quoted string, so a variable reads as null and the run
    // fails with "package identifier or launch activity not found".
    namespace = "com.vantera.app"
    // flutter_secure_storage requires 37; AGP only warns about being ahead.
    // API 37 is published as `android-37.0`, not `android-37`, so the minor
    // level has to be explicit or AGP looks for a platform that cannot exist.
    compileSdk {
        version = release(37) {
            minorApiLevel = 0
        }
    }
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs it (java.time on minSdk < 26).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = appId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // AGP 9 disables generated resource values by default; the per-flavor
    // app_name below is a resValue, so the feature has to be turned back on.
    buildFeatures {
        resValues = true
        compose = true
        // The Glance widget builds its deep links from the per-flavor scheme,
        // and a widget is not a manifest — it needs the value in Kotlin.
        buildConfig = true
    }

    flavorDimensions += "env"

    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            // Each flavor owns its own URL scheme so dev/staging installs
            // don't fight prod for `vantera://` links on the same device.
            manifestPlaceholders["deepLinkScheme"] = "vanteradev"
            buildConfigField("String", "DEEP_LINK_SCHEME", "\"vanteradev\"")
            resValue("string", "app_name", "Vantera Dev")
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".staging"
            // Each flavor owns its own URL scheme so dev/staging installs
            // don't fight prod for `vantera://` links on the same device.
            manifestPlaceholders["deepLinkScheme"] = "vanterastaging"
            buildConfigField("String", "DEEP_LINK_SCHEME", "\"vanterastaging\"")
            resValue("string", "app_name", "Vantera Staging")
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["deepLinkScheme"] = "vantera"
            buildConfigField("String", "DEEP_LINK_SCHEME", "\"vantera\"")
            resValue("string", "app_name", "Vantera")
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// A prod release signed with the debug key installs, launches and then cannot
// update real installs — so it fails here, at build time, instead. dev and
// staging releases keep the debug fallback above, and every debug build is
// untouched: only a prodRelease task without a valid keystore throws.
gradle.taskGraph.whenReady {
    val wantsProdRelease = allTasks.any { t ->
        (t.name.startsWith("assemble") || t.name.startsWith("bundle") ||
            t.name.startsWith("package")) &&
            t.name.contains("Prod") && t.name.endsWith("Release")
    }
    if (wantsProdRelease && !hasReleaseKeystore) {
        throw GradleException(
            "prodRelease requested without android/key.properties: " +
                "create it (storeFile/storePassword/keyAlias/keyPassword) — " +
                "see docs/qa/release-checklist.md. " +
                "Refusing to ship a prod release signed with the debug key."
        )
    }
    if (wantsProdRelease && hasReleaseKeystore) {
        val store = rootProject.file(keystoreProperties.getProperty("storeFile"))
        if (!store.exists()) {
            throw GradleException(
                "prodRelease requested but key.properties storeFile does not exist: " +
                    store + " — fix the path, then rebuild."
            )
        }
        // Existence is not validity: the well-known debug keystore (every
        // `debug.keystore`, and anything under the default `~/.android`
        // location) must never sign a prod release, whatever it is named.
        if (store.name == "debug.keystore" || store.absolutePath.contains(".android")) {
            throw GradleException(
                "prodRelease requested with the debug keystore: " +
                    store + " — point key.properties at the production keystore."
            )
        }
    }
}

// P19. Glance only — no Compose anywhere in the app itself, which still renders
// through Flutter. The BOM keeps the runtime and the material bindings on
// versions that agree with each other.
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    implementation(platform("androidx.compose:compose-bom:2025.09.00"))
    implementation("androidx.glance:glance-appwidget:1.1.1")
    implementation("androidx.glance:glance-material3:1.1.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
