import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A chave de assinatura fica fora do repositório; este arquivo diz onde.
val chave = Properties().apply {
    val arquivo = rootProject.file("key.properties")
    if (arquivo.exists()) arquivo.reader().use { load(it) }
}

android {
    namespace = "br.familia.app_music"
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
        applicationId = "br.familia.app_music"
        // Android 11: antes dele, o acesso a todos os arquivos era outro.
        minSdk = 30
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!chave.isEmpty) {
            create("familia") {
                storeFile = file(chave.getProperty("storeFile"))
                storePassword = chave.getProperty("storePassword")
                keyAlias = chave.getProperty("keyAlias")
                keyPassword = chave.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sem a chave, assina com a de desenvolvimento: serve para testar,
            // mas não atualiza o aplicativo já instalado na família.
            signingConfig = signingConfigs.findByName("familia")
                ?: signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
