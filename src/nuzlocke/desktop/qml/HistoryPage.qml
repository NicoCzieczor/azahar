// PokéHub Emu – Verlauf des Runs (Hub.runLog), neueste oben. Gestaltung „Karten“ (Nico, 03.12.2026): jedes wichtige
// Ereignis als Karte mit großem Sprite und farbigem Streifen (Tod rötlich, Bild grau, Orden mit echtem Orden-Bild),
// Kleinkram (Level, Verschwunden, Start …) als schmale Zeile dazwischen. „Wichtig | Alles“: Alles zeigt auch Level-Ups.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Verlauf"
    background: Rectangle { color: Theme.bg }

    property string filter: "important"        // important = ohne Level-Ups, all = alles
    // Nur für Bildschirmfotos: Einträge wie Hub.runLog (scripts/shot.sh … history '{"previewLog":[…]}')
    property var previewLog: null

    // Eintrag: { type, name, sub, species, time (Spielzeit „h:mm“), chapter, badge }
    readonly property var entries: previewLog || Hub.runLog || []
    readonly property var shown: entries.filter(e => page.filter === "all" || e.type !== "level").slice().reverse()
    readonly property var major: ["catch", "starter", "gift", "egg", "hatch", "evolve", "death", "revive", "badge", "missed"]

    function typeColor(t) {
        return t === "catch" || t === "starter" ? "#50e880" : t === "gift" || t === "egg" || t === "hatch" ? Theme.accent
             : t === "evolve" ? "#a78bfa" : t === "death" ? "#e0566a" : t === "missed" ? Theme.warning : t === "revive" ? "#40c8cc"
             : t === "badge" ? "#e8c547" : "#8899cc"
    }
    function typeLabel(t) {
        return ({ start: "Start", catch: "Gefangen", starter: "Starter", gift: "Erhalten", egg: "Ei", hatch: "Geschlüpft",
                  evolve: "Entwickelt", death: "Tot", revive: "Zurückgenommen", badge: "Orden", level: "Level",
                  gone: "Verschwunden", rewind: "Savestate", missed: "Verpasst" })[t] || t
    }

    ListView {
        id: list
        anchors.fill: parent
        topMargin: Theme.pad
        bottomMargin: Theme.pad
        spacing: 8
        clip: true
        cacheBuffer: 400
        boundsBehavior: Flickable.StopAtBounds
        model: page.shown
        ScrollIndicator.vertical: ScrollIndicator { }

        header: Item {
            width: list.width
            height: seg.implicitHeight + 12
            Segmented {
                id: seg
                anchors.horizontalCenter: parent.horizontalCenter
                options: [{ value: "important", text: "Wichtig" }, { value: "all", text: "Alles" }]
                current: page.filter
                onPicked: value => page.filter = value
            }
        }

        delegate: Item {
            id: wrap
            required property var modelData
            width: list.width
            height: item.implicitHeight
            Loader {
                id: item
                x: Theme.pad
                width: parent.width - 2 * Theme.pad
                readonly property var modelData: wrap.modelData
                sourceComponent: page.major.indexOf(wrap.modelData.type) >= 0 ? bigCard : smallRow
            }
        }

        footer: Item {
            width: list.width
            height: page.shown.length === 0 ? emptyLabel.implicitHeight + 48 : 0
            Label {
                id: emptyLabel
                x: Theme.pad
                y: 40
                width: parent.width - 2 * Theme.pad
                visible: page.shown.length === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: Hub.live.state === "live"
                      ? "Noch nichts passiert. Fänge, Tode und Entwicklungen erscheinen hier automatisch."
                      : "Starte dein Spiel und lade den Spielstand – dann erscheint hier, was in deinem Run passiert."
                font.pixelSize: 14
                color: Theme.muted
            }
        }
    }

    // Wichtiges Ereignis als Karte
    Component {
        id: bigCard
        Rectangle {
            id: card
            readonly property var e: parent ? parent.modelData : ({})
            readonly property color tone: page.typeColor(e.type)
            readonly property bool dead: e.type === "death"
            readonly property bool badge: e.type === "badge"
            implicitHeight: Math.max(84, cardRow.implicitHeight + 20)
            radius: 16
            color: dead ? Theme.tint(Theme.window, "#e0566a", 0.16) : Theme.window
            border.color: dead ? Theme.tint(Theme.window, "#e0566a", 0.55) : Theme.line
            Rectangle {
                x: 0; y: 12; width: 4; height: parent.height - 24; radius: 2
                color: card.tone
            }
            RowLayout {
                id: cardRow
                x: 16
                width: parent.width - 28
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Image {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    asynchronous: true
                    smooth: card.badge || (card.e.species > 0 && Theme.smoothSprites)
                    mipmap: card.badge || (card.e.species > 0 && Theme.smoothSprites)
                    sourceSize: !card.badge && card.e.species > 0 && Theme.smoothSprites ? Qt.size(128, 128) : Qt.size(0, 0)
                    fillMode: Image.PreserveAspectFit
                    source: card.badge ? (card.e.badgeImage || "")
                          : card.e.species === undefined ? ""
                          : card.e.species === 0 ? Theme.iconUrl("egg") : Theme.spriteUrl(card.e.species)
                    onStatusChanged: {
                        if (status === Image.Error && !card.badge && card.e.species > 0) {
                            const fb = Theme.spriteFallbackUrl(card.e.species)
                            if (fb !== "" && String(source) !== fb)
                                source = fb
                        }
                    }
                    layer.enabled: card.dead
                    layer.effect: MultiEffect { saturation: -1.0; brightness: -0.1 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: (card.dead ? "☠ " : "") + page.typeLabel(card.e.type).toUpperCase()
                            font.pixelSize: 11
                            font.weight: Font.Black
                            font.letterSpacing: 1
                            color: card.tone
                        }
                        Label {
                            text: card.e.time || ""
                            font.pixelSize: 11
                            font.family: "Consolas"
                            color: Theme.muted
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: card.e.name || ""
                        font.pixelSize: 17
                        font.weight: Font.Bold
                        color: Theme.text
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: card.e.sub || ""
                        visible: text !== ""
                        font.pixelSize: 12
                        color: Theme.muted
                        wrapMode: Text.WordWrap
                    }
                    // Erklärung (falsch entwickelt: woraus, wozu, wer die Sperre auslöst)
                    Label {
                        Layout.fillWidth: true
                        text: card.e.detail || ""
                        visible: text !== ""
                        font.pixelSize: 12
                        color: Theme.text
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    // Kleinkram als schmale Zeile
    Component {
        id: smallRow
        RowLayout {
            id: rowItem
            readonly property var e: parent ? parent.modelData : ({})
            spacing: 8
            Item { Layout.preferredWidth: 6 }
            Rectangle { implicitWidth: 6; implicitHeight: 6; radius: 3; color: page.typeColor(rowItem.e.type) }
            Label {
                Layout.fillWidth: true
                text: page.typeLabel(rowItem.e.type) + ": " + (rowItem.e.name || "") + (rowItem.e.sub ? " · " + rowItem.e.sub : "")
                font.pixelSize: 12
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            Label {
                text: rowItem.e.time || ""
                font.pixelSize: 11
                font.family: "Consolas"
                color: Theme.muted
            }
            Item { Layout.preferredWidth: 6 }
        }
    }
}
