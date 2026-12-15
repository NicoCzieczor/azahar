// PokéHub Emu – Auswahlliste im PokéHub-Stil (deckend, rund, kleiner Pfeil).
// options: [{ value, text }], current: gewählter value. label: kleine Beschriftung links im Feld (optional).
import QtQuick
import QtQuick.Controls.Material

ComboBox {
    id: box
    property var options: []
    property var current
    property string label
    signal picked(var value)

    model: options.map(o => o.text)
    currentIndex: Math.max(0, options.findIndex(o => o.value === current))
    onActivated: (i) => picked(options[i].value)

    implicitHeight: 44
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Material.background: Theme.surface
    Material.foreground: Theme.text
    font.pixelSize: 13
    font.weight: Font.Bold

    background: Rectangle {
        radius: 12
        color: box.hovered || box.popup.visible ? Theme.surfaceHover : Theme.surface
        border.color: box.popup.visible ? Theme.accent : Theme.surface
    }
    // Item statt Column: Die Breite des Inhalts darf nicht von box.width abhängen – sonst wächst die Auswahl im Kreis
    // (Textbreite = box.width − 44 → implizite Breite der Auswahl größer → box.width größer …), sobald kein Layout die
    // Breite festhält (z. B. gerade sichtbar geworden). Ergebnis war eine endlose Polish-Schleife (Fangrate Gen 5).
    contentItem: Item {
        implicitHeight: box.label ? 5 + caption.implicitHeight + shown.implicitHeight : shown.implicitHeight
        Label {
            id: caption
            x: 14
            y: 5
            visible: box.label !== ""
            text: box.label
            font.pixelSize: 10
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: Theme.muted
        }
        Label {
            id: shown
            x: 14
            y: box.label ? 5 + caption.implicitHeight : 0
            width: box.width - 44
            height: box.label ? implicitHeight : box.height
            text: box.displayText
            font: box.font
            color: Theme.text
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
    indicator: Label {
        x: box.width - width - 14
        anchors.verticalCenter: parent.verticalCenter
        text: "▾"
        font.pixelSize: 14
        color: Theme.muted
    }
}
