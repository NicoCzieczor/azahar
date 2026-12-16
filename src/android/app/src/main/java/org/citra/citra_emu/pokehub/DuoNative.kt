package org.citra.citra_emu.pokehub

/**
 * PokéHub 3DS, Duo: Zugang zum Duo-Host im Kern (core/duo_host, src/pokehub3ds/android/PokeHubJNI.cpp).
 * Netz-Eingaben (tick, httpDone, ws…, create/join/leave) nur über den Duo-Thread; [revision] und [pageJson]
 * dürfen aus jedem Thread kommen.
 */
object DuoNative {
    external fun tick(nowMs: Long)

    fun takeRequests(): String = String(takeRequestsBytes(), Charsets.UTF_8)

    fun httpDone(id: Int, status: Int, body: String) =
        httpDoneBytes(id, status, body.toByteArray(Charsets.UTF_8))

    external fun wsOpened(conn: Int)
    fun wsMessage(conn: Int, text: String) = wsMessageBytes(conn, text.toByteArray(Charsets.UTF_8))
    external fun wsClosed(conn: Int)

    fun create() = createNative()
    fun join(code: String) = joinBytes(code.toByteArray(Charsets.UTF_8))
    fun leave() = leaveNative()
    fun clearError() = clearErrorNative()

    external fun revision(): Long
    fun pageJson(): String = String(pageJsonBytes(), Charsets.UTF_8)

    external fun linksRevision(): Long
    fun linksJson(): String = String(linksJsonBytes(), Charsets.UTF_8)

    fun linkAction(act: String, a: String, b: String): Boolean =
        linkActionBytes(
            act.toByteArray(Charsets.UTF_8),
            a.toByteArray(Charsets.UTF_8),
            b.toByteArray(Charsets.UTF_8),
        )

    fun fateAction(act: String, a: String, b: String): Boolean =
        fateActionBytes(
            act.toByteArray(Charsets.UTF_8),
            a.toByteArray(Charsets.UTF_8),
            b.toByteArray(Charsets.UTF_8),
        )

    fun pickJson(key: String): String = String(pickJsonBytes(key.toByteArray(Charsets.UTF_8)), Charsets.UTF_8)

    private external fun takeRequestsBytes(): ByteArray
    private external fun httpDoneBytes(id: Int, status: Int, body: ByteArray)
    private external fun wsMessageBytes(conn: Int, text: ByteArray)
    private external fun createNative()
    private external fun joinBytes(code: ByteArray)
    private external fun leaveNative()
    private external fun clearErrorNative()
    private external fun pageJsonBytes(): ByteArray
    private external fun linksJsonBytes(): ByteArray
    private external fun linkActionBytes(act: ByteArray, a: ByteArray, b: ByteArray): Boolean
    private external fun pickJsonBytes(key: ByteArray): ByteArray
    private external fun fateActionBytes(act: ByteArray, a: ByteArray, b: ByteArray): Boolean
}
