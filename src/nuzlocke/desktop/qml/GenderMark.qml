// PokéHub Emu – ♂/♀ (2 = keins)
import QtQuick
import QtQuick.Controls.Material

Label {
    property int gender: 2
    visible: gender !== 2
    text: gender === 1 ? "♀" : "♂"
    font.pixelSize: 14
    font.weight: Font.Bold
    color: gender === 1 ? "#ff7eb0" : "#6cb6ff"
}
