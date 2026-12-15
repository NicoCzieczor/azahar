// PokéHub Emu – Begegnungen (Phase 8): Erstbegegnung je Ort und gesperrte Arten (Regeln von Nico und Freund,
// CLAUDE.md 10.1). Alles kommt fertig aus dem Kern (Hub.routes = views::routes), hier nur Darstellung – wie Android
// RoutesPage.kt. Läuft ein Wildkampf, steht oben, ob er als Erstbegegnung zählt. Die App erzwingt nichts.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Begegnungen"
    background: Rectangle { color: Theme.bg }

    property bool showAll: false                // false = kurze Liste (Ort davor, hier, die nächsten 3 offenen)
    property bool showBlocked: false
    property int blockedPick: -1
    property var expanded: ({})                 // Ortsname → aufgeklappt

    readonly property var data: Hub.routes || ({})
    readonly property var rows: data.rows || []
    readonly property int here: data.here !== undefined ? data.here : -1
    readonly property var near: data.near || []
    // Nur für Bildschirmfotos: Markierung „du bist hier“ vorgeben (scripts/shot.sh … routes '{"previewMarker":{…}}')
    property var previewMarker: null
    readonly property var marker: previewMarker || data.hereMarker || null
    // Einträge der Liste: Orte (kurz: data.near, sonst alle) und die Markierung, wenn man in einer Stadt steht
    readonly property var shown: {
        const idx = page.showAll ? rows.map((r, i) => i) : near
        const out = []
        if (marker && marker.after < 0)
            out.push({ marker: true, name: marker.name })
        for (const i of idx) {
            if (rows[i])
                out.push(rows[i])
            if (marker && marker.after === i)
                out.push({ marker: true, name: marker.name })
        }
        return out
    }
    readonly property color caughtGreen: "#4cd07d"
    readonly property color missedRed: "#e0566a"

    function stateText(r) {
        return r.state === "caught" ? (r.before ? "vor der App gefangen" : "gefangen")
             : r.state === "missed" ? (r.result || "verpasst") : "noch keine Begegnung"
    }
    function verdictColor(kind) { return kind === "counts" ? page.caughtGreen : kind === "blocked" ? Theme.warning : Theme.muted }
    // Gesperrte Arten nach Grund (Nico 10.12.): verpasst, tot, Glücksrad, Dupe
    function blockColor(kind) {
        return kind === "missed" ? Theme.warning : kind === "dead" ? page.missedRed : kind === "wheel" ? "#a78bfa" : "#8899cc"
    }
    readonly property var blockKinds: [{ k: "missed", t: "Verpasst" }, { k: "dead", t: "Tot" },
                                       { k: "wheel", t: "Glücksrad" }, { k: "dupe", t: "Dupe" }]

    Flickable {
        anchors.fill: parent
        contentHeight: column.implicitHeight + 2 * Theme.pad
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }

        ColumnLayout {
            id: column
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: 8

            // Kopf: Bilanz, aktueller Ort, laufender Kampf
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: head.implicitHeight + 28
                radius: Theme.radius
                color: Theme.window
                border.color: Theme.line

                ColumnLayout {
                    id: head
                    x: 14
                    y: 14
                    width: parent.width - 28
                    spacing: 8

                    Row {
                        id: stats
                        Layout.fillWidth: true
                        Repeater {
                            model: [{ n: (page.data.counts || {}).caught || 0, t: "gefangen", c: page.caughtGreen },
                                    { n: (page.data.counts || {}).missed || 0, t: "verpasst", c: page.missedRed },
                                    { n: (page.data.counts || {}).open || 0, t: "offen", c: Theme.muted }]
                            delegate: Column {
                                required property var modelData
                                width: stats.width / 3
                                Label {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.n
                                    font.pixelSize: 22
                                    font.weight: Font.Black
                                    color: modelData.c
                                }
                                Label {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.t
                                    font.pixelSize: 11
                                    color: Theme.muted
                                }
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: (page.here >= 0 && page.here < page.rows.length) || !!page.marker
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: page.here >= 0 && page.here < page.rows.length
                              ? "Du bist hier: " + page.rows[page.here].name + " – " + page.stateText(page.rows[page.here])
                              : page.marker ? "Du bist hier: " + page.marker.name : ""
                        font.pixelSize: 13
                        color: Theme.text
                    }
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        visible: !!page.data.battle
                        implicitWidth: verdict.implicitWidth + 24
                        implicitHeight: verdict.implicitHeight + 12
                        radius: 14
                        readonly property color tone: page.verdictColor(page.data.battle ? page.data.battle.kind : "")
                        color: Theme.tint(Theme.window, tone, 0.22)
                        border.color: Theme.tint(Theme.window, tone, 0.7)
                        Label {
                            id: verdict
                            anchors.centerIn: parent
                            text: page.data.battle ? page.data.battle.text : ""
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.text
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: !page.data.hasRun
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: "Starte dein Spiel und lade den Spielstand – dann zählt die App jede Erstbegegnung mit."
                        font.pixelSize: 13
                        color: Theme.muted
                    }
                }
            }

            // Starter
            Rectangle {
                Layout.fillWidth: true
                visible: !!page.data.starter && page.showAll
                implicitHeight: 58
                radius: 12
                color: Theme.window
                border.color: Theme.line
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Label { Layout.fillWidth: true; text: "Starter"; font.pixelSize: 15; font.bold: true; color: Theme.text }
                        Label { text: "gewählt"; font.pixelSize: 12; color: Theme.muted }
                    }
                    MonChip { mon: page.data.starter || ({}) }
                }
            }

            Repeater {
                model: page.shown
                delegate: Loader {
                    required property var modelData
                    Layout.fillWidth: true
                    sourceComponent: modelData.marker ? hereMarker : routeRow
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 2
                visible: page.rows.length > page.near.length
                text: page.showAll ? "▴ Nur die nächsten Orte" : "▾ Alle " + page.rows.length + " Orte anzeigen"
                font.pixelSize: 13
                font.bold: true
                color: Theme.accent
                padding: 6
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.showAll = !page.showAll
                }
            }

            // Gesperrte Arten: eingeklappt, Symbol anklicken zeigt den Grund
            Label {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: (page.data.blocked || []).length > 0
                text: (page.showBlocked ? "▾ " : "▸ ") + "Gesperrte Arten"
                font.pixelSize: 14
                font.bold: true
                color: Theme.accent
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.showBlocked = !page.showBlocked
                }
            }
            Rectangle {
                Layout.fillWidth: true
                visible: page.showBlocked && (page.data.blocked || []).length > 0
                implicitHeight: blockedCol.implicitHeight + 16
                radius: 12
                color: Theme.window
                border.color: Theme.line
                ColumnLayout {
                    id: blockedCol
                    x: 8
                    y: 8
                    width: parent.width - 16
                    spacing: 6
                    Flow {
                        Layout.fillWidth: true
                        spacing: 12
                        Repeater {
                            model: page.blockKinds.filter(x => ((page.data.blockedCounts || {})[x.k] || 0) > 0)
                            delegate: Row {
                                required property var modelData
                                spacing: 5
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: page.blockColor(modelData.k)
                                }
                                Label {
                                    text: modelData.t + " " + (page.data.blockedCounts || {})[modelData.k]
                                    font.pixelSize: 12
                                    color: Theme.text
                                }
                            }
                        }
                    }
                    Label {
                        readonly property var pick: (page.data.blocked || []).find(b => b.species === page.blockedPick)
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: pick ? pick.name + ": " + pick.why + ((pick.covers || []).length ? " · sperrt auch " + pick.covers.join(", ") : "")
                                   : "Je Sperre ein Pokémon – anklicken zeigt Grund und was sie mitsperrt."
                        font.pixelSize: 12
                        color: pick ? Theme.text : Theme.muted
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 2
                        Repeater {
                            model: page.showBlocked ? (page.data.blocked || []) : []
                            delegate: Rectangle {
                                required property var modelData
                                width: 44
                                height: 34
                                radius: 8
                                readonly property color tone: page.blockColor(modelData.kind)
                                color: Theme.tint(Theme.window, tone, modelData.species === page.blockedPick ? 0.45 : 0.2)
                                border.color: Theme.tint(Theme.window, tone, 0.6)
                                MonIcon {
                                    anchors.centerIn: parent
                                    mon: modelData
                                    scaleFactor: 1
                                    grey: true
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.blockedPick = page.blockedPick === modelData.species ? -1 : modelData.species
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Ort in der Liste
    Component {
        id: routeRow
        Rectangle {
            id: row
            readonly property var modelData: parent ? parent.modelData : ({})
            width: parent ? parent.width : 0
            readonly property string st: modelData.state
            readonly property var skipped: modelData.skipped || []
            readonly property bool more: skipped.length > 0 || modelData.later > 0
            readonly property bool open: page.expanded[modelData.name] === true
            readonly property color tone: st === "caught" ? page.caughtGreen : st === "missed" ? page.missedRed : Theme.muted
            implicitHeight: rowCol.implicitHeight + 12
            radius: 12
            color: st === "missed" ? Theme.tint(Theme.window, page.missedRed, 0.10) : Theme.window
            border.color: modelData.here ? Theme.accent : Theme.line
            border.width: modelData.here ? 2 : 1

            MouseArea {
                anchors.fill: parent
                enabled: row.more
                cursorShape: row.more ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    const e = Object.assign({}, page.expanded)
                    e[row.modelData.name] = !row.open
                    page.expanded = e
                }
            }

            ColumnLayout {
                id: rowCol
                x: 12
                y: 6
                width: parent.width - 24
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 44
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        RowLayout {
                            spacing: 8
                            Label {
                                text: row.modelData.name
                                font.pixelSize: 15
                                font.bold: true
                                color: row.st === "open" ? Theme.muted : Theme.text
                            }
                            Label {
                                visible: row.modelData.here
                                text: "DU BIST HIER"
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.accent
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: [page.stateText(row.modelData), row.modelData.time,
                                   row.skipped.length ? row.skipped.length + " übersprungen" : ""].filter(s => !!s).join(" · ")
                            font.pixelSize: 12
                            color: row.st === "open" ? Theme.muted : row.tone
                        }
                    }
                    MonChip {
                        visible: !!row.modelData.mon
                        mon: row.modelData.mon || ({})
                        grey: row.st === "missed" || (!!row.modelData.mon && (row.modelData.mon.fate === "dead" || row.modelData.mon.fate === "gone"))
                    }
                }
                Repeater {
                    model: row.open ? row.skipped : []
                    delegate: RowLayout {
                        required property var modelData
                        spacing: 6
                        MonIcon { mon: modelData; scaleFactor: 1 }
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: modelData.name + " – zählt nicht: " + modelData.why
                            font.pixelSize: 12
                            color: Theme.muted
                        }
                    }
                }
                Label {
                    visible: row.open && row.modelData.later > 0
                    Layout.bottomMargin: 2
                    text: "Danach noch " + row.modelData.later + " Wildkampf" + (row.modelData.later === 1 ? "" : "e") + " (zählen nicht mehr)"
                    font.pixelSize: 12
                    color: Theme.muted
                }
            }
        }
    }

    // „Du bist hier“ zwischen zwei Orten (Stadt ohne wilde Pokémon)
    Component {
        id: hereMarker
        Item {
            id: mk
            readonly property string name: parent && parent.modelData ? parent.modelData.name : ""
            width: parent ? parent.width : 0
            implicitHeight: 28
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; radius: 1; color: Theme.accent }
            Rectangle {
                anchors.centerIn: parent
                implicitWidth: markerText.implicitWidth + 20
                implicitHeight: 24
                radius: 12
                color: Theme.bg
                border.color: Theme.accent
                Label {
                    id: markerText
                    anchors.centerIn: parent
                    text: "● Du bist hier: " + mk.name
                    font.pixelSize: 12
                    font.bold: true
                    color: Theme.accent
                }
            }
        }
    }

    // Pokémon rechts in der Zeile: Name, Level, Symbol; tot ☠
    component MonChip: RowLayout {
        property var mon: ({})
        property bool grey: false
        Layout.fillWidth: false     // Layouts füllen sonst von selbst die Breite – der Name gehört nach rechts
        spacing: 4
        ColumnLayout {
            spacing: 0
            Label {
                Layout.alignment: Qt.AlignRight
                Layout.maximumWidth: 140
                elide: Text.ElideRight
                text: (mon.fate === "dead" ? "☠ " : "") + (mon.nick || "") + (mon.shiny ? " ✦" : "")
                font.pixelSize: 13
                font.bold: true
                color: mon.fate === "dead" ? page.missedRed : Theme.text
            }
            Label {
                Layout.alignment: Qt.AlignRight
                text: "Lv " + (mon.level || 0) + (mon.fate === "gone" ? " · weg" : "")
                font.pixelSize: 11
                color: Theme.muted
            }
        }
        MonIcon { mon: parent.mon; scaleFactor: 1; grey: parent.grey }
    }
}
