import groovy.json.JsonOutput
import groovy.json.JsonSlurper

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

// `google-services.json` is generated from the gitignored root secrets.json so
// the real Firebase credentials are kept in one place. The generated file is
// gitignored as well.
val appId = "com.example.whispr"
val repoRoot = rootProject.projectDir.parentFile
val secretsFile = repoRoot.resolve("secrets.json")
val googleServicesFile = layout.projectDirectory.file("google-services.json").asFile

val generateGoogleServices by tasks.registering {
    description = "Generates google-services.json from the repository-root secrets.json."
    group = "build"
    inputs.file(secretsFile).optional()
    outputs.file(googleServicesFile)

    doLast {
        if (!secretsFile.isFile) {
            throw GradleException(
                "Missing ${secretsFile.path}. Copy secrets.example.json to " +
                    "secrets.json and fill in the FIREBASE object.",
            )
        }

        val parsed = JsonSlurper().parse(secretsFile) as? Map<*, *>
            ?: throw GradleException("${secretsFile.path} must contain a JSON object.")
        val firebase = parsed["FIREBASE"] as? Map<*, *>
            ?: throw GradleException("${secretsFile.path} is missing the FIREBASE object.")
        val android = firebase["ANDROID"] as? Map<*, *>
            ?: throw GradleException("${secretsFile.path} is missing FIREBASE.ANDROID.")

        fun requiredString(values: Map<*, *>, key: String, path: String): String {
            val value = values[key] as? String
            if (value.isNullOrBlank()) {
                throw GradleException("${secretsFile.path} is missing $path.")
            }
            return value
        }

        val projectInfo = linkedMapOf<String, Any?>(
            "project_number" to requiredString(
                firebase,
                "MESSAGING_SENDER_ID",
                "FIREBASE.MESSAGING_SENDER_ID",
            ),
            "project_id" to requiredString(firebase, "PROJECT_ID", "FIREBASE.PROJECT_ID"),
            "storage_bucket" to requiredString(
                firebase,
                "STORAGE_BUCKET",
                "FIREBASE.STORAGE_BUCKET",
            ),
        )
        val client = linkedMapOf<String, Any?>(
            "client_info" to linkedMapOf<String, Any?>(
                "mobilesdk_app_id" to requiredString(
                    android,
                    "APP_ID",
                    "FIREBASE.ANDROID.APP_ID",
                ),
                "android_client_info" to linkedMapOf<String, Any?>(
                    "package_name" to appId,
                ),
            ),
            "oauth_client" to emptyList<Any?>(),
            "api_key" to listOf(
                linkedMapOf<String, Any?>(
                    "current_key" to requiredString(
                        android,
                        "API_KEY",
                        "FIREBASE.ANDROID.API_KEY",
                    ),
                ),
            ),
            "services" to linkedMapOf<String, Any?>(
                "appinvite_service" to linkedMapOf<String, Any?>(
                    "other_platform_oauth_client" to emptyList<Any?>(),
                ),
            ),
        )
        val payload = linkedMapOf<String, Any?>(
            "project_info" to projectInfo,
            "client" to listOf(client),
            "configuration_version" to "1",
        )

        googleServicesFile.parentFile.mkdirs()
        googleServicesFile.writeText(JsonOutput.prettyPrint(JsonOutput.toJson(payload)))
    }
}

tasks.matching { it.name.startsWith("process") && it.name.endsWith("GoogleServices") }
    .configureEach {
        dependsOn(generateGoogleServices)
    }

android {
    namespace = "com.example.whispr"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true

    }

    kotlin {
        compilerOptions {
            jvmTarget.set(
                org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
            )
        }
    }

    defaultConfig {
        applicationId = appId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")

            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
