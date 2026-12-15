// PokéHub Emu – eine Wirkungsstufe: „×2 Schwach“ und die betroffenen Typen (Typen-Seite, Pokédex)
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

RowLayout {
    id: row
    property real mult: 1
    property string label
    property var list: []

    function multText(m) { return m >= 4 ? "×4" : m >= 2 ? "×2" : m >= 1 ? "×1" : m >= 0.5 ? "×½" : m > 0 ? "×¼" : "×0" }

    Layout.fillWidth: true
    visible: list.length > 0
    spacing: 12

    Label {
        Layout.preferredWidth: 36
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 1
        text: row.multText(row.mult)
        font.pixelSize: 18
        font.weight: Font.Black
        color: Theme.multColor(row.mult)
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        Label {
            text: row.label
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: Theme.multColor(row.mult)
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: row.list
                TypeChip {
                    required property var modelData
                    small: true
                    enabled: false   // nur Anzeige
                    typeId: modelData
                    text: Hub.types[modelData] ? Hub.types[modelData].de : ""
                }
            }
        }
    }
}
