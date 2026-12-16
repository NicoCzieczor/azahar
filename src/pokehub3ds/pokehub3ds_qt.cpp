// PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0)

#include "pokehub3ds/pokehub3ds_qt.h"

#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <thread>

#include <QAction>
#include <QApplication>
#include <QCoreApplication>
#include <QDateTime>
#include <QDesktopServices>
#include <QDialog>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFontDatabase>
#include <QIcon>
#include <QInputDialog>
#include <QKeySequence>
#include <QLabel>
#include <QMainWindow>
#include <QMenu>
#include <QMenuBar>
#include <QMessageBox>
#include <QMetaObject>
#include <QPlainTextEdit>
#include <QPointer>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QStatusBar>
#include <QStringList>
#include <QTimer>
#include <QUrl>
#include <QVBoxLayout>

#include "common/file_util.h"
#include "core/core.h"
#include "nuzlocke/core/game_data.h"
#include "nuzlocke/core/game_module.h"
#include "nuzlocke/core/game_oras.h"
#include "nuzlocke/core/games.h"
#include "nuzlocke/core/log.h"
#include "nuzlocke/core/ram3ds.h"
#include "nuzlocke/core/save_block.h"
#include "nuzlocke/core/session.h"
#include "nuzlocke/desktop/PokeHubDuo.h"
#include "nuzlocke/desktop/PokeHubHost.h"
#include "nuzlocke/desktop/PokeHubPanel.h"
#include "pokehub3ds/pokehub3ds.h"

// Statische Bibliothek → Qt-Ressource explizit anmelden, sonst lässt der Linker sie weg (muss im globalen Namespace stehen)
static void initPokehub3dsResources()
{
    Q_INIT_RESOURCE(pokehub3ds);
}

namespace pokehub3ds {

namespace {

const QString kAppName = QStringLiteral("PokéHub 3DS");

std::shared_ptr<const nuzlocke::GameData> originalData(const std::string& name, const std::string& variant = {})
{
    static std::mutex mutex;
    static std::map<std::string, std::shared_ptr<const nuzlocke::GameData>> loaded;
    std::lock_guard lock(mutex);
    const std::string key = name + "#" + variant;
    if (auto it = loaded.find(key); it != loaded.end())
        return it->second;
    std::shared_ptr<const nuzlocke::GameData>& data = loaded[key];

    QElapsedTimer timer;
    timer.start();

    QFile file(QStringLiteral(":/pokehub/data/") + QString::fromStdString(name));
    if (!file.open(QIODevice::ReadOnly))
    {
        nuzlocke::Log::write("Spieldaten fehlen in der Programmdatei (" + name + ")");
        return nullptr;
    }
    const QByteArray bytes = file.readAll();

    std::string error;
    data = nuzlocke::GameData::fromJson(bytes.toStdString(), &error, variant);
    if (!data)
    {
        nuzlocke::Log::write("Spieldaten konnten nicht gelesen werden (" + name + "): " + error);
        return nullptr;
    }

    nuzlocke::Log::write("Spieldaten geladen (" + name + (variant.empty() ? "" : ", " + data->gameName) + "): " +
                         std::to_string(data->speciesCount()) + " Pokémon, " + std::to_string(data->moveCount()) +
                         " Attacken, " + std::to_string(data->types.size()) + " Typen (" +
                         std::to_string(timer.elapsed()) + " ms)");
    return data;
}

QString qs(const std::string& s)
{
    return QString::fromStdString(s);
}

QString hex32(uint32_t v)
{
    return QStringLiteral("0x") + QString::number(v, 16).toUpper().rightJustified(8, QLatin1Char('0'));
}

QString playTimeText(const nuzlocke::PlayTime& t)
{
    return QStringLiteral("%1:%2:%3")
        .arg(t.hours)
        .arg(t.minutes, 2, 10, QLatin1Char('0'))
        .arg(t.seconds, 2, 10, QLatin1Char('0'));
}

QString statusText(uint32_t s)
{
    if (s & 0x7)
        return QStringLiteral("SLF");
    if (s & 0x88)
        return QStringLiteral("GIF");
    if (s & 0x10)
        return QStringLiteral("BRT");
    if (s & 0x20)
        return QStringLiteral("GFR");
    if (s & 0x40)
        return QStringLiteral("PAR");
    return QString();
}

QString speciesName(const nuzlocke::GameData* d, int species)
{
    return d && species > 0 && species <= d->speciesCount() ? qs(d->species[species].de)
                                                            : QStringLiteral("#") + QString::number(species);
}

// Kleines Entwickler-Fenster wie in PokéHub Emu (DS): zeigt Live-Team mit KP, Box-Zahl und Scan-Zeit
class LiveDialog final : public QDialog
{
public:
    LiveDialog(QWidget* parent, nuzlocke::Session* s) : QDialog(parent), sess(s)
    {
        setWindowTitle(kAppName + QStringLiteral(" – Live-Spielstand"));
        resize(640, 440);

        text = new QPlainTextEdit(this);
        text->setReadOnly(true);
        text->setFont(QFontDatabase::systemFont(QFontDatabase::FixedFont));
        footer = new QLabel(this);
        footer->setWordWrap(true);

        auto* layout = new QVBoxLayout(this);
        layout->setContentsMargins(6, 6, 6, 6);
        layout->addWidget(text);
        layout->addWidget(footer);

        auto* timer = new QTimer(this);
        QObject::connect(timer, &QTimer::timeout, this, [this] { poll(); });
        timer->start(250);
        poll();
    }

private:
    void poll()
    {
        if (sess->liveRevision() != shownRevision)
            render();
        const nuzlocke::Session::Live live = sess->live();
        const uint64_t now = sess->frameCount();
        QString f = QStringLiteral("Frame %1 · %2 Lesevorgänge · zuletzt %3 ms · %4 Kopie(n)")
                        .arg(now)
                        .arg(live.status.reads)
                        .arg(live.status.scanMs, 0, 'f', 1)
                        .arg(live.status.candidates);
        if (live.save && now >= live.save->frame)
            f += QStringLiteral(" · Stand von vor %1 s").arg((now - live.save->frame) / 60.0, 0, 'f', 1);
        footer->setText(f);
    }

