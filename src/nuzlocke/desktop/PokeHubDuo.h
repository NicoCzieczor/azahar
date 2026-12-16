// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0
//
// Duo (Phase 7e): Soul-Link-Verbindung zum Partner unter Windows. Die ganze Logik steckt im Kern (core/duo_host, gleich
// wie Android) – hier nur das Netz mit Qt: Der Kern sagt, was zu tun ist (HTTP an Supabase, Realtime-WebSocket), Qt
// führt es aus und meldet die Antwort zurück. Gegenstück auf Android: DuoTransport.kt (OkHttp).
//
// Alles im UI-Thread: Takt (250 ms), Antworten, Nachrichten – die Reihenfolge der WebSocket-Nachrichten bleibt so
// erhalten. Netz-Signale kommen in die Warteschlange (QueuedConnection), damit nie ein Aufruf in einen anderen fällt.
// Läuft ab Programmstart, auch wenn PokéHub nie geöffnet wird (der Partner sieht die KP trotzdem).

#pragma once

#include <map>
#include <memory>
#include <string>

#include <QObject>
#include <QString>

#include "nuzlocke/core/duo_host.h"
#include "nuzlocke/desktop/PokeHubHost.h"

class QNetworkAccessManager;
class QNetworkReply;
class QTimer;
class QWebSocket;
namespace nuzlocke { class Session; }

class PokeHubDuo : public QObject, public pokehub::DuoOps
{
public:
    // Einmal beim ersten Hauptfenster: Duo für das Spiel dieses Hosts (Anmeldung/Session in storePath, z. B. duo.json).
    // hostOwner: QObject des Hosts (falls es vor Programmende zerstört wird, wird der Zeiger sicher geleert).
    static void start(pokehub::Host* host, const QString& storePath, QObject* hostOwner = nullptr);
    static PokeHubDuo* instance();   // nullptr vor start()

    nuzlocke::duo::Host& host() override { return *host_; }
    nuzlocke::Session* session() const;   // Spiel, dessen Seite geteilt wird

    // Bedienung (danach gleich ausführen, was der Kern will)
    void create() override;
    void join(const QString& code) override;
    void leave() override;
    void clearError() override;
    bool linkAction(const QString& act, const QString& a, const QString& b) override;
    bool fateAction(const QString& act, const QString& a, const QString& b) override;

private:
    PokeHubDuo(pokehub::Host* host, const QString& storePath, QObject* hostOwner, QObject* parent);
    void tick();
    void drain();                          // alles ausführen, was der Kern gerade will
    void request(const nuzlocke::duo::Request& r);
    void openSocket(int conn, const QString& url);
    void socketGone(int conn, QWebSocket* ws);
    void shutdown();                       // Programmende: Verbindungen schließen

    std::unique_ptr<nuzlocke::duo::Host> host_;
    pokehub::Host* appHost = nullptr;
    QNetworkAccessManager* net = nullptr;
    QTimer* timer = nullptr;
    std::map<int, QNetworkReply*> calls;
    std::map<int, QWebSocket*> sockets;
};
