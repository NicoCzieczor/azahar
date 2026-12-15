// PokéHub Emu – „Menüfenster“: abgerundete Karte, Einträge untereinander mit feiner Trennlinie.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    default property alias rows: list.data

    implicitHeight: list.implicitHeight
    radius: Theme.radius
    color: Theme.window
    border.color: Theme.line
    border.width: 1
    clip: true

    ColumnLayout {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0
    }
}
