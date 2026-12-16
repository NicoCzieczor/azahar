// PokéHub Emu – Team & Boxen live aus dem Spiel (Hub.live). Aufbau wie das Team-Menü in Platin: 2 × 3 Kacheln mit
// Symbol, Name, Level und KP-Balken – alle sechs auf einen Blick. Antippen zeigt die Details (Schublade von unten).
// Im Kampf kommen die Werte aus der Kampf-Kopie des Spiels (Rand in Akzentfarbe, oben „Kampf läuft“).
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Team"
    background: Rectangle { color: Theme.bg }

    property string view: "team"
    property int box: -1                       // -1 = die Box, die im Spiel gerade offen ist

    readonly property var live: Hub.live
    readonly property string liveState: live.state || "none"
    readonly property bool showData: (liveState === "live" || liveState === "lost") && live.party !== undefined
    readonly property int boxCount: live.boxNames ? live.boxNames.length : 0
    readonly property int shownBox: box >= 0 ? box : (live.currentBox || 0)
    readonly property var boxMons: (Hub.liveRevision, Hub.revision, page.view === "boxes" ? Hub.liveBox(page.shownBox) : [])

    // Run-Zustand (Hub.run): Tote (Schlüssel → { level, time }) und Level-Cap { level, name, final, over: [{ nick, level }] }.
    // previewRun: nur für Bildschirmfotos (scripts/shot.sh … team '{"previewRun":{…}}')
    property var previewRun: null
    readonly property var run: previewRun || Hub.run || ({})
    function deathOf(mon) { return mon && page.run.dead ? page.run.dead[mon.key] : undefined }
    readonly property var duoLinks: Hub.duoLinks

    StackView.onDeactivated: detail.close()

    // ── Kein Stand: kurzer Hinweis statt leerer Seite ──
    ColumnLayout {
        visible: !page.showData
        anchors.centerIn: parent
        width: parent.width - 4 * Theme.pad
        spacing: Theme.gap
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 72
            Layout.preferredHeight: 72
            radius: 36
            color: Theme.tint(Theme.bg, Theme.accent, 0.14)
            Image {
                anchors.centerIn: parent
                source: "qrc:/pokehub/icons/team.svg"
                sourceSize: Qt.size(36, 36)
            }
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: page.liveState === "other" ? "Noch nicht unterstützt"
                : page.liveState === "search" ? "Suche deinen Spielstand …" : "Kein Spiel läuft"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            color: Theme.text
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: page.liveState === "other"
                  ? "Geladen ist <b>" + (Hub.loadedGame.name || "ein anderes Spiel") + "</b> – dafür gibt es Team und Boxen noch nicht."
                : page.liveState === "search"
                  ? "Lade deinen Spielstand im Spiel („Weiter“). Das Team erscheint, sobald mindestens ein Pokémon dabei ist."
                  : "Starte " + Hub.gameName + " und lade deinen Spielstand – dann erscheint dein Team hier, live."
            font.pixelSize: 14
            color: Theme.muted
        }
    }

    // ── Team / Boxen ──
    Flickable {
        visible: page.showData
        anchors.fill: parent
        contentHeight: column.implicitHeight + 2 * Theme.pad
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }

        ColumnLayout {
            id: column
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: Theme.gap

            Segmented {
                Layout.alignment: Qt.AlignHCenter
                options: [{ value: "team", text: "Team" }, { value: "boxes", text: "Boxen" }]
                current: page.view
                onPicked: value => page.view = value
            }

            // Wer, wie viele Orden, live / im Kampf / letzter Stand
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8
                Label {
                    text: page.live.trainer ? page.live.trainer.name + " · " + page.live.trainer.badges + " Orden"
                                              + (page.live.location ? " · " + page.live.location : "") : ""
                    font.pixelSize: 13
                    color: Theme.muted
                }
                Rectangle {
                    id: liveChip
                    readonly property color dot: page.liveState === "lost" ? Theme.muted : page.live.inBattle ? "#ff7a45" : "#50e880"
                    implicitWidth: liveRow.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: Theme.tint(Theme.bg, dot, 0.2)
                    RowLayout {
                        id: liveRow
                        anchors.centerIn: parent
                        spacing: 5
                        Rectangle { implicitWidth: 7; implicitHeight: 7; radius: 3.5; color: liveChip.dot }
                        Label {
                            text: page.liveState === "lost" ? "Letzter Stand" : page.live.inBattle ? "Kampf läuft" : "Live"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.tint(Theme.text, liveChip.dot, 0.6)
                        }
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                visible: page.liveState === "lost"
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Der Spielstand ist gerade nicht lesbar (Titelbild, Reset?). Angezeigt wird der letzte Stand."
                font.pixelSize: 12
                color: Theme.muted
            }

            // Level-Cap des nächsten Kampfes; Warnung, wenn ein Team-Pokémon drüber ist
            Rectangle {
                id: capBox
                readonly property var cap: page.run.cap
                readonly property bool over: cap !== undefined && cap.over && cap.over.length > 0
                readonly property color tone: over ? "#ff9944" : Theme.accent
                visible: page.view === "team" && cap !== undefined
                Layout.fillWidth: true
                implicitHeight: capColumn.implicitHeight + 16
                radius: 12
                color: Theme.tint(Theme.window, tone, over ? 0.16 : 0.08)
                border.color: Theme.tint(Theme.window, tone, over ? 0.6 : 0.3)
                ColumnLayout {
                    id: capColumn
                    x: 12; y: 8
                    width: parent.width - 24
                    spacing: 2
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        textFormat: Text.StyledText
                        text: capBox.cap ? "Level-Cap <b>" + capBox.cap.level + "</b> · " + capBox.cap.name
                                                  + (capBox.cap.final && capBox.cap.name.indexOf("Champ") < 0 ? " (Top Vier)" : "") : ""
                        font.pixelSize: 13
                        color: Theme.text
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: capBox.over
                        wrapMode: Text.WordWrap
                        text: capBox.over ? "▲ " + capBox.cap.over.length + (capBox.cap.over.length === 1 ? " Pokémon ist" : " Pokémon sind")
                                            + " drüber" : ""
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: "#ffb37a"
                    }
                }
            }

            // Team: 2 × 3 Kacheln
            GridLayout {
                visible: page.view === "team"
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 10
                rowSpacing: 10
                Repeater {
                    model: page.live.party || []
                    delegate: MonTile {
                        required property var modelData
                        mon: modelData
                        death: page.deathOf(modelData)
                        capLevel: page.run.cap !== undefined ? page.run.cap.level : -1
                        // Duo: Soul-Link-Hinweis („Kein Partner“ …) – nur in einer Session mit Partner
                        mark: page.duoLinks && page.duoLinks.marks ? page.duoLinks.marks[modelData.key] : undefined
                        onClicked: detail.show(modelData)
                    }
                }
            }

            // Boxen: Name mit Pfeilen, 6 × 5 Plätze
            RowLayout {
                visible: page.view === "boxes"
                Layout.fillWidth: true
                spacing: 8
                RoundButton {
                    text: "‹"
                    font.pixelSize: 22
                    flat: true
                    onClicked: page.box = (page.shownBox + page.boxCount - 1) % Math.max(1, page.boxCount)
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: page.live.boxNames ? page.live.boxNames[page.shownBox] || "" : ""
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: Theme.text
                    wrapMode: Text.WordWrap
                }
                RoundButton {
                    text: "›"
                    font.pixelSize: 22
                    flat: true
                    onClicked: page.box = (page.shownBox + 1) % Math.max(1, page.boxCount)
                }
            }
            GridLayout {
                visible: page.view === "boxes"
                Layout.fillWidth: true
                columns: 6
                columnSpacing: 6
                rowSpacing: 6
                Repeater {
                    model: page.boxMons
                    delegate: BoxCell {
                        required property var modelData
                        mon: modelData
                        onClicked: if (modelData) detail.show(modelData)
                    }
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Boxen: " + (page.live.boxed || 0) + " Pokémon · Pension: "
                      + (page.live.daycare && page.live.daycare.length
                         ? page.live.daycare.map(m => m.nick + " Lv " + m.levelNow).join(", ") : "leer")
                font.pixelSize: 12
                color: Theme.muted
            }
        }
    }

    // ── Platz in einer Box ──
    component BoxCell: AbstractButton {
        id: cell
        property var mon: null
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 52
        hoverEnabled: mon !== null
        background: Rectangle {
            radius: 10
            color: cell.mon ? (cell.down ? Theme.windowHover : Theme.surface) : Theme.tint(Theme.bg, Theme.window, 0.6)
            border.color: cell.mon && cell.hovered ? Theme.tint(Theme.line, Theme.accent, 0.4) : Theme.line
            border.width: 1
        }
        contentItem: Item {
            MonIcon {
                visible: cell.mon !== null
                anchors.centerIn: parent
                mon: cell.mon || ({})
                scaleFactor: 1
            }
        }
    }

    // ── Details (Schublade von unten) ──
    // Popup an der Seite ausgerichtet (Kopfzeile mit „Zurück“ bleibt sichtbar). Bewusst kein Drawer und nicht an der
    // Overlay-Ebene: deren Größe stimmt erst, wenn das Fenster sichtbar ist (im Foto-Modus 0 × 0 gesehen).
    Popup {
        id: detail
        property var mon: null
        function show(m) { mon = m; detailFlick.contentY = 0; open() }

        // Popup selbst bleibt fest am unteren Rand (y-Bindung nie animieren, sonst öffnet die Schublade unsichtbar
        // außerhalb des Bildes – Nicos Fehler 03.12.2026). Statt NumberAnimation auf dem GUI-Thread gleitet das innere
        // Blatt per GPU-YAnimator auf dem Render-Thread mit vollen 144 FPS (auch bei 300 % Turbo in Azahar).
        width: page.width
        height: Math.min(page.height * 0.88, detailColumn.implicitHeight + 2 * Theme.pad + 8)
        x: 0
        y: page.height - height
        padding: 0
        clip: true
        modal: true
        dim: false   // kein halbtransparenter Schleier (Nico: nichts halbtransparent); Tippen daneben schließt trotzdem
        background: null
        onAboutToShow: detailSheet.y = detail.height > 0 ? detail.height : page.height * 0.6
        onOpened: detailSheet.y = 0
        enter: Transition {
            YAnimator {
                target: detailSheet
                from: detail.height > 0 ? detail.height : page.height * 0.6
                to: 0
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        exit: Transition {
            YAnimator {
                target: detailSheet
                from: 0
                to: detail.height
                duration: 140
                easing.type: Easing.InCubic
            }
        }

        contentItem: Item {
            Rectangle {
                id: detailSheet
                width: parent.width
                height: parent.height
                color: Theme.window
                topLeftRadius: 20
                topRightRadius: 20
                border.color: Theme.tint(Theme.line, Theme.accent, 0.4)   // klar abgesetzt, ohne Schleier dahinter
                border.width: 1

                Flickable {
                    id: detailFlick
                    anchors.fill: parent
                    contentHeight: detailColumn.implicitHeight + 2 * Theme.pad
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    ScrollIndicator.vertical: ScrollIndicator { }

            ColumnLayout {
                id: detailColumn
                readonly property var m: detail.mon || ({})
                x: Theme.pad
                y: Theme.pad
                width: parent.width - 2 * Theme.pad
                spacing: Theme.gap

                // Griff
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: -6
                    implicitWidth: 40; implicitHeight: 4; radius: 2
                    color: Theme.line
                }

                // Kopf: großes Sprite, Name, Art, Typen
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Image {
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: 96
                        asynchronous: true
                        source: detailColumn.m.egg ? "" : Theme.spriteUrl(detailColumn.m.sprite, detailColumn.m.female)
                        sourceSize: Theme.smoothSprites ? Qt.size(192, 192) : Qt.size(0, 0)
                        smooth: Theme.smoothSprites
                        mipmap: Theme.smoothSprites
                        fillMode: Image.PreserveAspectFit
                        onStatusChanged: {
                            if (status === Image.Error && !detailColumn.m.egg) {
                                const fb = Theme.spriteFallbackUrl(detailColumn.m.sprite, detailColumn.m.female)
                                if (fb !== "" && String(source) !== fb)
                                    source = fb
                            }
                        }
                        layer.enabled: detailColumn.m.fainted === true || page.deathOf(detailColumn.m) !== undefined
                        layer.effect: MultiEffect { saturation: -1.0; brightness: -0.15 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Label {
                                Layout.fillWidth: true
                                text: detailColumn.m.nick || ""
                                font.pixelSize: 20
                                font.weight: Font.Bold
                                color: Theme.text
                                wrapMode: Text.WrapAnywhere
                            }
                            GenderMark { gender: detailColumn.m.egg ? 2 : (detailColumn.m.gender ?? 2) }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: detailColumn.m.egg ? "Ei" : (detailColumn.m.name || "")
                                  + (detailColumn.m.formName ? " (" + detailColumn.m.formName + ")" : "")
                                  + " · Lv " + detailColumn.m.level + (detailColumn.m.shiny ? "  ✦" : "")
                            font.pixelSize: 13
                            color: Theme.muted
                            wrapMode: Text.WordWrap
                        }
                        Flow {
                            Layout.fillWidth: true
                            visible: !detailColumn.m.egg
                            spacing: 6
                            Repeater {
                                model: detailColumn.m.types || []
                                TypeChip {
                                    required property var modelData
                                    enabled: false
                                    small: true
                                    typeId: modelData
                                    text: Hub.types[modelData] ? Hub.types[modelData].de : "???"
                                }
                            }
                        }
                    }
                }

                // Tot laut Run: Hinweis + von Hand zurücknehmen (Nico: K.O. = sofort tot, aber rücknehmbar)
                Rectangle {
                    id: deathBox
                    readonly property var death: page.deathOf(detailColumn.m)
                    visible: death !== undefined
                    Layout.fillWidth: true
                    implicitHeight: deathRow.implicitHeight + 16
                    radius: 12
                    color: Theme.tint(Theme.window, Theme.deadRed, 0.22)
                    border.color: Theme.tint(Theme.window, Theme.deadRed, 0.7)
                    RowLayout {
                        id: deathRow
                        x: 12; y: 8
                        width: parent.width - 24
                        spacing: 8
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            textFormat: Text.StyledText
                            // Falsch entwickelt (in eine gesperrte Art): Grund dazu (Nico 13.12.2026: direkt tot)
                            text: deathBox.death ? "<b>☠ Tot" + (deathBox.death.wrongEvo ? " · falsch entwickelt" : "")
                                                        + "</b> – gestorben mit Lv " + deathBox.death.level
                                                        + (deathBox.death.place ? " auf " + deathBox.death.place : "")
                                                        + " (Spielzeit " + deathBox.death.time + ")"
                                                        + (deathBox.death.wrongEvo ? "<br>" + (deathBox.death.wrongEvoText
                                                           || "Neue Art gesperrt – " + deathBox.death.wrongEvo)
                                                           .replace(/&/g, "&amp;").replace(/</g, "&lt;") : "") : ""
                            font.pixelSize: 13
                            color: Theme.text
                        }
                        Button {
                            text: "Zurücknehmen"
                            flat: true
                            font.pixelSize: 12
                            Material.foreground: "#ff8f9f"
                            onClicked: reviveConfirm.open()
                        }
                    }
                }

                // KP + Status
                RowLayout {
                    Layout.fillWidth: true
                    visible: !detailColumn.m.egg && page.deathOf(detailColumn.m) === undefined
                    spacing: 8
                    HpBar {
                        Layout.fillWidth: true
                        mon: detailColumn.m
                    }
                    StatusBadge { label: detailColumn.m.fainted ? "K.O." : (detailColumn.m.status || "") }
                }

                // Eckdaten
                GridLayout {
                    Layout.fillWidth: true
                    visible: !detailColumn.m.egg
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10
                    Fact { label: "Item"; value: detailColumn.m.item || "—" }
                    Fact { label: "Wesen"; value: detailColumn.m.nature || "—" }
                    Fact { label: "Fähigkeit"; value: detailColumn.m.ability || "—" }
                    Fact {
                        label: "EP bis Lv " + Math.min(100, (detailColumn.m.level || 0) + 1)
                        value: detailColumn.m.expNext > 0 ? String(Math.max(0, detailColumn.m.expNext - detailColumn.m.exp)) : "—"
                    }
                }

                // Attacken
                Label {
                    visible: !detailColumn.m.egg
                    text: "ATTACKEN"
                    font.pixelSize: 11
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                    color: Theme.accent
                }
                Repeater {
                    model: detailColumn.m.egg ? [] : (detailColumn.m.moves || [])
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle {
                            implicitWidth: 6; implicitHeight: 24; radius: 3
                            color: Theme.typeColor(modelData.type)
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.name
                            font.pixelSize: 14
                            color: Theme.text
                            wrapMode: Text.WordWrap
                        }
                        Label {
                            text: "AP " + modelData.pp + "/" + modelData.maxPp
                            font.pixelSize: 12
                            font.family: "Consolas"
                            color: modelData.pp === 0 ? Theme.faintRed : Theme.muted
                        }
                    }
                }

                // Fang
                Label {
                    text: "FANG"
                    font.pixelSize: 11
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                    color: Theme.accent
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Image {
                        visible: (detailColumn.m.ballKey || "") !== ""
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        asynchronous: true
                        source: Theme.itemSpriteUrl(detailColumn.m.ballKey || "")
                        smooth: false
                        fillMode: Image.PreserveAspectFit
                    }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        textFormat: Text.StyledText
                        text: {
                            const m = detailColumn.m
                            const parts = []
                            if (m.eggLocation) parts.push("Ei aus <b>" + m.eggLocation + "</b>")
                            if (m.metLocation) parts.push((m.eggLocation ? "geschlüpft in " : "gefangen in ") + "<b>" + m.metLocation + "</b>")
                            if (!m.eggLocation && m.metLevel) parts.push("mit Lv " + m.metLevel)
                            if (m.ball) parts.push("im " + m.ball)
                            if (m.metDate) parts.push("am " + m.metDate)
                            return parts.join(" ") || "—"
                        }
                        font.pixelSize: 13
                        color: Theme.text
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: "Trainer: " + (detailColumn.m.ot || "?") + " (ID " + (detailColumn.m.tid || "?") + ")"
                    font.pixelSize: 12
                    color: Theme.muted
                    wrapMode: Text.WordWrap
                }

                Button {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !detailColumn.m.egg && (!Hub.features || Hub.features.pokedex !== false)
                    text: "Im Pokédex ansehen"
                    flat: true
                    onClicked: {
                        const m = detailColumn.m
                        detail.close()
                        page.StackView.view.push(Qt.resolvedUrl("PokemonPage.qml"),
                                                 { speciesId: m.species, form: m.form ?? -1, female: m.female === true })
                    }
                }
            }
                }
            }
        }
    }

    component Fact: Rectangle {
        id: fact
        property string label
        property string value
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: factCol.implicitHeight + 16
        radius: 10
        color: Theme.surface
        ColumnLayout {
            id: factCol
            x: 10; y: 8
            width: parent.width - 20
            spacing: 1
            Label {
                text: fact.label
                font.pixelSize: 10
                font.weight: Font.Black
                font.capitalization: Font.AllUppercase
                color: Theme.muted
            }
            Label {
                Layout.fillWidth: true
                text: fact.value
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.text
                wrapMode: Text.WordWrap
            }
        }
    }

    // Rückfrage vor dem Zurücknehmen eines Todes
    Dialog {
        id: reviveConfirm
        x: (page.width - width) / 2
        y: page.height / 3
        width: Math.min(page.width - 2 * Theme.pad, 360)
        modal: true
        dim: false
        padding: Theme.pad
        topPadding: 4
        header: Label {
            text: "Tod zurücknehmen?"
            padding: Theme.pad
            bottomPadding: 4
            font.pixelSize: 18
            font.weight: Font.Bold
            color: Theme.text
        }
        background: Rectangle {
            radius: 16
            color: Theme.window
            border.color: Theme.tint(Theme.line, Theme.accent, 0.4)
        }
        Label {
            width: parent.width
            wrapMode: Text.WordWrap
            text: (detail.mon ? detail.mon.nick : "") + " gilt dann wieder als lebendig. "
                  + (detail.mon && page.deathOf(detail.mon) && page.deathOf(detail.mon).wrongEvo
                     ? "Nur machen, wenn die Entwicklung nicht zählen soll." : "Nur machen, wenn der K.O. nicht zählen soll.")
            font.pixelSize: 14
            color: Theme.text
        }
        footer: DialogButtonBox {
            background: null
            Button { text: "Abbrechen"; flat: true; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            Button { text: "Zurücknehmen"; flat: true; Material.foreground: "#ff8f9f"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
        }
        onAccepted: if (detail.mon) Hub.reviveMon(detail.mon.key)
    }
}