    void render()
    {
        shownRevision = sess->liveRevision();
        const nuzlocke::Session::Live live = sess->live();
        QStringList out;

        switch (live.status.state)
        {
        case nuzlocke::LiveState::Searching:
            out << QStringLiteral("Suche den Spielstand im RAM …")
                << QStringLiteral("(Omega Rubin / Alpha Saphir muss laufen und ein Spielstand geladen sein.)");
            break;
        case nuzlocke::LiveState::Live:
            out << QStringLiteral("LIVE – Spielstand bei ") + hex32(live.status.address) +
                       (live.status.ticking ? QStringLiteral(" (Spielzeit läuft)")
                                            : QStringLiteral(" (Titelbild / Spielzeit steht)"));
            break;
        case nuzlocke::LiveState::Lost:
            out << QStringLiteral("VERLOREN – kein Spielstand mehr im RAM (Reset?). Letzter Stand:");
            break;
        }
        if (!live.save)
        {
            text->setPlainText(out.join(QLatin1Char('\n')));
            return;
        }

        const unsigned long long id = currentTitleId();
        const std::string variant = id ? nuzlocke::identifyGame(nuzlocke::oras::titleCode(id)).key : std::string("omegaruby");
        const std::shared_ptr<const nuzlocke::GameData> d =
            live.save->game ? originalData(live.save->game->dataFile(), variant) : nullptr;
        if (!d)
        {
            out << QStringLiteral("Spieldaten fehlen – siehe Log.");
            text->setPlainText(out.join(QLatin1Char('\n')));
            return;
        }
        const nuzlocke::SaveContents s = nuzlocke::readLive(*d, *live.save);
        const nuzlocke::TrainerInfo& t = s.trainer;
        const nuzlocke::NamePair* place = d->mapLocation(s.map);
        const QString where = place && !place->de.empty()
                                  ? QStringLiteral("%1 (Zone %2)").arg(qs(place->de)).arg(s.map)
                                  : QStringLiteral("Zone %1").arg(s.map);
        out << QString();
        out << QStringLiteral("Trainer: %1 · ID %2 · %3 Orden · Spielzeit %4 · %5")
                   .arg(qs(t.name))
                   .arg(t.tid, 5, 10, QLatin1Char('0'))
                   .arg(t.badgeCount)
                   .arg(playTimeText(t.playTime))
                   .arg(where);
        out << QString();
        out << QStringLiteral("Team (%1):").arg(s.party.size());
        for (size_t i = 0; i < s.party.size(); i++)
        {
            const nuzlocke::Pokemon& m = s.party[i];
            QString line = QStringLiteral("  %1  %2 %3")
                               .arg(i + 1)
                               .arg(qs(m.nickname), -12)
                               .arg(speciesName(d.get(), m.species), -13);
            if (m.egg)
                line += QStringLiteral("Ei");
            else
            {
                line += QStringLiteral("Lv %1  KP %2/%3").arg(m.level, 3).arg(m.hp, 3).arg(m.stats[0], 3);
                const QString st = m.hp == 0 ? QStringLiteral("K.O.") : statusText(m.status);
                if (!st.isEmpty())
                    line += QStringLiteral("  ") + st;
            }
            if (i < live.save->partyFromBattle.size() && live.save->partyFromBattle[i])
                line += QStringLiteral("  (Kampf)");
            out << line;
        }

        int boxed = 0;
        for (const nuzlocke::BoxInfo& b : s.boxes)
            for (const auto& m : b.mons)
                boxed += m.has_value();
        const QString current =
            s.currentBox >= 0 && s.currentBox < int(s.boxes.size()) ? qs(s.boxes[s.currentBox].name) : QStringLiteral("?");
        out << QString();
        out << QStringLiteral("Boxen: %1 Pokémon · aktuelle Box: %2").arg(boxed).arg(current);
        if (!s.badSlots.empty())
            out << QStringLiteral("Kaputte Plätze: %1").arg(s.badSlots.size());

        text->setPlainText(out.join(QLatin1Char('\n')));
    }

