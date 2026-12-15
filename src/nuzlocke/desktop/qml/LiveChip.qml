// PokéHub Emu – „Live“ / „Kampf läuft“ / „Letzter Stand“ (Team-Seite, Duo)
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Rectangle {
    id: chip
    property bool lost: false
    property bool inBattle: false
    readonly property color dot: lost ? Theme.muted : inBattle ? "#ff7a45" : "#50e880"
    implicitWidth: liveRow.implicitWidth + 16
    implicitHeight: 22
    radius: 11
    color: Theme.tint(Theme.bg, dot, 0.2)
    RowLayout {
        id: liveRow
        anchors.centerIn: parent
        spacing: 5
        Rectangle { implicitWidth: 7; implicitHeight: 7; radius: 3.5; color: chip.dot }
        Label {
            text: chip.lost ? "Letzter Stand" : chip.inBattle ? "Kampf läuft" : "Live"
            font.pixelSize: 11
            font.weight: Font.Bold
            color: Theme.tint(Theme.text, chip.dot, 0.6)
        }
    }
}
