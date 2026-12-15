// PokéHub Emu – Zahl mit − und + (Level, Runde). Gedrückt halten zählt schnell weiter.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Rectangle {
    id: stepper
    property string label
    property int value: 1
    property int from: 1
    property int to: 100
    property int step: 1               // z. B. 4 bei EVs
    property bool signedValue: false     // Stufen: „+2“ statt „2“
    signal edited(int value)

    function set(v) { edited(Math.max(from, Math.min(to, v))) }

    Layout.fillWidth: true
    implicitHeight: 66
    radius: 12
    color: Theme.surface

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 2
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: stepper.label
            font.pixelSize: 10
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 0.6
            color: Theme.muted
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            StepButton { text: "−"; enabled: stepper.value > stepper.from; onClicked: stepper.set(stepper.value - stepper.step) }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: stepper.value > 0 && stepper.signedValue ? "+" + stepper.value : stepper.value
                font.pixelSize: 18
                font.weight: Font.Black
                color: Theme.text
            }
            StepButton { text: "+"; enabled: stepper.value < stepper.to; onClicked: stepper.set(stepper.value + stepper.step) }
        }
    }

    component StepButton: AbstractButton {
        id: button
        implicitWidth: 32
        implicitHeight: 32
        autoRepeat: true
        focusPolicy: Qt.NoFocus
        hoverEnabled: true
        background: Rectangle {
            radius: 16
            color: button.down ? Theme.line : button.hovered ? Theme.surfaceHover : Theme.cardBottom
        }
        contentItem: Label {
            text: button.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 18
            font.weight: Font.Bold
            color: button.enabled ? Theme.text : Theme.line
        }
    }
}