    nuzlocke::Session* sess = nullptr;
    uint64_t shownRevision = UINT64_MAX;
    QPlainTextEdit* text = nullptr;
    QLabel* footer = nullptr;
};

void showLive(QMainWindow* window)
{
    static QPointer<LiveDialog> dialog;
    if (!dialog)
    {
        dialog = new LiveDialog(window, &session());
        dialog->setAttribute(Qt::WA_DeleteOnClose);
    }
    dialog->show();
    dialog->raise();
    dialog->activateWindow();
}

// Verbindet das gemeinsame QML-PokéHub-Fenster mit Azahar (ORAS)
class AzaharHost final : public QObject, public pokehub::Host
{
public:
    AzaharHost(QMainWindow* parent, Core::System& sys) : QObject(parent), system(sys) {}

    bool emuIsActive() const override { return system.IsPoweredOn(); }
    std::string gameCode() const override
    {
        const unsigned long long id = currentTitleId();
        return id ? nuzlocke::oras::titleCode(id) : std::string();
    }
    nuzlocke::Session* session() const override { return &pokehub3ds::session(); }
    const nuzlocke::GameData* defaultData() const override
    {
        return pokehub3ds::originalData(nuzlocke::orasModule().dataFile(), "omegaruby").get();
    }
    const nuzlocke::GameData* originalData(const std::string& file, const std::string& variant) const override
    {
        return pokehub3ds::originalData(file, variant).get();
    }
    pokehub::DuoOps* duo() const override { return PokeHubDuo::instance(); }
    // Phase 9: Team & Boxen, Run, Verlauf, Begegnungen und Duo – Nachschlagen/Rechner (10)
    // bleiben bis dahin auf der Startseite ausgeblendet (Nico 15.12.2026)
    QVariantMap features() const override
    {
        return {
            {QStringLiteral("team"), true},     {QStringLiteral("history"), true}, {QStringLiteral("run"), true},
            {QStringLiteral("routes"), true},   {QStringLiteral("duo"), true},     {QStringLiteral("pokedex"), false},
            {QStringLiteral("types"), false},   {QStringLiteral("catch"), false},  {QStringLiteral("damage"), false},
        };
    }

private:
    Core::System& system;
};

QString logPath()
{
    return QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("pokehub.log"));
}

// RAM-Dumps landen in <Fork>/fixtures (steht in .gitignore, nie ins Repo – enthält Spielcode). Die .exe liegt in
// <Fork>/build/bin/Release; läuft sie woanders, dann fixtures/ neben der .exe.
QString fixturesDir()
{
    QDir fork(QCoreApplication::applicationDirPath());
    QString path;
    if (fork.cd(QStringLiteral("../../..")) && QDir(fork.filePath(QStringLiteral("src/pokehub3ds"))).exists())
        path = fork.filePath(QStringLiteral("fixtures"));
    else
        path = QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("fixtures"));
    QDir().mkpath(path);
    return path;
}

