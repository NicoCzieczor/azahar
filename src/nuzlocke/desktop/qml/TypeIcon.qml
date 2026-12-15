// PokéHub Emu – rundes Typ-Symbol (aus der Hub-Grafik Types.png). Solange die Grafik nicht geladen ist
// (erster Start ohne Internet), erscheint ein Kreis in der Typfarbe.
import QtQuick

Item {
    id: icon
    property int typeId: -1
    property real size: 24

    implicitWidth: size
    implicitHeight: size

    readonly property var pos: Theme.typeIcon(typeId)
    readonly property real f: size / 144          // Symbol ist in der Grafik etwa 144 px groß

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.typeColor(icon.typeId)
        visible: sheet.status !== Image.Ready
    }

    Item {
        anchors.fill: parent
        clip: true
        Image {
            id: sheet
            source: Theme.typeSheet
            // Alle Symbole teilen sich dieses eine Bild (gleiche Adresse + Größe → einmal geladen)
            sourceSize: Qt.size(540, 478)
            asynchronous: true
            smooth: true
            mipmap: true
            width: 1080 * icon.f
            height: 956 * icon.f
            x: icon.size / 2 - (icon.pos[0] * 216 + icon.pos[2]) * icon.f
            y: icon.size / 2 - (icon.pos[1] * 239 + icon.pos[3]) * icon.f
        }
    }
}
