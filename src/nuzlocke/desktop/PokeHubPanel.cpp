// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0

#include "nuzlocke/desktop/PokeHubPanel.h"
#include "nuzlocke/desktop/PokeHubBridge.h"
#include "nuzlocke/desktop/PokeHubHost.h"
#include "nuzlocke/desktop/PokeHubNet.h"
#include "nuzlocke/core/log.h"

#include <algorithm>
#include <functional>

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QJsonDocument>
#include <QKeyEvent>
#include <QMouseEvent>
#include <QQuickItem>
#include <QQmlApplicationEngine>
#include <QQmlError>
#include <QQuickWindow>
#include <QScreen>
#include <QTimer>
#include <QWidget>

// Statische Bibliothek (Azahar) → QML-/Icon-Ressourcen explizit anmelden (muss im globalen Namespace stehen)
static void initPokehubUiResources()
{
    Q_INIT_RESOURCE(pokehub_ui);
}

namespace {

// Handygröße in logischen Pixeln (typisches Android-Handy, 412 × 915 dp – etwas niedriger, damit es auf jeden Bildschirm passt)
constexpr int kPhoneWidth = 412;
constexpr int kPhoneHeight = 860;
constexpr int kGap = 12;

} // namespace

PokeHubPanel::PokeHubPanel(QWidget* window, pokehub::Host* h) : QObject(window), mainWindow(window), host(h)
{
}