void showStatus(QMainWindow* window, const QString& text)
{
    window->statusBar()->showMessage(text, 10000);
}

// UI-Thread: Speicher ist schon kopiert (Stand beim Klick) → nach dem Namen fragen, in eigenem Thread schreiben
void saveDump(QMainWindow* window, std::shared_ptr<nuzlocke::ram3ds::Dump> dump, const QString& error)
{
    if (!dump)
    {
        nuzlocke::Log::write("RAM-Dump fehlgeschlagen: " + error.toStdString());
        QMessageBox::warning(window, kAppName, QStringLiteral("RAM-Dump fehlgeschlagen: ") + error);
        return;
    }
    showStatus(window, QString());

    // Nur nach einem Namen fragen – gespeichert wird immer in fixtures/, dort suchen später die Tests
    bool ok = false;
    const QString game = QString::fromStdString(gameName(dump->titleId));
    QString name = QInputDialog::getText(
                       window, QStringLiteral("RAM-Dump speichern"),
                       QStringLiteral("%1 – %2 MB kopiert.\nName, z. B. kampf-start-route102:")
                           .arg(game)
                           .arg(dump->totalBytes() / 1048576),
                       QLineEdit::Normal,
                       QStringLiteral("ram-") + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss")),
                       &ok)
                       .trimmed();
    if (!ok)
        return;
    if (name.endsWith(QStringLiteral(".ram3ds"), Qt::CaseInsensitive))
        name.chop(7);
    // Nur Buchstaben, Ziffern, - und _ → keine Pfade, keine Sonderzeichen im Dateinamen
    name.replace(QRegularExpression(QStringLiteral("[^A-Za-z0-9_-]+")), QStringLiteral("-"));
    if (name.isEmpty() || name == QStringLiteral("-"))
        return;

    const QString path = QDir(fixturesDir()).filePath(name + QStringLiteral(".ram3ds"));
    if (QFile::exists(path) &&
        QMessageBox::question(window, kAppName,
                              QStringLiteral("„%1.ram3ds“ gibt es schon. Überschreiben?").arg(name)) !=
            QMessageBox::Yes)
        return;

    showStatus(window, QStringLiteral("RAM-Dump wird geschrieben …"));
    // Schreiben dauert bei ≈ 100 MB einen Moment → eigener Thread, die Oberfläche bleibt bedienbar. Das Hauptfenster
    // lebt bis zum Programmende, die Rückmeldung läuft wieder im UI-Thread.
    std::thread([window, dump, path, name] {
        std::string err;
        const bool written = nuzlocke::ram3ds::write(path.toStdString(), *dump, &err);
        const QString nativePath = QDir::toNativeSeparators(path);
        QMetaObject::invokeMethod(
            window,
            [window, written, err, nativePath, name] {
                if (written)
                {
                    nuzlocke::Log::write("RAM-Dump gespeichert: " + nativePath.toStdString());
                    showStatus(window, QStringLiteral("RAM-Dump gespeichert: %1.ram3ds").arg(name));
                }
                else
                {
                    nuzlocke::Log::write("RAM-Dump fehlgeschlagen: " + err);
                    showStatus(window, QString());
                    QMessageBox::critical(window, kAppName, QString::fromStdString(err));
                }
            },
            Qt::QueuedConnection);
    }).detach();
}

