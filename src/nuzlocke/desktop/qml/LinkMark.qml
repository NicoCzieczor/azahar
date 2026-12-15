// PokéHub Emu – Soul-Link-Kette: zwei Ringe, überlappend = verknüpft, auseinander = getrennt (wie Android LinkMark).
// kind: pair (Akzent) | shiny (gold) | check/team (orange) | dead | muted | broken (grau, getrennt) | none (leer)
import QtQuick

Item {
    id: mark
    property string kind: "pair"
    property real ring: 11
    implicitWidth: 26
    implicitHeight: 14
    readonly property color tone: kind === "check" || kind === "team" ? Theme.warning
                                 : kind === "shiny" ? Theme.highlight
                                 : kind === "dead" ? Theme.tint(Theme.muted, Theme.deadRed, 0.4)
                                 : kind === "broken" || kind === "muted" ? Theme.muted : Theme.accent
    readonly property bool broken: kind === "broken"
    readonly property real w: broken ? ring * 0.82 : ring
    readonly property real h: ring * 0.72
    readonly property real gap: broken ? 4 : -ring * 0.27
    readonly property real stroke: ring < 10 ? 1.6 : 2
    visible: kind !== "none"
    Repeater {
        model: 2
        Rectangle {
            required property int index
            x: (mark.width - (2 * mark.w + mark.gap)) / 2 + index * (mark.w + mark.gap)
            y: (mark.height - mark.h) / 2
            width: mark.w
            height: mark.h
            radius: mark.h / 2
            color: "transparent"
            border.width: mark.stroke
            border.color: mark.tone
        }
    }
}
