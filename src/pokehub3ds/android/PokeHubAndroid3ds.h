// PokéHub 3DS – Android-Anbindung im Azahar-Fork (GPL-3.0)
//
// Gegenstück zu PokeHubAndroid im melonDS-Android-Fork: verbindet die laufende 3DS-Session
// (pokehub3ds::session()) und den Duo-Host (nuzlocke::duo::Host) mit Kotlin per JNI (PokeHubJNI.cpp).
// Kein Qt, kein direkter Eingriff in den Emu-Thread.

#pragma once

#include <cstdint>
#include <string>

namespace pokehub3ds::android {

// Originaldaten aus den Android-Assets registrieren (z. B. "oras-original.json"), vor setup().
void addDataFile(const std::string& name, std::string json);

// Einmal beim App-Start im Hintergrund-Thread: Log, Spieldaten (ORAS), Run-Ordner und Duo-Host einrichten.
void setup(const std::string& filesDir);

// Steigt bei Datenwechsel (z. B. sobald setup() die Originaldaten geladen hat).
uint64_t dataRevision();
void setDataSource(bool fromRom);

// Live-Spielstand (Team, Boxen, Trainer, Ort, Spielstatus, Feature-Flags)
uint64_t liveRevision();
std::string liveJson();
std::string boxJson(int box);

// Run (Tote, Level-Cap, Verlauf)
uint64_t runRevision();
std::string runJson();
std::string runLogJson();

// Begegnungen & laufender Wildkampf
uint64_t battleRevision();
std::string routesJson();

// Tod manuell zurücknehmen / eintragen (key = PID-TID-SID)
void reviveMon(const std::string& key);
void markDead(const std::string& key);

// Nachschlage-Ansichten aus core/hub_views (z. B. "types")
std::string viewJson(const std::string& name, const std::string& argsJson);

// ── Duo (Soul Link, core/duo_host) ──────────────────────────────────────────────────────────────────────────────
void duoTick(long long nowMs);
std::string duoTakeRequests();
void duoHttpDone(int id, int status, const std::string& body);
void duoWsOpened(int conn);
void duoWsMessage(int conn, const std::string& text);
void duoWsClosed(int conn);
void duoCreate();
void duoJoin(const std::string& code);
void duoLeave();
void duoClearError();
uint64_t duoRevision();
std::string duoPageJson();
uint64_t duoLinksRevision();
std::string duoLinksJson();
bool duoLinkAction(const std::string& act, const std::string& a, const std::string& b);
bool duoFateAction(const std::string& act, const std::string& a, const std::string& b);
std::string duoPickJson(const std::string& key);

} // namespace pokehub3ds::android
