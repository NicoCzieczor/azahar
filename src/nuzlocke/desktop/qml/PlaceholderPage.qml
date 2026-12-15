// PokéHub Emu – Platzhalter für Seiten, die erst in späteren Schritten gebaut werden.
// Enthält ein Textfeld, um zu prüfen, dass Tippen hier das Spiel nicht stört.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Page {
    id: page
    property string step
    property url iconSource
    background: Rectangle { color: Theme.bg }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 4 * Theme.pad
        spacing: Theme.gap

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 72
            Layout.preferredHeight: 72
            radius: 36
            color: Theme.tint(Theme.bg, Theme.accent, 0.14)
            Image {
                anchors.centerIn: parent
                source: page.iconSource
                sourceSize: Qt.size(36, 36)
            }
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: page.title
            font.pixelSize: 22
            font.weight: Font.DemiBold
            color: Theme.text
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Diese Seite kommt in Schritt " + page.step + "."
            font.pixelSize: 14
            color: Theme.muted
        }
        TextField {
            Layout.fillWidth: true
            Layout.topMargin: Theme.gap
            placeholderText: "Tipp-Test: hier schreiben"
        }
    }
}
