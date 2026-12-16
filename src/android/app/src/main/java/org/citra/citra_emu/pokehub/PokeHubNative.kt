package org.citra.citra_emu.pokehub

import android.content.Context
import android.util.Log
import java.io.IOException
import kotlin.concurrent.thread

/**
 * PokéHub 3DS: Zugang zu nuzlocke-core (C++, src/pokehub3ds/android/PokeHubJNI.cpp).
 * Die native Bibliothek libcitra-android.so wird vorher von NativeLibrary geladen.
 */
object PokeHubNative {
    private const val TAG = "PokeHub"
    private const val DATA_FILE = "oras-original.json"

    /**
     * Einmal beim App-Start: liest im Hintergrund die ORAS-Spieldaten aus den Assets und übergibt sie
     * zusammen mit filesDir (Log, Runs, Duo-Speicher) an den Kern.
     */
    fun start(context: Context) {
        val appContext = context.applicationContext
        thread(name = "PokeHub-Setup") {
            try {
                val bytes = appContext.assets.open(DATA_FILE).use { it.readBytes() }
                addDataFile(DATA_FILE.toByteArray(Charsets.UTF_8), bytes)
            } catch (e: IOException) {
                Log.e(TAG, "Spieldaten nicht lesbar ($DATA_FILE)", e)
            }
            setup(appContext.filesDir.absolutePath)
        }
    }

    /** Steigt, wenn sich die Daten der Seiten ändern (z. B. nach Abschluss von setup). */
    external fun dataRevision(): Long

    fun setDataSource(fromRom: Boolean) = setDataSourceNative(fromRom)

    /** Steigt bei jedem neuen Live-Stand – billig, zum Pollen. */
    external fun liveRevision(): Long

    /** Live-Stand als JSON (views::live + game, data, features). */
    fun liveJson(): String = String(liveJsonBytes(), Charsets.UTF_8)

    /** Eine Box des Live-Stands (views::box): 30 Einträge, Pokémon oder null. Ohne Stand → [] */
    fun boxJson(box: Int): String = String(boxJsonBytes(box), Charsets.UTF_8)

    /** Steigt bei jedem neuen Run-Stand (Ereignis, Tod zurückgenommen). */
    external fun runRevision(): Long

    /** Run: { summary: { dead, cap }, page: {} }. */
    fun runJson(): String = String(runJsonBytes(), Charsets.UTF_8)

    /** Protokoll für „Verlauf“ (älteste zuerst). */
    fun runLogJson(): String = String(runLogJsonBytes(), Charsets.UTF_8)

    /** Steigt bei Beginn und Ende eines Kampfs – auch bei geschlossenem PokéHub pollbar. */
    external fun battleRevision(): Long

    /** Seite „Begegnungen“ (Erstbegegnung je Ort, gesperrte Arten, Urteil über den laufenden Wildkampf). */
    fun routesJson(): String = String(routesJsonBytes(), Charsets.UTF_8)

    /** Tod von Hand zurücknehmen ([key] = PID-TID-SID). */
    fun reviveMon(key: String) = reviveMonBytes(key.toByteArray(Charsets.UTF_8))

    /** Von Hand als tot markieren ([key] = PID-TID-SID). */
    fun markDead(key: String) = markDeadBytes(key.toByteArray(Charsets.UTF_8))

    /** Nachschlage-Ansicht aus dem Kern (z. B. "types"). */
    fun viewJson(name: String, argsJson: String = "{}"): String =
        String(viewJsonBytes(name.toByteArray(Charsets.UTF_8), argsJson.toByteArray(Charsets.UTF_8)), Charsets.UTF_8)

    private external fun addDataFile(name: ByteArray, json: ByteArray)
    private external fun setup(filesDir: String)
    private external fun setDataSourceNative(fromRom: Boolean)
    private external fun liveJsonBytes(): ByteArray
    private external fun viewJsonBytes(name: ByteArray, argsJson: ByteArray): ByteArray
    private external fun boxJsonBytes(box: Int): ByteArray
    private external fun runJsonBytes(): ByteArray
    private external fun runLogJsonBytes(): ByteArray
    private external fun routesJsonBytes(): ByteArray
    private external fun reviveMonBytes(key: ByteArray)
    private external fun markDeadBytes(key: ByteArray)
}
