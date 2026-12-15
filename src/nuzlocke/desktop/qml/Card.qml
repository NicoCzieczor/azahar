// PokéHub Emu – Karte wie im Hub (.card): leichter Verlauf, feiner Rand.
// kicker = kleine Abschnittsüberschrift in Akzentfarbe (Hub .section-kicker), heading/sub = Titel mit Untertitel.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Rectangle {
    id: card
    default property alias content: inner.data
    property string kicker
    property string heading
    property string sub
    property int padding: Theme.pad

    Layout.fillWidth: true
    implicitHeight: inner.implicitHeight + 2 * padding
    radius: Theme.radius
    border.color: Theme.line
    border.width: 1
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.cardTop }
        GradientStop { position: 1; color: Theme.cardBottom }
    }

    ColumnLayout {
        id: inner
        x: card.padding
        y: card.padding
        width: parent.width - 2 * card.padding
        spacing: 12
        Label {
            Layout.fillWidth: true
            visible: card.kicker !== ""
            text: card.kicker
            font.pixelSize: 11
            font.weight: Font.Black
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.2
            color: Theme.accent
        }
        Label {
            Layout.fillWidth: true
            visible: card.heading !== ""
            text: card.heading
            font.pixelSize: 16
            font.weight: Font.Bold
            color: Theme.text
            wrapMode: Text.WordWrap
        }
        Label {
            Layout.fillWidth: true
            Layout.topMargin: -10
            visible: card.sub !== ""
            text: card.sub
            wrapMode: Text.WordWrap
            font.pixelSize: 12
            color: Theme.muted
        }
    }
}
