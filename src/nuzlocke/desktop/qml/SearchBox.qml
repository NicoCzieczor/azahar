// PokéHub Emu – Suchfeld (Pokédex, Fangrate, Pokémon- und Attacken-Suche). Eigener, fester Platzhalter statt des
// Material-Platzhalters (der beim Antippen nach oben rutscht und abgeschnitten wird). ✕ leert das Feld;
// actionText (z. B. „Abbrechen“) zeigt rechts eine zusätzliche Aktion.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Rectangle {
    id: field
    property alias text: input.text
    property string placeholder
    property string actionText
    signal accepted()
    signal action()

    function focusInput() { input.forceActiveFocus() }
    function clear() { input.clear() }

    Layout.fillWidth: true
    implicitHeight: 46
    radius: 23
    color: Theme.surface
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? Theme.accent : Theme.line

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 10
        spacing: 8
        Label {
            text: "⌕"
            font.pixelSize: 20
            color: Theme.muted
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            TextInput {
                id: input
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                font.pixelSize: 15
                color: Theme.text
                selectByMouse: true
                selectionColor: Theme.accent
                selectedTextColor: Theme.accentText
                clip: true
                Keys.onReturnPressed: field.accepted()
                Keys.onEnterPressed: field.accepted()
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: input.text === ""
                text: field.placeholder
                font.pixelSize: 15
                color: Theme.muted
                elide: Text.ElideRight
            }
        }
        Label {
            visible: input.text !== ""
            text: "✕"
            font.pixelSize: 14
            color: clearArea.containsMouse ? Theme.text : Theme.muted
            MouseArea {
                id: clearArea
                anchors.fill: parent
                anchors.margins: -8
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { input.clear(); input.forceActiveFocus() }
            }
        }
        Label {
            visible: field.actionText !== ""
            text: field.actionText
            font.pixelSize: 12
            font.weight: Font.Bold
            color: actionArea.containsMouse ? Theme.text : Theme.muted
            MouseArea {
                id: actionArea
                anchors.fill: parent
                anchors.margins: -8
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: field.action()
            }
        }
    }
}
