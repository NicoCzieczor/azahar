// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0
// Beschreibung in PokeHubDuo.h. Ablauf wie Android DuoTransport.kt.

#include "nuzlocke/desktop/PokeHubDuo.h"
#include "nuzlocke/core/game_module.h"
#include "nuzlocke/core/games.h"
#include "nuzlocke/core/log.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <QUrl>
#include <QWebSocket>

namespace {
PokeHubDuo* g_duo = nullptr;
constexpr int TICK_MS = 250;
constexpr int HTTP_TIMEOUT_MS = 15000;   // wie duo-partner.mjs / Android
} // namespace

void PokeHubDuo::start(pokehub::Host* host, const QString& storePath, QObject* hostOwner)
{
    if (g_duo)
        return;
    const QFileInfo fi(storePath);
    QDir().mkpath(fi.absolutePath());
    const QString store = QDir::toNativeSeparators(storePath);
    // Gehört der Anwendung (überlebt alle Fenster); Programmende → Verbindungen sauber schließen
    g_duo = new PokeHubDuo(host, store, hostOwner, QCoreApplication::instance());
}

PokeHubDuo* PokeHubDuo::instance()
{
    return g_duo;
}

PokeHubDuo::PokeHubDuo(pokehub::Host* host, const QString& storePath, QObject* hostOwner, QObject* parent)
    : QObject(parent), appHost(host)
{
    if (hostOwner)
        connect(hostOwner, &QObject::destroyed, this, [this] { appHost = nullptr; });
    host_ = std::make_unique<nuzlocke::duo::Host>(nuzlocke::duo::ClientConfig{
        nuzlocke::duo::HUB_SUPABASE_URL, nuzlocke::duo::HUB_SUPABASE_ANON_KEY, storePath.toLocal8Bit().toStdString()});
    net = new QNetworkAccessManager(this);
    timer = new QTimer(this);
    connect(timer, &QTimer::timeout, this, &PokeHubDuo::tick);
    timer->start(TICK_MS);
    connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit, this, &PokeHubDuo::shutdown);
}

nuzlocke::Session* PokeHubDuo::session() const
{
    return appHost ? appHost->session() : nullptr;
}

void PokeHubDuo::tick()
{
    // Original-Daten des geladenen Spiels wie der Run-Worker (S2/W2, ORAS: Edition wie in der Bridge, sonst läge die
    // Datei zweimal im Speicher) – die geteilte Seite enthält nur Nummern, keine Namen.
    const std::string code = appHost ? appHost->gameCode() : std::string();
    const nuzlocke::GameId game = nuzlocke::identifyGame(code);
    const nuzlocke::GameData* data = appHost
                                     ? (nuzlocke::moduleForCode(code) && !game.dataFile.empty()
                                            ? appHost->originalData(game.dataFile, game.key)
                                            : appHost->defaultData())
                                     : nullptr;
    host_->tick(QDateTime::currentMSecsSinceEpoch(), session(), data, code);
    drain();
}

void PokeHubDuo::create() { host_->create(); drain(); }
void PokeHubDuo::join(const QString& code) { host_->join(code.toStdString()); drain(); }
void PokeHubDuo::leave() { host_->leave(); drain(); }
void PokeHubDuo::clearError() { host_->clearError(); drain(); }

bool PokeHubDuo::linkAction(const QString& act, const QString& a, const QString& b)
{
    const bool ok = host_->linkAction(act.toStdString(), a.toStdString(), b.toStdString());
    drain();
    return ok;
}

bool PokeHubDuo::fateAction(const QString& act, const QString& a, const QString& b)
{
    const bool ok = host_->fateAction(act.toStdString(), a.toStdString(), b.toStdString(), session());
    drain();
    return ok;
}

