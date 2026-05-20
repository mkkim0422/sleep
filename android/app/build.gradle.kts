import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 릴리즈 서명 키 (android/key.properties — .gitignore, 절대 커밋 금지).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// 키 없이 release 서명 시 cryptic NPE 대신 명확한 메시지로 빠르게 실패.
// debug 등 비-release 태스크는 영향 없음(의도: debug 키 fallback 금지).
gradle.taskGraph.whenReady {
    val needsSigning = allTasks.any { t ->
        t.name.contains("Release") && (
            t.name.startsWith("sign") || t.name.startsWith("package") ||
            t.name.startsWith("bundle") || t.name.startsWith("assemble")
        )
    }
    if (needsSigning && !keystorePropertiesFile.exists()) {
        throw GradleException(
            "릴리즈 서명 실패: android/key.properties 없음. " +
            "`cp android/key.properties.template android/key.properties` 후 " +
            "값 입력 필요. debug 키 자동 fallback은 의도적으로 금지됨.",
        )
    }
}

android {
    namespace = "com.sphinfo.blackout_sound"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.sphinfo.blackout_sound" // Phase2 확정·유지
        // google_mobile_ads 8.x는 API 23+ 요구 → 23 하한, Flutter 요구가
        // 더 높으면 그 값을 따른다(추측 아닌 max-with-floor).
        minSdk = maxOf(23, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // versionCode/Name 단일 진실원 = pubspec.yaml (현재 1.0.0+1).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // AdMob 앱 ID 주입(코드 하드코딩 금지). 미주입 시 구글 테스트 ID.
        // 예: flutter build appbundle --release -PADMOB_APP_ID_ANDROID=ca-app-pub-...
        manifestPlaceholders["admobAppId"] =
            (project.findProperty("ADMOB_APP_ID_ANDROID") as String?)
                ?: "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        create("release") {
            // key.properties 없으면 미설정 → release 빌드는 명시적 실패
            // (debug 키 자동 fallback 금지 — 사양).
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
