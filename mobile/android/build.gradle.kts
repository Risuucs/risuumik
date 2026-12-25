// Paksa semua plugin library memakai compileSdk 36
subprojects {
    plugins.withId("com.android.library") {
        extensions.configure<com.android.build.api.variant.LibraryAndroidComponentsExtension>("androidComponents") {
            finalizeDsl { it.compileSdk = 36 }
        }
    }
}
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    afterEvaluate {
        val lib = extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)
        if (lib != null) {
            val appExt = rootProject.project(":app").extensions
                .findByType(com.android.build.gradle.AppExtension::class.java)
            val targetSdk = appExt?.getCompileSdkVersion()
                ?.removePrefix("android-")
                ?.toIntOrNull()
                ?: 36
            val currentSdk = lib.getCompileSdkVersion()
                ?.removePrefix("android-")
                ?.toIntOrNull()
                ?: 0
            if (currentSdk < targetSdk) {
                lib.compileSdkVersion(targetSdk)
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
