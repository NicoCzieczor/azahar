// PokéHub Emu – Umschalter aus einem Stück (Formen, Attacken-Reiter, ♂/♀): gewählter Teil in Akzentfarbe, alles deckend.
// options: [{ value, text }], current: gewählter value.
// fill: true = volle Breite, Platz nach Textlänge verteilt. maxWidth: passt der Umschalter nicht hinein (Burmy: drei lange
// Namen), werden die Teile gleich breit und schmaler statt über den Rand zu ragen.
import QtQuick
import QtQuick.Controls.Material

Rectangle {
    id: seg
    property var options: []
    property var current
    property bool fill: false
    property real maxWidth: 0
    property int partMinWidth: 96
    signal picked(var value)

    FontMetrics {
        id: metrics
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    function naturalPart(text) { return Math.max(partMinWidth, Math.ceil(metrics.advanceWidth(text)) + 28) }
    readonly property real naturalWidth: options.reduce((sum, o) => sum + naturalPart(o.text), 0) + 8
    readonly property bool squeeze: !fill && maxWidth > 0 && naturalWidth > maxWidth
    // Auch gleich breit noch zu eng – ein Text würde abgeschnitten (Kyurem: „Schwarzes Kyurem“) → Seite nimmt eine Liste
    readonly property bool elides: squeeze && options.some(o => Math.ceil(metrics.advanceWidth(o.text)) + 8 > (maxWidth - 8) / options.length)

    implicitHeight: 38
    implicitWidth: fill ? 0 : squeeze ? maxWidth : naturalWidth
    radius: height / 2
    color: Theme.surface
    border.color: Theme.line

    Row {
        id: row
        x: 4
        y: 4
        width: seg.width - 8
        Repeater {
            model: seg.options
            AbstractButton {
                id: part
                required property var modelData
                readonly property bool on: modelData.value === seg.current
                // volle Breite: Platz nach Textlänge verteilen; zu eng (squeeze): gleich breit; sonst natürliche Breite
                width: seg.fill ? row.width * seg.naturalPart(modelData.text) / Math.max(1, seg.naturalWidth - 8)
                     : seg.squeeze ? row.width / Math.max(1, seg.options.length) : seg.naturalPart(modelData.text)
                height: seg.height - 8
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                onClicked: seg.picked(modelData.value)
                background: Rectangle {
                    radius: height / 2
                    color: part.on ? Theme.accent : part.hovered ? Theme.surfaceHover : Theme.surface
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                contentItem: Label {
                    text: part.modelData.text
                    leftPadding: seg.squeeze ? 4 : 0
                    rightPadding: seg.squeeze ? 4 : 0
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    font: metrics.font
                    color: part.on ? Theme.accentText : Theme.muted
                }
            }
        }
    }
}
