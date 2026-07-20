// File: android/build.gradle.kts

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Plugin utama Gradle
        classpath("com.android.tools.build:gradle:8.5.2")

        // Plugin Kotlin
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.0")

        // 🔥 Plugin Google Services (WAJIB untuk Firebase)
        classpath("com.google.gms:google-services:4.4.2")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Pastikan direktori build tidak bentrok
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// Task bersih proyek
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
