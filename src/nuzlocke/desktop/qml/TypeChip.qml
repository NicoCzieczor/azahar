// PokéHub Emu – Typ-Plakette: volle Typfarbe mit rundem Symbol, Schrift dunkel auf hellen Typen (Elektro, Eis …).
// Ausgewählt: weißer Ring mit Abstand. Nicht antippbare Plaketten (enabled: false) sind reine Anzeige.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

AbstractButton {
    id: chip
    property int typeId: -1
    property bool selected: false
    property bool small: false

    readonly property color tc: Theme.typeColor(typeId)

    implicitHeight: small ? 30 : 42
    implicitWidth: row.implicitWidth + leftPadding + rightPadding
    leftPadding: small ? 4 : 5
    rightPadding: small ? 11 : 13
    focusPolicy: Qt.NoFocus
    hoverEnabled: enabled

    scale: down ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }

    background: Item {
        // Auswahl: weißer Ring mit kleinem Abstand – sichtbar auf jeder Typfarbe (auch auf dem fast weißen Normal)
        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.text
            visible: chip.selected
        }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: chip.hovered ? Qt.lighter(chip.tc, 1.12) : chip.tc
        }
    }

    contentItem: RowLayout {
        id: row
        spacing: chip.small ? 5 : 7
        TypeIcon {
            typeId: chip.typeId
            size: chip.small ? 22 : 32
        }
        Label {
            Layout.fillWidth: true
            text: chip.text
            font.pixelSize: chip.small ? 12 : 13
            font.weight: Font.Bold
            color: Theme.onColor(chip.tc)
            elide: Text.ElideRight
        }
    }
}
