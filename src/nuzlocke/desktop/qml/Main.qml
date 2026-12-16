// PokéHub Emu – das PokéHub-Fenster (handygroß, Hochformat). Aufbau wie eine Handy-App:
// Kopfzeile mit Zurück, darunter ein Seitenstapel (StackView). Das Spiel läuft unabhängig davon weiter.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

ApplicationWindow {
    id: root
    width: 412
    height: 860
    minimumWidth: 340
    minimumHeight: 480
    visible: false
    title: "PokéHub"
    color: Theme.bg
    // Falls das Fenster mitten in einer GPU-Animation ausgeblendet wurde: beim Wiederöffnen sicher sichtbar in der Mitte
    onVisibleChanged: {
        if (visible && stack.currentItem) {
            stack.currentItem.x = 0
            stack.currentItem.opacity = 1
        }
    }

    Material.theme: Material.Dark
    Material.accent: Theme.accent
    Material.background: Theme.bg
    Material.foreground: Theme.text
    Material.primary: Theme.window

    header: ToolBar {
        // Startseite: Kopfzeile verschmilzt mit dem Hintergrund, Unterseiten: abgesetzt wie eine App-Leiste
        Material.background: stack.depth > 1 ? Theme.window : Theme.bg
        Material.elevation: 0
        height: 56

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 0

            ToolButton {
                icon.source: "qrc:/pokehub/icons/back.svg"
                icon.color: Theme.text
                visible: stack.depth > 1
                onClicked: root.back()
                ToolTip.text: "Zurück (Esc)"
                ToolTip.visible: hovered
                ToolTip.delay: 600
            }
            Label {
                Layout.fillWidth: true
                Layout.leftMargin: stack.depth > 1 ? 0 : 12
                // Auf der Startseite steht der Name groß im Inhalt – oben dann nichts doppelt
                text: (stack.currentItem as Page)?.title ?? ""
                font.pixelSize: 19
                font.weight: Font.DemiBold
                elide: Label.ElideRight
                color: Theme.text
            }
            ToolButton {
                icon.source: "qrc:/pokehub/icons/close.svg"
                icon.color: Theme.muted
                onClicked: root.hide()
                ToolTip.text: "Zurück zum Spiel (Strg+P)"
                ToolTip.visible: hovered
                ToolTip.delay: 600
            }
        }
    }

    StackView {
        id: stack
        anchors.fill: parent
        clip: true
        initialItem: HomePage {
            onOpenPage: (key, title, step) => root.openPage(key, { title: title, step: step })
        }
        // Reiner GPU-Slide (XAnimator wie in Qt Quick Basic/StackView – ohne OpacityAnimator, damit nichts auf 0 hängenbleibt):
        // läuft komplett auf dem Render-Thread mit vollen 144 Hz, auch wenn ORAS im Hintergrund mit 300 % Turbo läuft.
        pushEnter: Transition { XAnimator { from: stack.width; to: 0; duration: 220; easing.type: Easing.OutCubic } }
        pushExit: Transition { XAnimator { from: 0; to: -stack.width; duration: 220; easing.type: Easing.OutCubic } }
        popEnter: Transition { XAnimator { from: -stack.width; to: 0; duration: 220; easing.type: Easing.OutCubic } }
        popExit: Transition { XAnimator { from: 0; to: stack.width; duration: 220; easing.type: Easing.OutCubic } }
    }

    // Fertige Seiten; alles andere zeigt den Platzhalter
    readonly property var pages: ({ types: typesPage, pokedex: pokedexPage, pokemon: pokemonPage, catch: catchPage, damage: damagePage,
                                    team: teamPage, history: historyPage, run: runPage, duo: duoPage, routes: routesPage })
    // Häufig geöffnete Seiten (Team, Verlauf …) einmal anlegen und wiederverwenden, statt bei jedem Klick neu zu bauen
    property var cachedPages: ({})
    readonly property var cacheKeys: ["team", "history", "routes", "duo"]
    Component { id: routesPage; RoutesPage { } }
    Component { id: duoPage; DuoPage { } }
    Component { id: runPage; RunPage { } }
    Component { id: teamPage; TeamPage { } }
    Component { id: historyPage; HistoryPage { } }
    Component { id: typesPage; TypesPage { } }
    Component { id: pokedexPage; PokedexPage { } }
    Component { id: pokemonPage; PokemonPage { } }
    Component { id: catchPage; CatchPage { } }
    Component { id: damagePage; DamagePage { } }
    Component { id: placeholder; PlaceholderPage { } }

    // Team-Seite kurz nach dem Start im Hintergrund vorwärmen, damit schon der allererste Klick ohne Ruckler aufgeht
    Timer {
        interval: 400
        running: true
        onTriggered: {
            if (!root.cachedPages.team && (!Hub.features || Hub.features.team !== false)) {
                const inst = teamPage.createObject(stack, { visible: false })
                if (inst) root.cachedPages.team = inst
            }
        }
    }

    // Seite öffnen. props: Eigenschaften der Seite (für Platzhalter: title, step). Auch für Bildschirmfotos aus C++.
    function openPage(key, props) {
        const page = pages[key]
        const customProps = props && !props.step && Object.keys(props).length > 0
        if (page) {
            if (!customProps && cacheKeys.indexOf(key) >= 0) {
                if (!cachedPages[key])
                    cachedPages[key] = page.createObject(stack, { visible: false })
                stack.push(cachedPages[key])
            } else {
                stack.push(page, customProps ? props : {})
            }
        } else {
            stack.push(placeholder, Object.assign({ iconSource: "qrc:/pokehub/icons/" + key + ".svg" }, props || {}))
        }
    }

    // Esc / Maus-Zurücktaste: eine Seite zurück, auf der Startseite zurück zum Spiel.
    // Esc und Strg+P fängt PokeHubPanel (C++) ab – bewusst KEIN QML-Shortcut: Dieses Fenster „gehört“ zum Spielfenster und
    // gilt für Qt deshalb als aktiv, sobald das Spielfenster aktiv ist. Ein Shortcut hier würde Strg+P mit dem Menü im
    // Spielfenster teilen → mehrdeutig → keiner löst aus.
    function back() {
        if (stack.depth > 1)
            stack.pop()
        else
            root.hide()
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.BackButton
        onClicked: root.back()
    }
}