void startDump(QMainWindow* window, Core::System& system)
{
    if (!system.IsPoweredOn())
    {
        QMessageBox::information(window, kAppName, QStringLiteral("Es läuft gerade kein Spiel."));
        return;
    }
    // Die Kopie macht der Emu-Thread am Ende des nächsten Bilds; das Spiel läuft dabei normal weiter.
    // Ist es pausiert, passiert das erst beim Weiterlaufen.
    const bool requested = requestSnapshot([window](std::shared_ptr<nuzlocke::ram3ds::Dump> dump, std::string error) {
        // Emu-Thread → zurück in den UI-Thread (das Hauptfenster lebt länger als der Emu-Thread)
        QMetaObject::invokeMethod(
            window, [window, dump, error = QString::fromStdString(error)] { saveDump(window, dump, error); },
            Qt::QueuedConnection);
    });
    showStatus(window, requested ? QStringLiteral("RAM-Dump: Speicher wird kopiert …")
                                 : QStringLiteral("RAM-Dump wartet schon auf das nächste Bild (läuft das Spiel?)"));
}

} // namespace

void installQt(QMainWindow* window, Core::System& system)
{
    initPokehub3dsResources();

    // Eigenes 3DS-Spielkarten-Symbol für Hauptfenster, Spielbild und PokéHub-Fenster
    QIcon appIcon;
    for (int size : {16, 32, 48, 256})
        appIcon.addFile(QStringLiteral(":/pokehub3ds/icons/app-%1.png").arg(size), QSize(size, size));
    QApplication::setWindowIcon(appIcon);
    window->setWindowIcon(appIcon);

    // Log zusätzlich nach pokehub.log neben der .exe (einmal pro Programmstart, wird dabei geleert)
    nuzlocke::Log::setFile(QDir::toNativeSeparators(logPath()).toLocal8Bit().toStdString());
    nuzlocke::Log::write("PokéHub 3DS gestartet");

    // Run-Dateien im Azahar-Benutzerordner → im portablen Test-Build automatisch in testspiel/oras/user/pokehub/runs,
    // komplett getrennt vom DS-Programm und von Nicos echtem Spielstand
    const QString runsDir = QDir(QString::fromStdString(FileUtil::GetUserPath(FileUtil::UserPath::UserDir)))
                                .filePath(QStringLiteral("pokehub/runs"));
    QDir().mkpath(runsDir);
    nuzlocke::Log::write("Run-Dateien: " + QDir::toNativeSeparators(runsDir).toStdString());
    session().setRunDir(runsDir.toStdString());
    session().setDataProvider([](const nuzlocke::GameModule& game) {
        const unsigned long long id = currentTitleId();
        std::string variant = id ? nuzlocke::identifyGame(nuzlocke::oras::titleCode(id)).key : std::string();
        if (variant.empty() && game.key() == "oras")
            variant = "omegaruby";
        return originalData(game.dataFile(), variant);
    });
    // Worker vor den statischen Destruktoren sauber stoppen und Run-Stand sichern
    QObject::connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit, [] { session().stop(); });

    install(system);

    // Menü „PokéHub“ vor „Hilfe“ (dem letzten Menü von Azahar)
    QMenuBar* bar = window->menuBar();
    const QList<QAction*> existing = bar->actions();
    auto* menu = new QMenu(QStringLiteral("PokéHub"), bar);
    bar->insertMenu(existing.isEmpty() ? nullptr : existing.last(), menu);

    // PokéHub-Fenster ebenfalls per OpenGL rendern: mit Qt-Standard (Direct3D 11) neben Azahar-OpenGL im selben
    // Prozess blockiert D3D11 auf NVIDIA bis >400 ms pro Frame (7–14 FPS); mit OpenGL läuft es ohne Ruckler (144 Hz).
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);

    // Das gemeinsame PokéHub-Fenster (QML, rechts neben dem Spiel) lädt kurz nach dem Start im Hintergrund vor
    auto* host = new AzaharHost(window, system);
    // Duo (Soul Link mit dem Partner) läuft ab Programmstart im Hintergrund – eigener Speicher im Azahar-Ordner
    const QString duoStore = QDir(QString::fromStdString(FileUtil::GetUserPath(FileUtil::UserPath::UserDir)))
                                 .filePath(QStringLiteral("pokehub/duo.json"));
    PokeHubDuo::start(host, duoStore, host);
    auto* panel = new PokeHubPanel(window, host);
    QTimer::singleShot(1500, panel, &PokeHubPanel::preload);

    QAction* actOpen = menu->addAction(QStringLiteral("PokéHub öffnen"));
    const QKeySequence openKey(Qt::CTRL | Qt::Key_P);
    // Azahar belegt Strg+P standardmäßig mit „Capture Screenshot“ (ApplicationShortcut) → sonst „ambiguous shortcut“
    for (QAction* a : window->findChildren<QAction*>())
    {
        if (a != actOpen && a->shortcut() == openKey)
        {
            a->setShortcut(QKeySequence());
            QObject::connect(a, &QAction::changed, window, [a, openKey] {
                if (a->shortcut() == openKey)
                    a->setShortcut(QKeySequence());
            });
        }
    }
    actOpen->setShortcut(openKey);
    actOpen->setShortcutContext(Qt::ApplicationShortcut);
    QObject::connect(actOpen, &QAction::triggered, panel, &PokeHubPanel::toggle);
    menu->addSeparator();

    QMenu* dev = menu->addMenu(QStringLiteral("Entwickler"));
    QObject::connect(dev->addAction(QStringLiteral("Live-Spielstand…")), &QAction::triggered, window,
                     [window] { showLive(window); });
    QAction* recAct = dev->addAction(QStringLiteral("Mitschnitt (Kampf-Diagnose)"));
    recAct->setCheckable(true);
    QObject::connect(recAct, &QAction::toggled, window, [](bool on) { session().setRecording(on); });
    dev->addSeparator();
    QObject::connect(dev->addAction(QStringLiteral("RAM-Dump speichern…")), &QAction::triggered, window,
                     [window, &system] { startDump(window, system); });
    QObject::connect(dev->addAction(QStringLiteral("Dump-Ordner öffnen")), &QAction::triggered, window,
                     [] { QDesktopServices::openUrl(QUrl::fromLocalFile(fixturesDir())); });
    QObject::connect(dev->addAction(QStringLiteral("Log öffnen")), &QAction::triggered, window,
                     [] { QDesktopServices::openUrl(QUrl::fromLocalFile(logPath())); });

    // Selbsttest ohne Klicks: POKEHUB_TEST_DUMP=<name>@<sekunden> speichert so lange nach dem Start einen Dump
    // fixtures/<name>.ram3ds, ohne Rückfrage (Claude startet das Spiel per Befehlszeile und kann keine Menüs bedienen)
    const QString test = qEnvironmentVariable("POKEHUB_TEST_DUMP");
    if (const qsizetype at = test.lastIndexOf(QLatin1Char('@')); at > 0)
    {
        const QString name = test.left(at);
        const int seconds = test.mid(at + 1).toInt();
        QTimer::singleShot(seconds * 1000, window, [window, name] {
            nuzlocke::Log::write("Test-Dump angefordert: " + name.toStdString());
            requestSnapshot([window, name](std::shared_ptr<nuzlocke::ram3ds::Dump> dump, std::string error) {
                if (!dump)
                {
                    nuzlocke::Log::write("Test-Dump fehlgeschlagen: " + error);
                    return;
                }
                // Emu-Thread → Schreiben in eigenem Thread
                const QString path = QDir(fixturesDir()).filePath(name + QStringLiteral(".ram3ds"));
                std::thread([dump, path] {
                    std::string err;
                    const bool ok = nuzlocke::ram3ds::write(path.toStdString(), *dump, &err);
                    nuzlocke::Log::write(ok ? "Test-Dump gespeichert: " + QDir::toNativeSeparators(path).toStdString()
                                            : "Test-Dump fehlgeschlagen: " + err);
                }).detach();
            });
        });
    }
}

} // namespace pokehub3ds