void PokeHubPanel::preload()
{
    if (!ensureCreated())
        return;

    // Entwickler-Schalter: POKEHUB_SHOT=<Datei.png> → Bild der Oberfläche speichern (ohne das Fenster zu zeigen).
    // Damit lässt sich das Aussehen prüfen, ohne dass jemand klicken muss. Optional:
    //   POKEHUB_SHOT_PAGE=types                → diese Seite öffnen
    //   POKEHUB_SHOT_PROPS={"atk":9,"def1":11}  → Eigenschaften der Seite setzen (JSON)
    //   POKEHUB_SHOT_SCROLL=600                 → so weit nach unten scrollen
    //   POKEHUB_SHOT_SOURCE=original|rom        → Datenquelle wie mit dem Schalter auf der Startseite
    const QString shot = qEnvironmentVariable("POKEHUB_SHOT");
    if (!shot.isEmpty())
    {
        quickWindow->setGeometry(0, 0, kPhoneWidth, kPhoneHeight);
        // Mit Klicks: Fenster wirklich anzeigen – unsichtbar (Deckkraft 0), ohne Fokus und durchklickbar für die echte
        // Maus. Nur so verhalten sich Popups wie beim Benutzen (ihre Ebene ist bei verstecktem Fenster 0 × 0 groß).
        if (qEnvironmentVariableIsSet("POKEHUB_SHOT_CLICKS"))
        {
            quickWindow->setFlags(quickWindow->flags() | Qt::WindowTransparentForInput | Qt::WindowDoesNotAcceptFocus);
            quickWindow->setOpacity(0.0);
            quickWindow->show();
        }
        // Mit ROM gestartet (scripts/shot.sh … rom=<Datei>) → deren Daten wie beim Öffnen von PokéHub lesen
        if (host)
        {
            PokeHubBridge::instance()->setHost(host);
            PokeHubBridge::instance()->refreshLoadedGame();
        }
        if (qEnvironmentVariableIsSet("POKEHUB_SHOT_SOURCE"))
            PokeHubBridge::instance()->setDataSource(qEnvironmentVariable("POKEHUB_SHOT_SOURCE"));
        const QString page = qEnvironmentVariable("POKEHUB_SHOT_PAGE");
        if (!page.isEmpty())
        {
            const QVariant props = QJsonDocument::fromJson(qEnvironmentVariable("POKEHUB_SHOT_PROPS").toUtf8()).toVariant();
            QMetaObject::invokeMethod(quickWindow, "openPage", Q_ARG(QVariant, page), Q_ARG(QVariant, props));
        }
        const int scroll = qEnvironmentVariableIntValue("POKEHUB_SHOT_SCROLL");
        if (scroll > 0)
        {
            // Kurz vor dem Foto scrollen, damit spät ankommende Daten (z. B. Hub.runPage) schon in der Seite stehen; vorher
            // einmal zeichnen – im unsichtbaren Fenster legt Qt Layouts erst dabei aus (sonst stimmt contentHeight nicht)
            const int shotDelay = qEnvironmentVariableIntValue("POKEHUB_SHOT_DELAY");
            QTimer::singleShot(std::max(500, (shotDelay > 0 ? shotDelay : 2000) - 400), this, [this, scroll] {
                quickWindow->grabWindow();
                // Den sichtbaren, scrollbaren Bereich der obersten Seite verschieben (Seiten hängen nur im
                // sichtbaren Baum, nicht im QObject-Baum → childItems() statt findChildren())
                std::function<void(QQuickItem*)> visit = [&](QQuickItem* item) {
                    if (!item->isVisible())
                        return;
                    if (item->inherits("QQuickFlickable") && item->property("contentHeight").toReal() > item->height())
                        item->setProperty("contentY", std::min<qreal>(scroll, item->property("contentHeight").toReal() - item->height()));
                    for (QQuickItem* child : item->childItems())
                        visit(child);
                };
                visit(quickWindow->contentItem());
            });
        }
        // POKEHUB_SHOT_CLICKS="x,y@ms;x,y@ms" → zu diesen Zeiten echte Mausklicks (Drücken + Loslassen) ins PokéHub-Fenster
        // schicken – so lassen sich Bedienabläufe prüfen, ohne den Bildschirm anzufassen. POKEHUB_SHOT_DELAY = Foto nach ms.
        const QStringList clicks = qEnvironmentVariable("POKEHUB_SHOT_CLICKS").split(';', Qt::SkipEmptyParts);
        for (const QString& c : clicks)
        {
            const QStringList at = c.split('@');
            const QStringList xy = at.value(0).split(',');
            if (at.size() != 2 || xy.size() != 2)
                continue;
            const QPointF pos(xy[0].toDouble(), xy[1].toDouble());
            QTimer::singleShot(at[1].toInt(), this, [this, pos] {
                if (!quickWindow)
                    return;
                // Das Fenster ist im Foto-Modus unsichtbar → Qt legt Layouts erst beim Zeichnen aus. Ohne das wären
                // neu entstandene Elemente (z. B. Team-Kacheln) noch 0 × 0 groß und der Klick ginge ins Leere.
                quickWindow->grabWindow();
                for (QEvent::Type type : {QEvent::MouseButtonPress, QEvent::MouseButtonRelease})
                {
                    QMouseEvent ev(type, pos, pos, quickWindow->mapToGlobal(pos), Qt::LeftButton,
                                   type == QEvent::MouseButtonPress ? Qt::LeftButton : Qt::NoButton, Qt::NoModifier);
                    QCoreApplication::sendEvent(quickWindow, &ev);
                }
                // Oberstes Element, das dort Mausklicks annimmt (hilft, wenn ein Klick nicht ankommt)
                std::string top = "nichts";
                std::function<void(QQuickItem*)> visit = [&](QQuickItem* item) {
                    if (!item->isVisible())
                        return;
                    if (item->contains(item->mapFromScene(pos)) && item->acceptedMouseButtons() & Qt::LeftButton)
                        top = item->metaObject()->className();
                    QList<QQuickItem*> children = item->childItems();
                    std::stable_sort(children.begin(), children.end(), [](QQuickItem* a, QQuickItem* b) { return a->z() < b->z(); });
                    for (QQuickItem* child : children)
                        visit(child);
                };
                visit(quickWindow->contentItem());
                nuzlocke::Log::write("Klick (Foto-Modus) bei " + std::to_string(int(pos.x())) + "," + std::to_string(int(pos.y()))
                                     + " – oben liegt: " + top);
            });
        }
        const int delay = qEnvironmentVariableIntValue("POKEHUB_SHOT_DELAY");
        QTimer::singleShot(delay > 0 ? delay : 2000, this, [this, shot] {
            const bool ok = quickWindow && quickWindow->grabWindow().save(shot);
            nuzlocke::Log::write(std::string("Bildschirmfoto ") + (ok ? "gespeichert: " : "fehlgeschlagen: ") + shot.toStdString());
        });
    }
}

