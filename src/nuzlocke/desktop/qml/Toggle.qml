// PokéHub Emu – Ein/Aus-Zeile: Text links, Schalter rechts, alles deckend. Antippen der ganzen Zeile schaltet um.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

AbstractButton {
    id: toggle
    property string label
    property string hint

    checkable: true
    focusPolicy: Qt.NoFocus
    hoverEnabled: true
    Layout.fillWidth: true
    implicitHeight: Math.max(44, texts.implicitHeight + 16)
    leftPadding: 14
    rightPadding: 12

    background: Rectangle {
        radius: 12
        color: toggle.hovered ? Theme.surfaceHover : Theme.surface
    }

    contentItem: RowLayout {
        spacing: 12
        ColumnLayout {
            id: texts
            Layout.fillWidth: true
            spacing: 1
            Label {
                Layout.fillWidth: true
                text: toggle.label
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.text
                wrapMode: Text.WordWrap
            }
            Label {
                Layout.fillWidth: true
                visible: toggle.hint !== ""
                text: toggle.hint
                font.pixelSize: 12
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
        }
        Rectangle {
            implicitWidth: 42
            implicitHeight: 24
            radius: 12
            color: toggle.checked ? Theme.accent : Theme.line
            Behavior on color { ColorAnimation { duration: 120 } }
            Rectangle {
                y: 3
                x: toggle.checked ? parent.width - width - 3 : 3
                width: 18
                height: 18
                radius: 9
                color: toggle.checked ? Theme.accentText : "#c9d2ea"
                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }
    }
}
