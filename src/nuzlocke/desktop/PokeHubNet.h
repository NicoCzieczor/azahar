// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0
//
// Netzwerk für die QML-Seiten: Bilder (Typ-Symbole, später Pokémon-Sprites) werden einmal geladen und dann aus einem
// Zwischenspeicher neben der .exe genommen (pokehub-cache/) – auch offline. Grafiken liegen bewusst nicht im Repo.

#pragma once

class QQmlEngine;

namespace pokehub {

// Einmal je QML-Engine aufrufen, bevor die erste QML-Datei geladen wird
void installNetworkCache(QQmlEngine* engine);

} // namespace pokehub
