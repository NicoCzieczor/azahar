// PokéHub Emu – Run-Seite (Phase 5): nächster Kampf mit Level-Cap, Orden, Bilanz, alle Story-Kämpfe als Weg, Friedhof.
// Gestaltung „Weg“ (Variante C, Nico 04.12.2026): Kämpfe an einer senkrechten Linie, Orden als große Knoten darauf.
// Der Weg beginnt immer beim nächsten Kampf („Du bist hier“, Nico); Geschafftes eingeklappt darunter.
// Friedhof als Gräberfeld mit kleinen Symbolen.
// Daten: Hub.runPage (Kämpfe aus den Spieldaten, Trainer- und Orden-Bilder als Adresse aus dem Kern).
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Run"
    background: Rectangle { color: Theme.bg }

    // Nur für Bildschirmfotos: Felder wie Hub.runPage, überschreiben die echten (scripts/shot.sh … run '{"previewRunPage":{…}}')
    property var previewRunPage: null

    readonly property var rp: previewRunPage ? Object.assign({}, Hub.runPage || {}, previewRunPage) : (Hub.runPage || ({}))
    readonly property var fights: rp.fights || []
    readonly property int current: rp.next || 0
    readonly property bool allDone: fights.length > 0 && current >= fights.length
    readonly property var next: allDone ? null : fights[current]
    // Weg ab dem nächsten Kampf (Nico: der nächste Kampf steht immer ganz oben); Geschafftes eingeklappt darunter
    readonly property var ahead: fights.slice(Math.min(current, fights.length))
    readonly property var behind: fights.slice(0, Math.min(current, fights.length))
    property bool showDone: false
    readonly property var badges: rp.badges || []
    readonly property var graves: rp.graves || []
    readonly property var goneList: rp.goneList || []
    readonly property string liveState: previewRunPage ? "live" : (Hub.live.state || "none")

    function fightTitle(f) { return f ? f.kind + " " + f.name : "" }
    // Ort, bei Mehrfachkämpfen mit dem Partner an der Seite des Spielers (S2/W2: Rivale in Tessera)
    function fightPlace(f) { return f ? (f.place || "") + (f.partner ? " · mit " + f.partner : "") : "" }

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
            spacing: 0

            HeadCard { Layout.fillWidth: true }

            // ---------- Dein Weg ----------
            SectionHead {
                text: "Dein Weg"
                extra: (page.rp.doneCount !== undefined ? page.rp.doneCount : Math.min(page.current, page.fights.length))
                       + " von " + page.fights.length + " geschafft"
            }
            Item { implicitHeight: 6 }
            // Ab dem nächsten Kampf: oben „Du bist hier“, darunter was noch kommt
            Repeater {
                model: page.ahead
                PathStep {
                    required property var modelData
                    required property int index
                    f: modelData
                    isNext: index === 0
                    // außer der Reihe schon gewonnen (Story-Marker) → grau wie Geschafftes
                    done: index > 0 && modelData.done === true
                    // oben am ersten Knoten ein blaues Stück = davor ist schon etwas geschafft
                    lineTop: index > 0 || page.current > 0
                    topColor: index === 0 ? Theme.accent : Theme.line
                    lineBottom: index < page.ahead.length - 1
                }
            }

            // Geschafft: eingeklappt, auf Tippen als Weg in Spielreihenfolge (blaue Linie, Orden farbig, Trainer grau)
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: page.ahead.length ? 10 : 0
                visible: page.behind.length > 0
                implicitHeight: 48
                radius: 14
                color: doneArea.containsMouse ? Theme.windowHover : Theme.window
                border.color: Theme.line
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14
                    spacing: 10
                    Label { text: "✓"; font.pixelSize: 16; font.weight: Font.Black; color: "#50e880" }
                    Label {
                        Layout.fillWidth: true
                        text: page.behind.length + (page.behind.length === 1 ? " Kampf geschafft" : " Kämpfe geschafft")
                        font.pixelSize: 14
                        color: Theme.text
                    }
                    Label { text: page.showDone ? "zuklappen" : "anzeigen"; font.pixelSize: 13; color: Theme.accent }
                }
                MouseArea {
                    id: doneArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.showDone = !page.showDone
                }
            }
            Item { visible: page.showDone; implicitHeight: 8 }
            Repeater {
                model: page.showDone ? page.behind : []
                PathStep {
                    required property var modelData
                    required property int index
                    f: modelData
                    done: true
                    lineTop: index > 0
                    lineBottom: index < page.behind.length - 1
                    topColor: Theme.accent
                    bottomColor: Theme.accent
                }
            }

            // ---------- Friedhof ----------
            SectionHead {
                text: "Friedhof"
                extra: page.graves.length + " gestorben" + (page.goneList.length ? " · " + page.goneList.length + " verschwunden" : "")
            }
            Item { implicitHeight: 8 }
            Label {
                Layout.fillWidth: true
                visible: page.graves.length + page.goneList.length === 0
                text: page.rp.hasRun ? "Noch niemand gestorben." : "Tote erscheinen hier, sobald dein Run läuft."
                font.pixelSize: 13
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            // Gräberfeld: kleine Symbole wie im Team-Menü, grau; Verschwundene neutral
            Flow {
                id: graveField
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: page.graves.concat(page.goneList.map(g => Object.assign({ gone: true }, g)))
                    Rectangle {
                        id: cell
                        required property var modelData
                        readonly property bool isGone: modelData.gone === true
                        width: Math.floor((graveField.width - 3 * graveField.spacing) / 4)
                        height: cellCol.implicitHeight + 14
                        radius: 12
                        color: isGone ? Theme.window : Theme.tint(Theme.window, "#e0566a", 0.12)
                        border.color: isGone ? Theme.line : Theme.tint(Theme.window, "#e0566a", 0.45)
                        ColumnLayout {
                            id: cellCol
                            x: 4
                            y: 7
                            width: parent.width - 8
                            spacing: 1
                            Image {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 80
                                Layout.preferredHeight: 60
                                smooth: false
                                source: Theme.iconUrl(cell.modelData.species)
                                layer.enabled: true
                                layer.effect: MultiEffect { saturation: -1.0; brightness: -0.1 }
                            }
                            Label {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: cell.modelData.name
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.text
                                wrapMode: Text.WrapAnywhere
                            }
                            Label {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: (cell.isGone ? "weg · " : "☠ ") + "Lv " + cell.modelData.level
                                font.pixelSize: 11
                                color: cell.isGone ? Theme.muted : "#e0566a"
                            }
                            Label {
                                Layout.fillWidth: true
                                visible: !cell.isGone && (cell.modelData.place || "") !== ""
                                horizontalAlignment: Text.AlignHCenter
                                text: cell.modelData.place || ""
                                font.pixelSize: 10
                                color: Theme.muted
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }

    // ================= Bausteine =================

    // Ein Kampf auf dem Weg: links die Linie mit Knoten (Arena = Orden groß auf der Linie), rechts Trainer, Name, Ort, Cap.
    // done: geschafft (Linie blau, Orden farbig, Trainer grau); isNext: „Du bist hier“
    component PathStep: RowLayout {
        id: ps
        property var f: ({})
        property bool done: false
        property bool isNext: false
        property bool lineTop: false
        property bool lineBottom: false
        property color topColor: Theme.line
        property color bottomColor: Theme.line
        readonly property bool gym: f.badge >= 0
        Layout.fillWidth: true
        spacing: 8
        Item {
            Layout.preferredWidth: 44
            Layout.fillHeight: true
            implicitHeight: 60
            Rectangle {
                x: 21; width: 3; y: 0; height: parent.height / 2
                visible: ps.lineTop
                color: ps.topColor
            }
            Rectangle {
                x: 21; width: 3; y: parent.height / 2; height: parent.height / 2
                visible: ps.lineBottom
                color: ps.bottomColor
            }
            Rectangle {
                anchors.centerIn: parent
                visible: !ps.gym
                width: ps.isNext ? 18 : 12
                height: width
                radius: width / 2
                color: ps.done ? Theme.accent : Theme.bg
                border.color: ps.done || ps.isNext ? Theme.accent : Theme.line
                border.width: ps.isNext ? 4 : 2
            }
            Rectangle {
                anchors.centerIn: parent
                visible: ps.gym
                width: 38; height: 38; radius: 19
                color: Theme.window
                border.color: ps.done || ps.isNext ? Theme.accent : Theme.line
                border.width: ps.isNext ? 3 : 2
                Image {
                    anchors.centerIn: parent
                    width: 28; height: 28
                    fillMode: Image.PreserveAspectFit
                    source: ps.gym ? (ps.f.badgeImage || "") : ""
                    layer.enabled: !ps.done
                    layer.effect: MultiEffect { saturation: -1.0; brightness: -0.4 }
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 3
            Layout.bottomMargin: 3
            implicitHeight: stepRow.implicitHeight + 12
            radius: 12
            color: ps.isNext ? Theme.tint(Theme.window, Theme.accent, 0.12) : ps.gym ? Theme.window : Theme.bg
            border.color: ps.isNext ? Theme.accent : ps.gym ? Theme.line : Theme.bg
            border.width: ps.isNext ? 2 : 1
            RowLayout {
                id: stepRow
                x: 6
                width: parent.width - 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Portrait { url: ps.f.sprite || ""; grey: ps.done }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label {
                        visible: ps.isNext
                        text: "DU BIST HIER"
                        font.pixelSize: 10
                        font.weight: Font.Black
                        font.letterSpacing: 1
                        color: Theme.accent
                    }
                    Label {
                        Layout.fillWidth: true
                        text: page.fightTitle(ps.f)
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: ps.done ? Theme.muted : Theme.text
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: page.fightPlace(ps.f) + " · bis Lv " + (ps.f.ace || 0)
                        font.pixelSize: 11
                        color: Theme.muted
                        wrapMode: Text.WordWrap
                    }
                }
                CapChip { cap: ps.f.cap || 0 }
            }
        }
    }

    // Kleine Abschnitts-Überschrift (Hub .section-kicker) mit Zusatz rechts
    component SectionHead: RowLayout {
        property string text
        property string extra
        Layout.fillWidth: true
        Layout.topMargin: 22
        Label {
            Layout.fillWidth: true
            text: parent.text
            font.pixelSize: 11
            font.weight: Font.Black
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.2
            color: Theme.accent
        }
        Label {
            text: parent.extra
            font.pixelSize: 12
            color: Theme.muted
        }
    }

    // Trainer-Bild als Ausschnitt in Originalgröße (Kopf und Oberkörper) – Pixelgrafik bleibt scharf
    component Portrait: Item {
        property string url
        property bool grey: false
        implicitWidth: 48
        implicitHeight: 48
        clip: true
        Image {
            x: -16
            y: -2
            width: 80
            height: 80
            smooth: false
            source: parent.url
            layer.enabled: parent.grey
            layer.effect: MultiEffect { saturation: -1.0; brightness: -0.15 }
        }
    }

    // Level-Cap als kleine Plakette
    component CapChip: Rectangle {
        property int cap
        visible: cap > 0
        implicitWidth: capText.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: Theme.surface
        border.color: Theme.line
        Label {
            id: capText
            anchors.centerIn: parent
            text: "Cap " + parent.cap
            font.pixelSize: 12
            font.weight: Font.Bold
            color: Theme.accent
        }
    }

    // Kopf: nächster Kampf + Cap, Orden, Bilanz
    component HeadCard: Rectangle {
        id: head
        implicitHeight: headCol.implicitHeight + 2 * Theme.pad
        radius: Theme.radius
        border.color: Theme.line
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.cardTop }
            GradientStop { position: 1; color: Theme.cardBottom }
        }
        ColumnLayout {
            id: headCol
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Image {
                    Layout.preferredWidth: 80
                    Layout.preferredHeight: 80
                    visible: page.next !== null
                    smooth: false
                    source: page.next ? (page.next.sprite || "") : ""
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label {
                        text: page.allDone ? "Geschafft" : "Nächster Kampf"
                        font.pixelSize: 11
                        font.weight: Font.Black
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.2
                        color: Theme.accent
                    }
                    Label {
                        Layout.fillWidth: true
                        text: page.allDone ? "Alle Story-Kämpfe gewonnen" : page.fightTitle(page.next)
                        font.pixelSize: 19
                        font.weight: Font.Bold
                        color: Theme.text
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: page.next !== null
                        text: page.next ? page.fightPlace(page.next) + " · Gegner bis Lv " + page.next.ace : ""
                        font.pixelSize: 12
                        color: Theme.muted
                        wrapMode: Text.WordWrap
                    }
                }
                Rectangle {
                    visible: (page.rp.capLevel || 0) > 0
                    implicitWidth: 64
                    implicitHeight: 64
                    radius: 14
                    color: Theme.surface
                    border.color: Theme.line
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -2
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: "LEVEL-CAP"
                            font.pixelSize: 9
                            font.weight: Font.Black
                            font.letterSpacing: 0.8
                            color: Theme.muted
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: page.rp.capLevel || ""
                            font.pixelSize: 26
                            font.weight: Font.Black
                            color: Theme.accent
                        }
                    }
                }
            }
            // Orden in Arenen-Reihenfolge, fehlende grau
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10
                Repeater {
                    model: page.badges
                    Image {
                        required property var modelData
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        fillMode: Image.PreserveAspectFit
                        source: modelData.image || ""
                        layer.enabled: !modelData.earned
                        layer.effect: MultiEffect { saturation: -1.0; brightness: -0.4 }
                    }
                }
            }
            // Bilanz (erst, wenn ein Run läuft)
            RowLayout {
                Layout.fillWidth: true
                visible: page.rp.hasRun === true
                spacing: 8
                Repeater {
                    model: [{ n: page.rp.caught || 0, t: "Pokémon", c: "#50e880" }, { n: page.rp.dead || 0, t: "Tot", c: "#e0566a" },
                            { n: page.rp.gone || 0, t: "Verschwunden", c: Theme.muted }]
                    Rectangle {
                        id: stat
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 54
                        radius: 12
                        color: Theme.surface
                        border.color: Theme.line
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 0
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: stat.modelData.n
                                font.pixelSize: 20
                                font.weight: Font.Black
                                color: stat.modelData.c
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: stat.modelData.t
                                font.pixelSize: 11
                                color: Theme.muted
                            }
                        }
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                visible: page.rp.hasRun !== true
                horizontalAlignment: Text.AlignHCenter
                text: page.liveState === "other" ? "Für " + (Hub.loadedGame.name || "dieses Spiel") + " gibt es die Run-Seite noch nicht."
                    : "Starte dein Spiel und lade den Spielstand – Orden, Fortschritt und Friedhof kommen dann automatisch."
                font.pixelSize: 13
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
        }
    }
}
