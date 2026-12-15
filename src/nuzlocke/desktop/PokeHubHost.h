// PokéHub Emu – emulator-unabhängige Host-Schnittstelle für das QML-Fenster (GPL-3.0)
//
// Kapselt alles, was PokeHubPanel und PokeHubBridge vom jeweiligen Emulator brauchen (melonDS am DS, Azahar am 3DS):
// aktive Session, laufendes Spiel, Spieldaten, optional Duo und welche Seiten für das Spiel schon bereit sind.
// Kein melonDS-, kein Azahar-Header.

#pragma once

#include <string>

#include <QString>
#include <QVariantMap>

namespace nuzlocke {
class GameData;
class Session;
namespace duo {
class Host;
}
} // namespace nuzlocke

namespace pokehub {

// Bedienung für Duo (DS: PokeHubDuo; 3DS: erst in Phase 7 → nullptr)
struct DuoOps
{
    virtual ~DuoOps() = default;
    virtual nuzlocke::duo::Host& host() = 0;
    virtual void create() = 0;
    virtual void join(const QString& code) = 0;
    virtual void leave() = 0;
    virtual void clearError() = 0;
    virtual bool linkAction(const QString& act, const QString& a, const QString& b) = 0;
    virtual bool fateAction(const QString& act, const QString& a, const QString& b) = 0;
};

class Host
{
public:
    virtual ~Host() = default;

    // Emulation läuft (auch pausiert; false = kein Spiel geladen)
    virtual bool emuIsActive() const = 0;
    // Spielkennung des geladenen Spiels (DS: 4 Zeichen wie "CPUD"; 3DS: 16 Hex-Ziffern der Title-ID); leer = keins
    virtual std::string gameCode() const = 0;
    virtual nuzlocke::Session* session() const = 0;

    // Spieldaten: defaultData() wenn kein eigenes Spiel geladen ist; originalData() lädt Datei + Edition (Cache)
    virtual const nuzlocke::GameData* defaultData() const = 0;
    virtual const nuzlocke::GameData* originalData(const std::string& file, const std::string& variant) const = 0;
    // Optional: Werte direkt aus der geladenen ROM (DS: Platin/S2/W2; 3DS: Phase 10 → nullptr)
    virtual const nuzlocke::GameData* romData(const nuzlocke::GameData* original, std::string* summary) const
    {
        (void)original;
        (void)summary;
        return nullptr;
    }

    // Optional: Duo-Client (DS: PokeHubDuo; 3DS: Phase 7 → nullptr)
    virtual DuoOps* duo() const { return nullptr; }

    // Welche Seiten die Startseite anzeigt (Nico 15.12.2026: unfertige Seiten ausblenden statt halb anzeigen).
    // Standard: alle an (DS). 3DS schaltet Seiten je Phase dazu.
    virtual QVariantMap features() const
    {
        return {
            {QStringLiteral("team"), true},    {QStringLiteral("run"), true},    {QStringLiteral("history"), true},
            {QStringLiteral("routes"), true},  {QStringLiteral("duo"), true},    {QStringLiteral("pokedex"), true},
            {QStringLiteral("types"), true},   {QStringLiteral("catch"), true},  {QStringLiteral("damage"), true},
        };
    }
};

} // namespace pokehub
