package br.familia.app_music

import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.os.storage.StorageManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** O que só o Android sabe fazer. O outro lado está em lib/arquivos/aparelho.dart. */
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Usa a tela toda, também antes do Android 15, que já faz isso sozinho.
        window.setDecorFitsSystemWindows(false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app_music/aparelho")
            .setMethodCallHandler { pedido, resposta ->
                when (pedido.method) {
                    "temAcesso" -> resposta.success(Environment.isExternalStorageManager())
                    "pedirAcesso" -> {
                        pedirAcesso()
                        resposta.success(null)
                    }
                    "pastasDeMusica" -> resposta.success(pastasDeMusica())
                    "avisarMudanca" -> {
                        val caminhos = pedido.arguments<List<String>>().orEmpty()
                        MediaScannerConnection.scanFile(
                            applicationContext, caminhos.toTypedArray(), null, null,
                        )
                        resposta.success(null)
                    }
                    "minimizar" -> resposta.success(moveTaskToBack(true))
                    else -> resposta.notImplemented()
                }
            }
    }

    /** Abre a tela do sistema onde a pessoa permite o acesso aos arquivos. */
    private fun pedirAcesso() {
        val tela = Intent(
            Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
            Uri.parse("package:$packageName"),
        )
        try {
            startActivity(tela)
        } catch (_: ActivityNotFoundException) {
            // Alguns aparelhos só têm a lista com todos os aplicativos.
            startActivity(Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION))
        }
    }

    /** A pasta Music da memória interna e, se houver, a do cartão. */
    private fun pastasDeMusica(): List<Map<String, Any>> {
        val interna = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
        interna.mkdirs()
        val cartoes = getSystemService(StorageManager::class.java).storageVolumes
            .filter { !it.isPrimary && it.state == Environment.MEDIA_MOUNTED }
            .mapNotNull { it.directory }
            .map { File(it, Environment.DIRECTORY_MUSIC) }
            .filter { it.isDirectory }
        return listOf(mapOf("caminho" to interna.path, "cartao" to false)) +
            cartoes.map { mapOf("caminho" to it.path, "cartao" to true) }
    }
}
