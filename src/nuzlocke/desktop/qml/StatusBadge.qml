// PokéHub Emu – Status-Plakette wie im Spiel (PAR, GIF, K.O., ☠ TOT …)
import QtQuick
import QtQuick.Controls.Material

Rectangle {
    property string label
    visible: label !== ""
    implicitWidth: badgeText.implicitWidth + 10
    implicitHeight: 17
    radius: 5
    color: Theme.tint(Theme.window, Theme.statusColor(label), 0.75)
    Label {
        id: badgeText
        anchors.centerIn: parent
        text: parent.label
        font.pixelSize: 10
        font.weight: Font.Black
        color: "#ffffff"
    }
}
