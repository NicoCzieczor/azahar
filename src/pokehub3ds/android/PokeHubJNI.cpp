// PokéHub 3DS – JNI-Brücke im Azahar-Fork (GPL-3.0)
//
// Gegenstück zu Kotlin org.citra.citra_emu.pokehub.{PokeHubNative, DuoNative}.
// Texte gehen als UTF-8-Bytes (ByteArray) hin und her, weil JNIs NewStringUTF modifiziertes UTF-8 nutzt.

#include <jni.h>

#include <string>

#include "pokehub3ds/android/PokeHubAndroid3ds.h"

namespace {

jbyteArray toBytes(JNIEnv* env, const std::string& text)
{
    jbyteArray out = env->NewByteArray(jsize(text.size()));
    if (out)
        env->SetByteArrayRegion(out, 0, jsize(text.size()), reinterpret_cast<const jbyte*>(text.data()));
    return out;
}

std::string fromBytes(JNIEnv* env, jbyteArray bytes)
{
    std::string text(size_t(bytes ? env->GetArrayLength(bytes) : 0), '\0');
    if (!text.empty())
        env->GetByteArrayRegion(bytes, 0, jsize(text.size()), reinterpret_cast<jbyte*>(text.data()));
    return text;
}

} // namespace

extern "C"
{

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_addDataFile(JNIEnv* env, jobject /*thiz*/, jbyteArray name,
                                                            jbyteArray json)
{
    pokehub3ds::android::addDataFile(fromBytes(env, name), fromBytes(env, json));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_setup(JNIEnv* env, jobject /*thiz*/, jstring filesDir)
{
    const char* dir = env->GetStringUTFChars(filesDir, nullptr);
    const std::string dirCopy = dir ? dir : "";
    if (dir)
        env->ReleaseStringUTFChars(filesDir, dir);

    pokehub3ds::android::setup(dirCopy);
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_liveRevision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::liveRevision());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_liveJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::liveJson());
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_dataRevision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::dataRevision());
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_setDataSourceNative(JNIEnv* /*env*/, jobject /*thiz*/,
                                                                    jboolean fromRom)
{
    pokehub3ds::android::setDataSource(fromRom == JNI_TRUE);
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_boxJsonBytes(JNIEnv* env, jobject /*thiz*/, jint box)
{
    return toBytes(env, pokehub3ds::android::boxJson(box));
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_runRevision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::runRevision());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_runJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::runJson());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_runLogJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::runLogJson());
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_battleRevision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::battleRevision());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_routesJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::routesJson());
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_reviveMonBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray key)
{
    pokehub3ds::android::reviveMon(fromBytes(env, key));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_markDeadBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray key)
{
    pokehub3ds::android::markDead(fromBytes(env, key));
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_PokeHubNative_viewJsonBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray name,
                                                              jbyteArray args)
{
    return toBytes(env, pokehub3ds::android::viewJson(fromBytes(env, name), fromBytes(env, args)));
}

// ── Duo (Gegenstück: Kotlin DuoNative) ──

JNIEXPORT jboolean JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_linkActionBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray act,
                                                            jbyteArray a, jbyteArray b)
{
    return pokehub3ds::android::duoLinkAction(fromBytes(env, act), fromBytes(env, a), fromBytes(env, b)) ? JNI_TRUE
                                                                                                         : JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_fateActionBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray act,
                                                            jbyteArray a, jbyteArray b)
{
    return pokehub3ds::android::duoFateAction(fromBytes(env, act), fromBytes(env, a), fromBytes(env, b)) ? JNI_TRUE
                                                                                                         : JNI_FALSE;
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_pickJsonBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray key)
{
    return toBytes(env, pokehub3ds::android::duoPickJson(fromBytes(env, key)));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_tick(JNIEnv* /*env*/, jobject /*thiz*/, jlong nowMs)
{
    pokehub3ds::android::duoTick(nowMs);
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_takeRequestsBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::duoTakeRequests());
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_httpDoneBytes(JNIEnv* env, jobject /*thiz*/, jint id, jint status,
                                                          jbyteArray body)
{
    pokehub3ds::android::duoHttpDone(id, status, fromBytes(env, body));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_wsOpened(JNIEnv* /*env*/, jobject /*thiz*/, jint conn)
{
    pokehub3ds::android::duoWsOpened(conn);
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_wsMessageBytes(JNIEnv* env, jobject /*thiz*/, jint conn, jbyteArray text)
{
    pokehub3ds::android::duoWsMessage(conn, fromBytes(env, text));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_wsClosed(JNIEnv* /*env*/, jobject /*thiz*/, jint conn)
{
    pokehub3ds::android::duoWsClosed(conn);
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_createNative(JNIEnv* /*env*/, jobject /*thiz*/)
{
    pokehub3ds::android::duoCreate();
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_joinBytes(JNIEnv* env, jobject /*thiz*/, jbyteArray code)
{
    pokehub3ds::android::duoJoin(fromBytes(env, code));
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_leaveNative(JNIEnv* /*env*/, jobject /*thiz*/)
{
    pokehub3ds::android::duoLeave();
}

JNIEXPORT void JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_clearErrorNative(JNIEnv* /*env*/, jobject /*thiz*/)
{
    pokehub3ds::android::duoClearError();
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_revision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::duoRevision());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_pageJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::duoPageJson());
}

JNIEXPORT jlong JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_linksRevision(JNIEnv* /*env*/, jobject /*thiz*/)
{
    return jlong(pokehub3ds::android::duoLinksRevision());
}

JNIEXPORT jbyteArray JNICALL
Java_org_citra_citra_1emu_pokehub_DuoNative_linksJsonBytes(JNIEnv* env, jobject /*thiz*/)
{
    return toBytes(env, pokehub3ds::android::duoLinksJson());
}

}
