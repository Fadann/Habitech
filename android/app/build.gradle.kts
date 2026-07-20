plugins {
    id("com.android.application")
    id("kotlin-android")
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.malaria2025"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973" 

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    defaultConfig {
        applicationId = "com.example.malaria2025"
        minSdk = flutter.minSdkVersion 
        targetSdk = flutter.targetSdkVersion
        val flutterVersionCode = project.findProperty("flutter.versionCode")?.toString() ?: "1"
        val flutterVersionName = project.findProperty("flutter.versionName")?.toString() ?: "1.0"
        versionCode = flutterVersionCode.toInt()
        versionName = flutterVersionName
        multiDexEnabled = true 
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}


dependencies {
    implementation("androidx.multidex:multidex:2.0.1") 
    implementation(kotlin("stdlib-jdk8")) 
}
