import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.exposcholar_mobile"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.exposcholar_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // FFmpeg Kit requires minSdk 24 (Android 7.0)
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Configure signing
    signingConfigs {
        create("release") {
            val keystorePropertiesFile = rootProject.file("key.properties")
            if (keystorePropertiesFile.exists()) {
                val keystoreProperties = Properties().apply {
                    load(keystorePropertiesFile.inputStream())
                }
                
                val storeFileProp = keystoreProperties["storeFile"] as String?
                val storePasswordProp = keystoreProperties["storePassword"] as String?
                val keyAliasProp = keystoreProperties["keyAlias"] as String?
                val keyPasswordProp = keystoreProperties["keyPassword"] as String?
                
                if (storeFileProp != null && storePasswordProp != null && 
                    keyAliasProp != null && keyPasswordProp != null) {
                    keyAlias = keyAliasProp
                    keyPassword = keyPasswordProp
                    storeFile = file(storeFileProp)
                    storePassword = storePasswordProp
                }
            }
        }
    }

    buildTypes {
        release {
            // Use release signing if keystore is configured, otherwise fall back to debug
            val releaseSigning = signingConfigs.findByName("release")
            signingConfig = if (releaseSigning != null && 
                               releaseSigning.storeFile != null && 
                               releaseSigning.storeFile!!.exists()) {
                releaseSigning
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
