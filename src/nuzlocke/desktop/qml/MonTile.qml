// PokéHub Emu – Kachel wie im Team-Menü des Spiels (Team-Seite, Duo): Symbol, Name, Level, Status, KP-Balken.
// Im Kampf kommen die Werte aus der Kampf-Kopie (Rand in Akzentfarbe). Tot laut Run: dunkel, „Gestorben mit Lv …“.
// Duo: unten links klein der Partner (Kette golden = Shiny-Link), Soul-Link-Hinweis als Schildchen auf dem oberen Rand.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

AbstractButton {
    id: tile
    property var mon: ({})
    property var death: undefined      // { level } = tot laut Run (bleibt auch nach dem Heilen)
    property int capLevel: -1          // Level-Cap des nächsten Kampfes (-1 = keiner) → Level orange mit ▲
    property var mark: undefined       // Soul Link: { kind, text } aus Hub.duoLinks.marks
    property var partners: []          // Duo: Partner aus Hub.duoLinks.partners (Shiny-Ziel hat zwei)

    readonly property bool fainted: mon.fainted === true
    readonly property bool dead: death !== undefined && death !== null
    readonly property bool marked: mark !== undefined && mark !== null && !dead
    readonly property bool hasPartners: partners !== undefined && partners !== null && partners.length > 0 && !dead

    Layout.fillWidth: true
    Layout.preferredWidth: 1   // beide Spalten gleich breit
    implicitHeight: 112
    hoverEnabled: true

    background: Rectangle {
        radius: 14
        border.width: (tile.mon.fromBattle || tile.marked) && !tile.dead ? 2 : 1
        border.color: tile.dead ? Theme.tint(Theme.window, Theme.deadRed, 0.7)
                    : tile.fainted ? Theme.tint(Theme.window, Theme.faintRed, 0.55)
                    : tile.mon.fromBattle ? Theme.accent
                    : tile.marked ? Theme.warning
                    : tile.hovered ? Theme.tint(Theme.line, Theme.accent, 0.3) : Theme.line
        gradient: Gradient {
            GradientStop { position: 0; color: tile.dead ? Theme.tint(Theme.cardTop, "#000000", 0.45)
                                                : tile.fainted ? Theme.tint(Theme.cardTop, Theme.faintRed, 0.20) : tile.down ? Theme.windowHover : Theme.cardTop }
            GradientStop { position: 1; color: tile.dead ? Theme.tint(Theme.cardBottom, "#000000", 0.45)
                                                : tile.fainted ? Theme.tint(Theme.cardBottom, Theme.faintRed, 0.12) : Theme.cardBottom }
        }
    }

    contentItem: Item {
        // Symbol auf einem Kreis (wie der Ball hinter dem Symbol im Spiel)
        Rectangle {
            x: 10; y: 12
            width: 50; height: 50; radius: 25
            color: tile.dead ? Theme.tint(Theme.window, "#000000", 0.3)
                 : Theme.tint(Theme.window, tile.fainted ? Theme.faintRed : Theme.accent, 0.12)
        }
        MonIcon {
            x: -5; y: 7
            mon: tile.mon
            scaleFactor: 2
            grey: tile.fainted || tile.dead
        }

        // Name, Geschlecht, Level, Status
        ColumnLayout {
            x: 68; y: 14
            width: tile.width - x - 10
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Label {
                    Layout.fillWidth: true
                    text: tile.mon.nick || ""
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: tile.fainted || tile.dead ? Theme.muted : Theme.text
                    wrapMode: Text.WrapAnywhere
                }
                GenderMark { gender: tile.mon.egg ? 2 : tile.mon.gender }
            }
            RowLayout {
                spacing: 6
                visible: !tile.mon.egg
                Label {
                    // Über dem Level-Cap: Level orange mit Pfeil (Nico: Cap-Info direkt am Pokémon)
                    readonly property bool overCap: !tile.dead && tile.capLevel >= 0 && tile.mon.level > tile.capLevel
                    text: "Lv " + tile.mon.level + (overCap ? " ▲" : "")
                    font.pixelSize: 12
                    font.weight: overCap ? Font.Bold : Font.DemiBold
                    color: overCap ? Theme.warning : Theme.muted
                }
                Label {
                    visible: tile.mon.shiny === true
                    text: "✦"
                    font.pixelSize: 12
                    color: Theme.highlight
                }
                StatusBadge { label: tile.dead ? "☠ TOT" : tile.fainted ? "K.O." : (tile.mon.status || "") }
            }
        }

        // KP-Balken über die ganze Breite – bei Toten stattdessen, mit welchem Level sie gestorben sind
        // (nach dem Pokémon-Center wären die KP sonst wieder voll)
        HpBar {
            visible: !tile.mon.egg && !tile.dead
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            mon: tile.mon
        }
        // Duo: links neben den KP-Zahlen klein der Partner
        Row {
            visible: tile.hasPartners
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.bottomMargin: 5
            LinkMark {
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 10; ring: 8
                kind: tile.hasPartners && tile.partners.some(p => p.link === "shiny") ? "shiny" : "muted"
            }
            Repeater {
                model: tile.hasPartners ? tile.partners : []
                delegate: Item {
                    required property var modelData
                    width: 30; height: 22
                    clip: true
                    MonIcon {
                        anchors.centerIn: parent
                        mon: parent.modelData
                        scaleFactor: 1
                        grey: parent.modelData.dead === true
                    }
                }
            }
        }
        Label {
            visible: tile.dead
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 12
            text: tile.dead ? "Gestorben mit Lv " + tile.death.level : ""
            font.pixelSize: 12
            font.italic: true
            color: Theme.tint(Theme.muted, Theme.deadRed, 0.35)
            wrapMode: Text.WordWrap
        }
    }

    // Soul Link: Hinweis auf dem oberen Rand (Nico: sonst merkt man ohne Paare-Ansicht nicht, dass der Partner fehlt)
    Rectangle {
        visible: tile.marked
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: -9
        z: 2
        implicitWidth: markText.implicitWidth + 16
        implicitHeight: 18
        radius: 9
        color: Theme.tint(Theme.window, Theme.warning, 0.28)
        border.width: 1
        border.color: Theme.warning
        Label {
            id: markText
            anchors.centerIn: parent
            text: tile.marked ? tile.mark.text : ""
            font.pixelSize: 10
            font.weight: Font.Bold
            color: Theme.tint(Qt.color(Theme.text), Theme.warning, 0.55)
        }
    }
}