void PokeHubDuo::drain()
{
    using Kind = nuzlocke::duo::Request::Kind;
    for (const nuzlocke::duo::Request& r : host_->takeRequests())
    {
        switch (r.kind)
        {
        case Kind::Http:
            request(r);
            break;
        case Kind::WsOpen:
            openSocket(r.id, QString::fromStdString(r.url));
            break;
        case Kind::WsSend:
            if (auto it = sockets.find(r.id); it != sockets.end())
                it->second->sendTextMessage(QString::fromStdString(r.body));
            break;
        case Kind::WsClose:
            // Wie Android/duo-partner.mjs: ohne Rückmeldung an den Kern
            if (auto it = sockets.find(r.id); it != sockets.end())
            {
                QWebSocket* ws = it->second;
                sockets.erase(it);
                ws->disconnect(this);
                ws->close();
                ws->deleteLater();
            }
            break;
        }
    }
}

void PokeHubDuo::request(const nuzlocke::duo::Request& r)
{
    QNetworkRequest req{QUrl(QString::fromStdString(r.url))};
    req.setTransferTimeout(HTTP_TIMEOUT_MS);
    // Content-Type steht in den Headern des Kerns
    for (const auto& [name, value] : r.headers)
        req.setRawHeader(QByteArray::fromStdString(name), QByteArray::fromStdString(value));
    const QByteArray body = QByteArray::fromStdString(r.body);
    QNetworkReply* reply = r.method == "GET" ? net->get(req)
                         : r.method == "POST" ? net->post(req, body)
                         : net->sendCustomRequest(req, QByteArray::fromStdString(r.method), body);
    const int id = r.id;
    calls[id] = reply;
    connect(reply, &QNetworkReply::finished, this, [this, id, reply] {
        reply->deleteLater();
        auto it = calls.find(id);
        if (it == calls.end() || it->second != reply)
            return;   // schon abgebrochen und gemeldet (Programmende)
        calls.erase(it);
        // HTTP-Fehler (400, 401 …) haben Status + Text; ohne Antwort (Netz weg, Zeitüberschreitung, TLS) → 0
        const QVariant code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute);
        const int status = code.isValid() ? code.toInt() : 0;
        const QByteArray text = status ? reply->readAll() : QByteArray();
        host_->httpDone(id, status, text.toStdString());
        drain();
    }, Qt::QueuedConnection);
}

void PokeHubDuo::openSocket(int conn, const QString& url)
{
    auto* ws = new QWebSocket(QString(), QWebSocketProtocol::VersionLatest, this);
    sockets[conn] = ws;
    connect(ws, &QWebSocket::connected, this, [this, conn, ws] {
        auto it = sockets.find(conn);
        if (it == sockets.end() || it->second != ws)
            return;
        host_->wsOpened(conn);
        drain();
    }, Qt::QueuedConnection);
    connect(ws, &QWebSocket::textMessageReceived, this, [this, conn, ws](const QString& text) {
        auto it = sockets.find(conn);
        if (it == sockets.end() || it->second != ws)
            return;
        host_->wsMessage(conn, text.toStdString());
        drain();
    }, Qt::QueuedConnection);
    connect(ws, &QWebSocket::disconnected, this, [this, conn, ws] { socketGone(conn, ws); }, Qt::QueuedConnection);
    connect(ws, &QWebSocket::errorOccurred, this, [this, conn, ws](QAbstractSocket::SocketError) { socketGone(conn, ws); },
            Qt::QueuedConnection);
    ws->open(QUrl(url));
}

void PokeHubDuo::socketGone(int conn, QWebSocket* ws)
{
    auto it = sockets.find(conn);
    if (it == sockets.end() || it->second != ws)
        return;   // schon gemeldet (disconnected nach errorOccurred) oder vom Kern geschlossen
    sockets.erase(it);
    ws->disconnect(this);
    ws->abort();
    ws->deleteLater();
    host_->wsClosed(conn);
    drain();
}

void PokeHubDuo::shutdown()
{
    timer->stop();
    for (auto& [id, reply] : calls)
    {
        reply->disconnect(this);
        reply->abort();
    }
    calls.clear();
    // Schließen schickt dem Server ein „Tschüss“ – der Partner sieht sofort „offline“
    for (auto& [conn, ws] : sockets)
    {
        ws->disconnect(this);
        ws->close();
    }
    sockets.clear();
    appHost = nullptr;
    nuzlocke::Log::write("Duo: beendet");
}
