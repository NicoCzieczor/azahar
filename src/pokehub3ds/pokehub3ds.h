// PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0)
//
// Andocken an den Emulator ohne Qt (Windows und später Android): Azahar ruft am Ende jedes Bilds im Emu-Thread die
// mit System::RegisterWork(FrameEnd) angemeldete Arbeit auf. Dort steht die CPU, der Spielspeicher ist in sich
// stimmig. Hier wird nur gelesen (eiserne Regel 1), nie geschrieben.

#pragma once

#include <functional>
#include <memory>
#include <string>

namespace Core {
class System;
}

namespace nuzlocke {
class Session;
namespace ram3ds {
struct Dump;
}
} // namespace nuzlocke

namespace pokehub3ds {

// Einmal beim Programmstart aufrufen, solange die Emulation noch nicht läuft (Bedingung von RegisterWork). Azahar
// leert die Liste beim Spielende nicht → die Anmeldung gilt für alle Spiele bis zum Programmende.
void install(Core::System& system);

// Die eine Live-Session für das laufende 3DS-Spiel (lebt bis Programmende; ihr Destruktor beendet den Worker sauber
// und sichert den letzten Run-Stand).
nuzlocke::Session& session();

// Title-ID des aktuell (oder zuletzt) laufenden Spiels (0 = keins). Threadsicher aus der Oberfläche lesbar.
unsigned long long currentTitleId();

// Title-IDs von Omega Rubin / Alpha Saphir
constexpr unsigned long long kTitleOR = 0x000400000011C400ULL;
constexpr unsigned long long kTitleAS = 0x000400000011C500ULL;

// RAM-Dump: Beim nächsten Bildende kopiert der Emu-Thread alle belegten Speicherbereiche des Spielprozesses.
// done läuft danach im Emu-Thread (nur weiterreichen, nichts Langsames!) – mit dem Dump oder mit nullptr + Fehlertext.
// false = es wartet schon ein Dump (dann passiert nichts).
using SnapshotDone = std::function<void(std::shared_ptr<nuzlocke::ram3ds::Dump> dump, std::string error)>;
bool requestSnapshot(SnapshotDone done);

// Kurzer Name zur Title-ID für Meldungen („Omega Rubin“, sonst die ID in hex)
std::string gameName(unsigned long long titleId);

} // namespace pokehub3ds