bool PokeHubPanel::ensureCreated()
{
    if (engine)
        return quickWindow != nullptr;

    initPokehubUiResources();

    // Spieldaten zuerst (die Seiten brauchen sie). Fehler stehen im Log, die Oberfläche lädt trotzdem.
    if (host)
        host->defaultData();
    PokeHubBridge::registerForQml();
    if (host)
        PokeHubBridge::instance()->setHost(host);

    QElapsedTimer timer;
    timer.start();

    engine = new QQmlApplicationEngine(this);
    pokehub::installNetworkCache(engine);
    // QML-Fehler und -Warnungen ins PokéHub-Log (das Programm hat kein Konsolenfenster)
    connect(engine, &QQmlEngine::warnings, this, [](const QList<QQmlError>& list) {
        for (const QQmlError& e : list)
            nuzlocke::Log::write("QML: " + e.toString().toStdString());
    });
    engine->load(QUrl(QStringLiteral("qrc:/pokehub/qml/Main.qml")));

    if (engine->rootObjects().isEmpty())
    {
        nuzlocke::Log::write("PokéHub-Oberfläche konnte nicht geladen werden (Details siehe QML-Zeilen oben)");
        return false;
    }

    quickWindow = qobject_cast<QQuickWindow*>(engine->rootObjects().first());
    if (!quickWindow)
    {
        nuzlocke::Log::write("PokéHub-Oberfläche: Hauptelement ist kein Fenster");
        return false;
    }

    quickWindow->installEventFilter(this);

    // Beim Aktivieren das geladene Spiel neu lesen (z. B. nach einem ROM-Wechsel bei offenem PokéHub)
    connect(quickWindow, &QWindow::activeChanged, this, [this] {
        if (quickWindow && quickWindow->isActive() && host)
        {
            PokeHubBridge::instance()->setHost(host);
            PokeHubBridge::instance()->refreshLoadedGame();
        }
    });

    // Wird das PokéHub-Fenster geschlossen (X, Esc, Strg+P), geht der Fokus zurück ans Spiel
    connect(quickWindow, &QWindow::visibleChanged, this, [this](bool visible) {
        nuzlocke::Log::write(visible ? "PokéHub-Fenster sichtbar" : "PokéHub-Fenster versteckt");
        if (!visible && mainWindow)
        {
            mainWindow->raise();
            mainWindow->activateWindow();
        }
    });

    nuzlocke::Log::write("PokéHub-Oberfläche geladen (" + std::to_string(timer.elapsed()) + " ms, Grafik-API "
                         + std::to_string(int(QQuickWindow::graphicsApi())) + ")");
    return true;
}

bool PokeHubPanel::eventFilter(QObject* watched, QEvent* event)
{
    if (watched == quickWindow && event->type() == QEvent::KeyPress)
    {
        auto* key = static_cast<QKeyEvent*>(event);
        if (key->key() == Qt::Key_P && (key->modifiers() & Qt::ControlModifier))
        {
            close();
            return true;
        }
        if (key->key() == Qt::Key_Escape || key->key() == Qt::Key_Back)
        {
            QMetaObject::invokeMethod(quickWindow, "back");   // Funktion back() in Main.qml
            return true;
        }
    }
    return QObject::eventFilter(watched, event);
}

void PokeHubPanel::placeNextToGame()
{
    const QRect game = mainWindow->frameGeometry();
    const QRect avail = mainWindow->screen()->availableGeometry();

    const int w = kPhoneWidth;
    const int h = std::min(kPhoneHeight, avail.height() - 60);

    // Rechts neben das Spiel; passt es dort nicht hin, links daneben
    int x = game.right() + kGap;
    if (x + w > avail.right())
        x = std::max(avail.left(), game.left() - w - kGap);
    const int y = std::clamp(game.top(), avail.top() + 30, std::max(avail.top() + 30, avail.bottom() - h));

    quickWindow->setGeometry(x, y, w, h);
}

void PokeHubPanel::open()
{
    if (!ensureCreated())
        return;

    // „Gehört“ zum Spielfenster: bleibt davor, wird mit ihm minimiert, kein eigener Taskleisten-Eintrag
    if (!quickWindow->transientParent() && mainWindow->windowHandle())
        quickWindow->setTransientParent(mainWindow->windowHandle());

    if (!placed)
    {
        placeNextToGame();
        placed = true;
    }
    // Welches Spiel ist geladen? (Daten und Texte hängen davon ab)
    if (host)
    {
        PokeHubBridge::instance()->setHost(host);
        PokeHubBridge::instance()->refreshLoadedGame();
    }
    quickWindow->show();
    quickWindow->raise();
    quickWindow->requestActivate();
}

void PokeHubPanel::close()
{
    if (quickWindow)
        quickWindow->hide();
}

void PokeHubPanel::toggle()
{
    nuzlocke::Log::write(std::string("PokéHub umschalten (") + (quickWindow && quickWindow->isVisible() ? "schließen" : "öffnen") + ")");
    if (quickWindow && quickWindow->isVisible())
        close();
    else
        open();
}
