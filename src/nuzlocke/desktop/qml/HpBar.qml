// PokéHub Emu – KP-Balken mit Zahlen darunter (rechts)
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

ColumnLayout {
    id: hpBar
    property var mon: ({})
    readonly property real ratio: mon.maxHp > 0 ? Math.max(0, Math.min(1, mon.hp / mon.maxHp)) : 0
    spacing: 3
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Label {
            text: "KP"
            font.pixelSize: 10
            font.weight: Font.Black
            color: Theme.muted
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theme.tint(Theme.bg, "#000000", 0.25)
            border.color: Theme.line
            border.width: 1
            Rectangle {
                x: 1; y: 1
                height: parent.height - 2
                width: Math.max(hpBar.ratio > 0 ? 4 : 0, (parent.width - 2) * hpBar.ratio)
                radius: 3
                color: Theme.hpColor(hpBar.ratio * 100)
            }
        }
    }
    Label {
        Layout.alignment: Qt.AlignRight
        text: (hpBar.mon.hp ?? 0) + " / " + (hpBar.mon.maxHp ?? 0)
        font.pixelSize: 12
        font.weight: Font.Bold
        font.family: "Consolas"
        color: hpBar.mon.fainted ? Theme.tint(Theme.window, Theme.faintRed, 0.9) : Theme.text
    }
}
