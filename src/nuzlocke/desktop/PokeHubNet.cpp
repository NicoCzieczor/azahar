// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0

#include "nuzlocke/desktop/PokeHubNet.h"

#include <QCoreApplication>
#include <QDir>
#include <QNetworkAccessManager>
#include <QNetworkDiskCache>
#include <QNetworkRequest>
#include <QQmlEngine>
#include <QQmlNetworkAccessManagerFactory>

namespace {

// Nimmt immer zuerst den Zwischenspeicher (auch wenn er laut Server „veraltet“ ist) → Bilder gehen auch offline
class CacheFirstNam : public QNetworkAccessManager
{
public:
    using QNetworkAccessManager::QNetworkAccessManager;

protected:
    QNetworkReply* createRequest(Operation op, const QNetworkRequest& request, QIODevice* data) override
    {
        QNetworkRequest r(request);
        if (op == GetOperation)
            r.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::PreferCache);
        return QNetworkAccessManager::createRequest(op, r, data);
    }
};

// QML erzeugt sich darüber seine Netzwerk-Objekte (eins je Lade-Thread)
class Factory : public QQmlNetworkAccessManagerFactory
{
public:
    QNetworkAccessManager* create(QObject* parent) override
    {
        auto* nam = new CacheFirstNam(parent);
        auto* cache = new QNetworkDiskCache(nam);
        cache->setCacheDirectory(QDir(QCoreApplication::applicationDirPath()).filePath("pokehub-cache"));
        cache->setMaximumCacheSize(qint64(300) * 1024 * 1024);
        nam->setCache(cache);
        return nam;
    }
};

} // namespace

namespace pokehub {

void installNetworkCache(QQmlEngine* engine)
{
    static Factory factory;   // muss länger leben als jede Engine
    engine->setNetworkAccessManagerFactory(&factory);
}

} // namespace pokehub
