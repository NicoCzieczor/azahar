// PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0)
//
// Windows-Oberfläche: Menü „PokéHub“ im Hauptfenster, Log-Datei, Entwickler-Werkzeuge. Einzige Andockstelle ist ein
// Aufruf im Konstruktor von GMainWindow (citra_qt.cpp, markiert mit „PokéHub“).

#pragma once

class QMainWindow;

namespace Core {
class System;
}

namespace pokehub3ds {

// Einmal im Konstruktor des Hauptfensters (Emulation läuft noch nicht): Log nach pokehub.log neben der .exe,
// Andocken an den Emu-Thread (install), Menü „PokéHub“ vor „Hilfe“.
void installQt(QMainWindow* window, Core::System& system);

} // namespace pokehub3ds
