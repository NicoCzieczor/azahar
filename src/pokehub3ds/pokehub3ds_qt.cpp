// PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0)

#include "pokehub3ds/pokehub3ds_qt.h"

#include <memory>
#include <string>
#include <thread>

#include <QAction>
#include <QCoreApplication>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QInputDialog>
#include <QMainWindow>
#include <QMenu>
#include <QMenuBar>
#include <QMessageBox>
#include <QMetaObject>
#include <QRegularExpression>
#include <QStatusBar>
#include <QTimer>
#include <QUrl>

#include "core/core.h"
#include "nuzlocke/core/log.h"
#include "nuzlocke/core/ram3ds.h"
#include "pokehub3ds/pokehub3ds.h"

namespace pokehub3ds {

namespace {

const QString kAppName = QStringLiteral("PokéHub 3DS");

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
    // Log zusätzlich nach pokehub.log neben der .exe (einmal pro Programmstart, wird dabei geleert)
    nuzlocke::Log::setFile(QDir::toNativeSeparators(logPath()).toLocal8Bit().toStdString());
    nuzlocke::Log::write("PokéHub 3DS gestartet");

    install(system);

    // Menü „PokéHub“ vor „Hilfe“ (dem letzten Menü von Azahar)
    QMenuBar* bar = window->menuBar();
    const QList<QAction*> existing = bar->actions();
    auto* menu = new QMenu(QStringLiteral("PokéHub"), bar);
    bar->insertMenu(existing.isEmpty() ? nullptr : existing.last(), menu);

    QMenu* dev = menu->addMenu(QStringLiteral("Entwickler"));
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
