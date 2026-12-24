import java.util.Properties

plugins { id("com.android.application") version "8.13.2" }

// The game is one HTML file. It is copied into the app at build time, so there is a single source.
val game = rootProject.file("../concept/drill.html")
val gameVer = Regex("const VER='([\\d.]+)'").find(game.readText())!!.groupValues[1]

// Signing keys live outside the project. Without them only debug builds work.
val keyDir = File(System.getProperty("user.home"), ".underfall-keys")
val ks = Properties().apply { File(keyDir, "keystore.properties").takeIf { it.exists() }?.inputStream()?.use { load(it) } }
val updateKey = File(keyDir, "update-public.b64").takeIf { it.exists() }?.readText()?.trim() ?: ""

// Windows limits path length, so builds can be sent to a short folder
System.getenv("UNDERFALL_BUILD")?.let { layout.buildDirectory.set(File(it)) }

abstract class CopyGame : DefaultTask() {
    @get:InputFile abstract val src: RegularFileProperty
    @get:OutputDirectory abstract val out: DirectoryProperty
    @TaskAction fun run() { src.get().asFile.copyTo(out.file("game.html").get().asFile, true) }
}
val copyGame = tasks.register<CopyGame>("copyGame") { src.set(game) }

android {
    namespace = "app.underfall.game"
    compileSdk = 36
    defaultConfig {
        applicationId = "app.underfall.game"
        minSdk = 29
        targetSdk = 36
        versionCode = (System.getenv("APP_CODE") ?: "6").toInt()
        versionName = System.getenv("APP_NAME") ?: "1.5"
        buildConfigField("String", "GAME_VER", "\"$gameVer\"")
        buildConfigField("String", "UPDATE_KEY", "\"$updateKey\"")
    }
    buildFeatures { buildConfig = true }
    signingConfigs {
        if (ks.containsKey("storePassword")) create("release") {
            storeFile = File(keyDir, "release.jks")
            storePassword = ks.getProperty("storePassword")
            keyAlias = "underfall"
            keyPassword = ks.getProperty("storePassword")
        }
    }
    buildTypes {
        debug {
            applicationIdSuffix = ".debug"
            buildConfigField("String", "UPDATE_URL", "\"http://127.0.0.1:8792/\"") // this PC, through: adb reverse tcp:8792 tcp:8792
            buildConfigField("String", "UPDATE_LIVE", "\"http://127.0.0.1:8792/live/latest.json\"")
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "keep.pro")
            signingConfig = signingConfigs.findByName("release")
            buildConfigField("String", "UPDATE_URL", "\"${project.property("updateUrl")}\"")
            buildConfigField("String", "UPDATE_LIVE", "\"${project.property("updateLive")}\"")
        }
    }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
androidComponents { onVariants { it.sources.assets?.addGeneratedSourceDirectory(copyGame, CopyGame::out) } }
