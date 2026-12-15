// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0
//
// Das PokéHub-Fenster: handygroße QML-Oberfläche neben dem Spiel (Vorschau dafür, wie es auf Android aussieht).
// Eigenes Fenster statt eingebettet: Das Spielbild von melonDS kann ein natives OpenGL-Fenster sein, das sich mit
// Qt Quick im selben Fenster nicht verträgt. So stören sich beide nicht – und das Spiel läuft beim Öffnen einfach weiter.

#pragma once

#include <QObject>
#include <QPointer>

class QWidget;
class QQmlApplicationEngine;
class QQuickWindow;
namespace pokehub { class Host; }

class PokeHubPanel : public QObject
{
    Q_OBJECT

public:
    PokeHubPanel(QWidget* window, pokehub::Host* host);

    // Einmal im Hintergrund laden, damit das erste Öffnen nicht hakt
    void preload();
    void toggle();
    void open();
    void close();

protected:
    // Esc / Strg+P im PokéHub-Fenster (bekommt nur Tasten, wenn es wirklich den Fokus hat)
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    bool ensureCreated();
    void placeNextToGame();

    QWidget* mainWindow;
    pokehub::Host* host;
    QQmlApplicationEngine* engine = nullptr;
    QPointer<QQuickWindow> quickWindow;
    bool placed = false;
};
