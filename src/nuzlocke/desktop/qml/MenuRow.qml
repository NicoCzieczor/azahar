// PokéHub Emu – ein Eintrag im Menüfenster: Symbol, Name, kurze Beschreibung, Pfeil.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

ItemDelegate {
    id: row
    property url iconSource
    property string title
    property string description

    Layout.fillWidth: true
    implicitHeight: Math.max(Theme.rowHeight, implicitContentHeight + topPadding + bottomPadding)
    leftPadding: Theme.pad
    rightPadding: 10
    topPadding: 12
    bottomPadding: 12

    background: Rectangle {
        color: row.down || row.hovered ? Theme.windowHover : "transparent"
        // Trennlinie zum nächsten Eintrag (nicht beim letzten)
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.pad + 44
            height: 1
            color: Theme.line
            // Trennlinie zum nächsten sichtbaren Eintrag (nicht beim letzten sichtbaren)
            visible: {
                if (!row.parent) return false
                const list = row.parent.children
                let last = null
                for (let i = 0; i < list.length; i++)
                    if (list[i].visible) last = list[i]
                return last !== row
            }
        }
    }

    contentItem: RowLayout {
        spacing: 14

        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: 20
            color: Theme.tint(Theme.window, Theme.accent, 0.14)
            Image {
                anchors.centerIn: parent
                source: row.iconSource
                sourceSize: Qt.size(22, 22)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label {
                Layout.fillWidth: true
                text: row.title
                font.pixelSize: 16
                font.weight: Font.DemiBold
                color: Theme.text
                elide: Label.ElideRight
            }
            Label {
                Layout.fillWidth: true
                text: row.description
                font.pixelSize: 13
                color: Theme.muted
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Label.ElideRight
            }
        }

        Image {
            source: "qrc:/pokehub/icons/chevron.svg"
            sourceSize: Qt.size(18, 18)
            opacity: 0.6
        }
    }
}
