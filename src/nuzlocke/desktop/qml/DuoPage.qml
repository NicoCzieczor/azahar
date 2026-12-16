// PokéHub Emu – Duo (Soul Link mit dem Partner, Phase 7e; Vorlage Android DuoPage.kt). Ohne Session: erstellen oder
// per Code beitreten. In der Session oben eine schmale Code-Zeile und die Reiter Team | Box | Friedhof | Offen
// (Nico, 08.12.2026) – beide bleiben stehen, nur der Inhalt scrollt, jeder Reiter behält seine Stelle.
// Box/Friedhof/Offen und die Paar-Schublade (7e2) wie Android DuoLinks.kt – Texte, Knöpfe und Regeln kommen aus dem Kern.
// Daten: Hub.duo = views::duoPage, Hub.duoLinks = views::duoLinks (Felder in core/hub_views.h). Die Verbindung läuft im
// Hintergrund ab Programmstart (PokeHubDuo), auch wenn dieses Fenster zu ist.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import PokeHub

Page {
    id: page
    title: "Duo"
    background: Rectangle { color: Theme.bg }

    readonly property var duo: Hub.duo || ({})
    readonly property var status: duo.status || ({})
    readonly property int mySlot: duo.mySlot || 0
    readonly property var links: Hub.duoLinks
    readonly property bool hasLinks: links !== undefined && links !== null
    readonly property string partnerName: duo.partner && duo.partner.name ? duo.partner.name : "Partner"
    readonly property string error: status.error || ""
    readonly property string busy: status.busy || ""

    property string view: "team"            // team | box | grave | open
    property bool myTeamOpen: false         // eigenes Team im Duo standardmäßig eingeklappt (sieht man im Spiel selbst)
    property bool confirmLeave: false
    property bool codeTouched: false        // Feld einmal mit dem letzten Code vorbelegt

    // Nach dem Verlassen (oder Neustart ohne Session): Feld mit dem letzten Code vorbelegen – ein Klick, und man ist wieder drin
    readonly property string lastCode: status.lastCode || ""
    function prefill() {
        if (mySlot === 0 && !codeTouched && codeInput.text === "" && lastCode !== "") {
            codeInput.text = lastCode
            codeTouched = true
        }
    }
    onLastCodeChanged: prefill()
    onMySlotChanged: prefill()
    Component.onCompleted: prefill()

    function join() {
        if (codeInput.text.length === 6 && page.busy === "")
            Hub.duoJoin(codeInput.text)
    }
    function errorText(e) {
        return e === "not_found" ? "Diesen Code gibt es nicht (vertippt oder abgelaufen)."
             : e === "full" ? "Die Session ist schon voll – zwei Spieler sind drin."
             : e === "too_many" ? "Zu viele Fehlversuche. Versuch es in einer Stunde nochmal."
             : e === "website" ? "Das ist eine Session der Website. Die App braucht eine eigene – erstelle eine neue."
             : e === "lost" ? "Du bist nicht mehr in der Session (Platz übernommen oder Session gelöscht)."
             : e === "offline" ? "Keine Verbindung zum Server. Bist du online?"
             : "Das hat nicht geklappt. Versuch es nochmal."
    }
    function openPokedex(m) {
        page.StackView.view.push(Qt.resolvedUrl("PokemonPage.qml"),
                                 { speciesId: m.species, form: m.form ?? -1, female: m.female === true })
    }
    // Live-Kopie eines Team-Pokémon anhand seines Schlüssels (damit KP/Status in der offenen Schublade live mitgehen)
    function liveTeamMon(key) {
        if (!key)
            return null
        for (const side of [duo.partner, duo.me]) {
            const list = side && side.team ? side.team : []
            for (let i = 0; i < list.length; i++)
                if (list[i].key === key)
                    return list[i]
        }
        return null
    }

    // ── Ohne Session: erstellen oder beitreten ──
    Flickable {
        visible: page.mySlot === 0
        anchors.fill: parent
        contentHeight: noSession.implicitHeight + 2 * Theme.pad
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }

        ColumnLayout {
            id: noSession
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: Theme.gap

            ErrorBox { visible: page.error !== "" }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                implicitWidth: 72
                implicitHeight: 72
                radius: 36
                color: Theme.tint(Theme.bg, Theme.accent, 0.14)
                Image {
                    anchors.centerIn: parent
                    source: "qrc:/pokehub/icons/duo.svg"
                    sourceSize: Qt.size(36, 36)
                }
            }
            Label {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Verbinde dich mit deinem Soul-Link-Partner. Ihr seht dann gegenseitig eure Teams – live, auch die KP im Kampf."
                font.pixelSize: 14
                color: Theme.muted
            }

            Card {
                kicker: "Neue Session"
                sub: "Du bekommst einen Code, den du deinem Partner schickst."
                BigButton {
                    text: page.busy === "create" ? "Erstelle …" : "Session erstellen"
                    enabled: page.busy === ""
                    onClicked: Hub.duoCreate()
                }
            }

            Card {
                kicker: "Beitreten"
                sub: "Code von deinem Partner eingeben."
                // 6 Zeichen 0–9/A–Z; groß nur in der Anzeige (der Kern nimmt beides)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 56
                    radius: 12
                    color: Theme.surface
                    border.width: codeInput.activeFocus ? 2 : 1
                    border.color: codeInput.activeFocus ? Theme.accent : Theme.line
                    TextInput {
                        id: codeInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        maximumLength: 6
                        validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9]{0,6}/ }
                        font.pixelSize: 26
                        font.family: "Consolas"      // Null mit Strich – Codes enthalten O und 0
                        font.weight: Font.Bold
                        font.letterSpacing: 6
                        font.capitalization: Font.AllUppercase
                        color: Theme.text
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentText
                        onTextEdited: page.codeTouched = true
                        onAccepted: page.join()
                    }
                    Label {
                        visible: codeInput.text === ""
                        anchors.centerIn: parent
                        text: "ABC123"
                        font: codeInput.font
                        color: Theme.tint(Theme.surface, Qt.color(Theme.muted), 0.45)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.IBeamCursor
                        onPressed: mouse => { codeInput.forceActiveFocus(); mouse.accepted = false }
                    }
                }
                BigButton {
                    text: page.busy === "join" ? "Trete bei …" : "Beitreten"
                    enabled: codeInput.text.length === 6 && page.busy === ""
                    onClicked: page.join()
                }
            }
        }
    }

    // ── In der Session ──
    ColumnLayout {
        visible: page.mySlot !== 0
        anchors.fill: parent
        spacing: 0

        // Klebt oben: Code-Zeile + Reiter
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.pad
            Layout.rightMargin: Theme.pad
            Layout.topMargin: 12
            Layout.bottomMargin: 10
            spacing: 10

            ErrorBox { visible: page.error !== "" }
            SessionBar { }
            ConfirmBox {
                visible: page.confirmLeave
                title: "Session verlassen?"
                text: "Dein Partner bleibt drin – mit dem Code " + (page.status.code || "") + " kommst du jederzeit wieder rein."
                okText: "Verlassen"
                onCancel: page.confirmLeave = false
                onOk: {
                    page.confirmLeave = false
                    codeInput.text = page.status.code || ""
                    page.codeTouched = true
                    Hub.duoLeave()
                }
            }
            DuoTabs { }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

        // Jeder Reiter ein eigener Flickable → behält seine Scroll-Stelle
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: ["team", "box", "grave", "open"].indexOf(page.view)

            TabScroll {
                ColumnLayout {
                    width: parent.width
                    spacing: Theme.gap
                    // Partner zuerst (sein Team ist das Neue), dann das eigene
                    Hint {
                        visible: !!page.duo.mismatch
                        text: page.duo.mismatch || ""
                        color: Theme.warning
                    }
                    Hint {
                        visible: !page.duo.partner
                        text: "Schick deinem Partner den Code (oben, antippen kopiert). Sobald er beitritt, erscheint hier sein Team."
                    }
                    TeamBlock {
                        visible: !!page.duo.partner
                        side: page.duo.partner || ({})
                        title: page.partnerName
                        ownerLabel: page.partnerName
                        live: page.status.partnerOnline === true
                        battle: !!page.duo.partner && page.duo.partner.battle === true
                    }
                    Label {
                        visible: !page.duo.me
                        text: "Du"
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.text
                    }
                    Hint {
                        visible: !page.duo.me
                        text: "Lade deinen Spielstand im Spiel („Weiter“) – dein Team wird dann automatisch geteilt."
                    }
                    // Eigenes Team standardmäßig eingeklappt wie „Alle Orte“ bei Begegnungen (Nico, 16.12.2026)
                    AbstractButton {
                        id: myTeamToggle
                        visible: !!page.duo.me
                        Layout.fillWidth: true
                        implicitHeight: myTeamHead.implicitHeight + 22
                        hoverEnabled: true
                        onClicked: page.myTeamOpen = !page.myTeamOpen
                        background: Rectangle {
                            radius: 14
                            border.width: 1
                            border.color: myTeamToggle.hovered ? Theme.accent : Theme.line
                            gradient: Gradient {
                                GradientStop { position: 0; color: Theme.cardTop }
                                GradientStop { position: 1; color: Theme.cardBottom }
                            }
                        }
                        contentItem: RowLayout {
                            id: myTeamHead
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 10
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Label {
                                        text: (page.duo.me && page.duo.me.name ? page.duo.me.name : "Du") + " (du)"
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        readonly property int cnt: page.duo.me && page.duo.me.team ? page.duo.me.team.length : 0
                                        implicitWidth: myCountLbl.implicitWidth + 14
                                        implicitHeight: 20
                                        radius: 10
                                        color: Theme.surface
                                        Label {
                                            id: myCountLbl
                                            anchors.centerIn: parent
                                            text: parent.cnt + " im Team"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: Theme.accent
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: page.duo.me
                                          ? (page.duo.me.champion ? "Champ" : (page.duo.me.badges || 0) + " Orden")
                                            + " · " + (page.duo.me.playTime || "") + " h"
                                            + (page.duo.me.dead > 0 ? " · " + page.duo.me.dead + " tot" : "")
                                          : ""
                                    font.pixelSize: 12
                                    color: Theme.muted
                                }
                            }
                            LiveChip {
                                visible: page.status.state !== "online" || Hub.live.inBattle === true
                                lost: page.status.state !== "online"
                                inBattle: page.status.state === "online" && Hub.live.inBattle === true
                            }
                            Label {
                                text: page.myTeamOpen ? "▴" : "▾"
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }
                    }
                    TeamBlock {
                        visible: !!page.duo.me && page.myTeamOpen
                        showHeader: false
                        side: page.duo.me || ({})
                        title: (page.duo.me && page.duo.me.name ? page.duo.me.name : "Du") + " (du)"
                        ownerLabel: page.duo.me && page.duo.me.name ? page.duo.me.name : "Du"
                        live: page.status.state === "online"
                        battle: Hub.live.inBattle === true
                    }
                }
            }
            // ── Box: Raster aus Paar-Kacheln (oben du, unten Partner), nach deinen Boxen ──
            TabScroll {
                ColumnLayout {
                    id: boxColumn
                    width: parent.width
                    spacing: Theme.gap
                    readonly property var groups: page.hasLinks ? (page.links.box || []) : []
                    readonly property int tiles: groups.reduce((n, g) => n + g.ids.length, 0)
                    Hint { visible: !page.hasLinks; text: page.waitText() }
                    RowLayout {
                        visible: page.hasLinks
                        Layout.fillWidth: true
                        Layout.leftMargin: 2
                        Layout.rightMargin: 2
                        Label {
                            Layout.fillWidth: true
                            text: boxColumn.tiles === 1 ? "1 Eintrag" : boxColumn.tiles + " Einträge"
                            font.pixelSize: 12
                            color: Theme.muted
                        }
                        Label { text: "oben du · unten " + page.partnerName; font.pixelSize: 12; color: Theme.muted }
                    }
                    Hint {
                        visible: page.hasLinks && boxColumn.groups.length === 0
                        text: "In euren Boxen ist noch nichts verknüpft."
                    }
                    Repeater {
                        model: boxColumn.groups
                        delegate: ColumnLayout {
                            id: boxGroup
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 7
                            SecHead { title: modelData.title }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 4
                                columnSpacing: 7
                                rowSpacing: 7
                                Repeater {
                                    model: boxGroup.modelData.ids
                                    delegate: PairTile {
                                        required property var modelData
                                        row: page.row(modelData)
                                        onClicked: pairSheet.openRows([modelData], null)
                                    }
                                }
                                // Letzte Zeile auffüllen – sonst streckt eine Gruppe mit nur einer Zeile ihre Kacheln
                                Repeater {
                                    model: (4 - boxGroup.modelData.ids.length % 4) % 4
                                    delegate: Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
                                }
                            }
                        }
                    }
                    IgnoredList { visible: page.hasLinks && (page.links.ignored || []).length > 0 }
                }
            }

            // ── Friedhof: tote Verknüpfungen, darunter tot ohne Partner – neueste zuerst ──
            TabScroll {
                ColumnLayout {
                    id: graveColumn
                    width: parent.width
                    spacing: Theme.gap
                    readonly property var graves: page.hasLinks ? (page.links.graves || []) : []
                    readonly property var solo: page.hasLinks ? (page.links.gravesSolo || []) : []
                    Hint { visible: !page.hasLinks; text: page.waitText() }
                    Hint {
                        visible: page.hasLinks && graveColumn.graves.length === 0 && graveColumn.solo.length === 0
                        text: "Noch niemand gestorben."
                    }
                    Label {
                        visible: graveColumn.graves.length > 0
                        Layout.leftMargin: 2
                        text: (graveColumn.graves.length === 1 ? "1 Paar tot" : graveColumn.graves.length + " Paare tot") + " · neueste zuerst"
                        font.pixelSize: 12
                        color: Theme.muted
                    }
                    GraveGrid { visible: graveColumn.graves.length > 0; ids: graveColumn.graves }
                    SecHead { visible: graveColumn.solo.length > 0; title: "Ohne Partner gestorben"; count: graveColumn.solo.length }
                    GraveGrid { visible: graveColumn.solo.length > 0; ids: graveColumn.solo }
                }
            }

            // ── Offen: ein Kasten pro Problem, darunter „Zu prüfen“ ──
            TabScroll {
                ColumnLayout {
                    id: openColumn
                    width: parent.width
                    spacing: Theme.gap
                    readonly property var open: page.hasLinks ? (page.links.open || []) : []
                    readonly property var check: page.hasLinks ? (page.links.check || []) : []
                    Hint { visible: !page.hasLinks; text: page.waitText() }
                    Hint {
                        visible: page.hasLinks && openColumn.open.length === 0
                        text: openColumn.check.length === 0 ? "Alles geklärt ✓" : "Nichts zu klären ✓"
                    }
                    SecHead {
                        visible: openColumn.open.length > 0
                        title: "Zu klären"
                        count: openColumn.open.length
                        rightText: "Du · " + page.partnerName
                        warn: true
                    }
                    Repeater {
                        model: openColumn.open
                        delegate: IssueCard {
                            required property var modelData
                            issue: modelData
                        }
                    }
                    SecHead {
                        visible: openColumn.check.length > 0
                        title: "Zu prüfen"
                        count: openColumn.check.length
                        rightText: "mehrere Fänge am Ort"
                    }
                    Rectangle {
                        visible: openColumn.check.length > 0
                        Layout.fillWidth: true
                        implicitHeight: checkColumn.implicitHeight
                        radius: 16
                        color: Theme.window
                        border.width: 1
                        border.color: Theme.line
                        clip: true
                        ColumnLayout {
                            id: checkColumn
                            width: parent.width
                            spacing: 0
                            Repeater {
                                model: openColumn.check
                                delegate: CheckRow {
                                    required property var modelData
                                    required property int index
                                    row: page.row(modelData)
                                    first: index === 0
                                    onClicked: pairSheet.openRows([modelData], null)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Paare gibt es erst, wenn beide Seiten da sind
    function waitText() {
        if (page.hasLinks)
            return ""
        if (page.duo.mismatch)   // verschiedene Spiele → keine Paare (Kern: duo::sameGame)
            return page.duo.mismatch
        return !page.duo.partner ? "Sobald dein Partner beigetreten ist, siehst du hier eure Paare."
                                 : "Lade deinen Spielstand im Spiel („Weiter“) – dann erscheinen eure Paare."
    }

    // ── Paare (7e2, Vorlage Android DuoLinks.kt) ──

    function row(id) { return page.hasLinks && page.links.rows ? page.links.rows[id] : undefined }
    // Art der Kette einer Zeile (LinkMark.kind)
    function chainOf(r) {
        return !r ? "none" : r.state === "dead" ? "dead" : r.type === "shiny" ? "shiny" : r.type !== "pair" ? "broken"
             : r.state === "team" ? "team" : r.src === "check" ? "check" : "pair"
    }
    function lvText(m) { return m.egg ? "Ei" : m.level + (m.shiny ? "✦" : "") }
    // Knopf ausführen: Tod im Duo (revive/kill) oder Paar ändern
    function runAct(act) {
        if (act.act === "revive" || act.act === "kill")
            Hub.duoFateAction(act.act, act.a || "", act.b || "")
        else
            Hub.duoLinkAction(act.act, act.a || "", act.b || "")
    }

    // Gestrichelter Rahmen (leerer Platz, Paar ohne Partner)
    component DashedFrame: Shape {
        id: dashed
        property real radius: 10
        property color stroke: Theme.line
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: dashed.stroke
            strokeWidth: 1
            strokeStyle: ShapePath.DashLine
            dashPattern: [4, 3]
            fillColor: "transparent"
            // parent wäre hier der ShapePath (kein Item) → Größe über die id
            PathRectangle { x: 0.5; y: 0.5; width: dashed.width - 1; height: dashed.height - 1; radius: dashed.radius }
        }
    }

    // Kleine Überschrift eines Abschnitts: „ZU KLÄREN 2 ……… Du · Partner“
    component SecHead: RowLayout {
        id: head
        property string title
        property int count: -1
        property string rightText
        property bool warn: false
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        Label {
            Layout.fillWidth: true
            text: head.title.toUpperCase() + (head.count >= 0 ? "  " + head.count : "")
            font.pixelSize: 11
            font.weight: Font.Black
            font.letterSpacing: 1.1
            color: head.warn ? Theme.warning : Theme.muted
        }
        Label { visible: head.rightText !== ""; text: head.rightText; font.pixelSize: 11; color: Theme.muted }
    }

    // Pokémon in einer Zeile: Symbol, Name (✦ = Shiny), Level · wo es ist
    component PairChip: RowLayout {
        id: chip
        property var mon: ({})
        property string sub: ""
        property bool subWarn: false
        readonly property bool dead: mon.dead === true
        spacing: 4
        MonIcon { mon: chip.mon; scaleFactor: 1; grey: chip.dead }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label {
                Layout.fillWidth: true
                text: (chip.mon.nick || "") + (chip.mon.shiny ? " ✦" : "")
                font.pixelSize: 14
                font.weight: Font.Bold
                color: chip.dead ? Theme.muted : Theme.text
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                text: chip.sub !== "" ? chip.sub : chip.mon.egg ? (chip.mon.where || "") : "Lv " + chip.mon.level + " · " + (chip.mon.where || "")
                font.pixelSize: 11
                color: chip.subWarn ? Theme.warning : chip.dead ? Theme.tint(Qt.color(Theme.muted), Theme.deadRed, 0.6) : Theme.muted
                elide: Text.ElideRight
            }
        }
    }

    // Leerer Platz, wo der Partner fehlt – mit dem Grund
    component EmptySlot: Item {
        id: empty
        property string reason
        Layout.fillWidth: true
        implicitHeight: Math.max(40, emptyColumn.implicitHeight + 10)
        DashedFrame { anchors.fill: parent; radius: 10 }
        ColumnLayout {
            id: emptyColumn
            x: 8
            width: parent.width - 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Label { text: "Kein Partner"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.muted }
            Label {
                Layout.fillWidth: true
                visible: empty.reason !== ""
                text: empty.reason
                font.pixelSize: 11
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
        }
    }

    // Dein Pokémon – Kette – Pokémon des Partners (leerer Platz mit Grund, wo einer fehlt)
    component PairBody: RowLayout {
        id: body
        property var row: ({})
        Layout.fillWidth: true
        spacing: 0
        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 1.2
            implicitHeight: Math.max(meChip.implicitHeight, meEmpty.implicitHeight)
            PairChip { id: meChip; visible: !!body.row.me; width: parent.width; mon: body.row.me || ({}) }
            EmptySlot { id: meEmpty; visible: !body.row.me; width: parent.width; reason: body.row.note || "" }
        }
        LinkMark { kind: page.chainOf(body.row) }
        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: Math.max(partnerChip.implicitHeight, partnerEmpty.implicitHeight)
            PairChip { id: partnerChip; visible: !!body.row.partner; width: parent.width; mon: body.row.partner || ({}) }
            EmptySlot { id: partnerEmpty; visible: !body.row.partner; width: parent.width; reason: body.row.note || "" }
        }
    }

    // Herkunft: auto · prüfen · manuell · Shiny
    component SrcBadge: Rectangle {
        id: src
        property string kind
        property string text
        readonly property color tone: kind === "check" ? Theme.warning : kind === "manual" ? Theme.accent
                                    : kind === "shiny" ? Theme.highlight : Theme.muted
        visible: text !== ""
        implicitWidth: srcText.implicitWidth + 12
        implicitHeight: 18
        radius: 6
        color: Theme.tint(Theme.window, src.tone, 0.16)
        border.width: 1
        border.color: Theme.tint(Theme.window, src.tone, 0.5)
        Label {
            id: srcText
            anchors.centerIn: parent
            text: src.text
            font.pixelSize: 11
            font.weight: Font.Bold
            color: Theme.tint(Qt.color(Theme.text), src.tone, 0.6)
        }
    }

    // Box-Raster: oben du, Kette, unten Partner, darunter beide Level
    component PairTile: AbstractButton {
        id: tile
        property var row: ({})
        readonly property var me: row ? row.me : null
        readonly property var partner: row ? row.partner : null
        readonly property bool solo: !me || !partner
        readonly property bool warn: !!row && row.state === "team"
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: tileColumn.implicitHeight + 7
        hoverEnabled: true
        background: Rectangle {
            radius: 13
            color: tile.down ? Theme.windowHover : Theme.window
            border.width: tile.warn ? 1.5 : tile.solo ? 0 : 1
            border.color: tile.warn ? Theme.warning : tile.hovered ? Theme.tint(Theme.line, Theme.accent, 0.4) : Theme.line
            DashedFrame { anchors.fill: parent; radius: 13; visible: tile.solo && !tile.warn }
        }
        contentItem: Item {
            ColumnLayout {
                id: tileColumn
                y: 2
                width: parent.width
                spacing: 0
                TileMon { mon: tile.me }
                LinkMark {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 24; implicitHeight: 10; ring: 9
                    kind: tile.solo ? "none" : page.chainOf(tile.row)
                }
                TileMon { mon: tile.partner }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: (tile.me ? page.lvText(tile.me) : "–") + " · " + (tile.partner ? page.lvText(tile.partner) : "–")
                    font.pixelSize: 11
                    color: Theme.muted
                }
            }
        }
    }
    component TileMon: Item {
        id: tm
        property var mon: null
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 48
        implicitHeight: 36
        MonIcon { visible: !!tm.mon; anchors.centerIn: parent; mon: tm.mon || ({}); scaleFactor: 1; grey: !!tm.mon && tm.mon.dead === true }
        DashedFrame { visible: !tm.mon; anchors.centerIn: parent; width: 40; height: 30; radius: 8 }
    }

    // „N nicht im Run“ – eingeklappt, wie Hub; Zeile → Schublade, „Zurückholen“ direkt
    component IgnoredList: ColumnLayout {
        id: ign
        property bool expanded: false
        readonly property var ids: page.hasLinks ? (page.links.ignored || []) : []
        Layout.fillWidth: true
        spacing: 8
        AbstractButton {
            implicitWidth: ignLabel.implicitWidth + 8
            implicitHeight: 30
            onClicked: ign.expanded = !ign.expanded
            contentItem: Label {
                id: ignLabel
                text: ign.ids.length + " nicht im Run · " + (ign.expanded ? "zuklappen" : "anzeigen")
                font.pixelSize: 13
                color: Theme.muted
                verticalAlignment: Text.AlignVCenter
            }
            background: Item { }
        }
        Label {
            visible: ign.expanded
            Layout.fillWidth: true
            Layout.leftMargin: 4
            text: "Gehören nicht zum Run (z. B. VM-Helfer) und werden nicht verknüpft."
            font.pixelSize: 12
            color: Theme.muted
            wrapMode: Text.WordWrap
        }
        Repeater {
            model: ign.expanded ? ign.ids : []
            delegate: AbstractButton {
                id: ignRow
                required property var modelData
                readonly property var r: page.row(modelData)
                readonly property var mon: r ? (r.me || r.partner) : null
                visible: !!mon
                Layout.fillWidth: true
                implicitHeight: ignContent.implicitHeight + 12
                onClicked: pairSheet.openRows([modelData], null)
                background: Rectangle { radius: 12; color: Theme.window; border.width: 1; border.color: Theme.line }
                contentItem: Item {
                    RowLayout {
                        id: ignContent
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 4
                        PairChip { Layout.fillWidth: true; mon: ignRow.mon || ({}) }
                        Label { text: ignRow.r && ignRow.r.me ? "deins" : "Partner"; font.pixelSize: 12; color: Theme.muted }
                        TextAction { text: "Zurückholen"; onClicked: Hub.duoLinkAction("restore", ignRow.mon.key, "") }
                    }
                }
            }
        }
    }

    // Friedhof: Gräber in 3 Spalten
    component GraveGrid: GridLayout {
        id: grid
        property var ids: []
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
            model: grid.ids
            delegate: GraveTile {
                required property var modelData
                row: page.row(modelData)
                onClicked: pairSheet.openRows([modelData], null)
            }
        }
        // Letzte Zeile auffüllen (auch bei nur einem Grab ein Drittel breit)
        Repeater {
            model: (3 - grid.ids.length % 3) % 3
            delegate: Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
        }
    }
    component GraveTile: AbstractButton {
        id: grave
        property var row: ({})
        readonly property var me: row ? row.me : null
        readonly property var partner: row ? row.partner : null
        function lv(m) { return m.deathLevel > 0 ? m.deathLevel : m.level }
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: graveColumn2.implicitHeight + 14
        hoverEnabled: true
        background: Rectangle {
            radius: 14
            color: grave.down ? Theme.windowHover : Theme.tint(Theme.window, "#000000", 0.25)
            border.width: 1
            border.color: grave.hovered ? Theme.tint(Theme.line, Theme.accent, 0.3) : Theme.tint(Theme.line, "#000000", 0.2)
        }
        contentItem: Item {
            ColumnLayout {
                id: graveColumn2
                y: 7
                width: parent.width
                spacing: 1
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    MonIcon { visible: !!grave.me; mon: grave.me || ({}); scaleFactor: 1; grey: true }
                    Label {
                        visible: !!grave.me && !!grave.partner
                        anchors.verticalCenter: parent.verticalCenter
                        text: "✝"
                        font.pixelSize: 12
                        color: Theme.tint(Qt.color(Theme.muted), Theme.deadRed, 0.3)
                    }
                    MonIcon { visible: !!grave.partner; mon: grave.partner || ({}); scaleFactor: 1; grey: true }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: [grave.me ? "Lv " + grave.lv(grave.me) : null, grave.partner ? (grave.me ? "" : "Lv ") + grave.lv(grave.partner) : null]
                          .filter(t => t !== null).join(" · ")
                    font.pixelSize: 12
                    color: Theme.tint(Qt.color(Theme.muted), Qt.color(Theme.text), 0.25)
                }
                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    horizontalAlignment: Text.AlignHCenter
                    text: grave.row ? grave.row.loc || "" : ""
                    font.pixelSize: 11
                    color: Theme.muted
                    elide: Text.ElideRight
                }
                Label {
                    readonly property string link: grave.me && grave.me.linkDead ? "Du: Soul Link"
                                                 : grave.partner && grave.partner.linkDead ? "Partner: Soul Link" : ""
                    visible: link !== ""
                    Layout.alignment: Qt.AlignHCenter
                    text: link
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Theme.tint(Qt.color(Theme.muted), Theme.deadRed, 0.45)
                }
            }
        }
    }

    // Offen: ein Kasten pro Problem (Text aus dem Kern), „Verknüpfen“ o. ä. + „Anders …“ (= Schublade)
    component IssueCard: AbstractButton {
        id: issueCard
        property var issue: ({})
        readonly property var act: issue.act || null
        Layout.fillWidth: true
        implicitHeight: issueColumn.implicitHeight + 20
        onClicked: pairSheet.openRows(issue.rows || [], null)
        background: Rectangle { radius: 16; color: Theme.window; border.width: 1.5; border.color: Theme.warning }
        contentItem: Item {
            ColumnLayout {
                id: issueColumn
                x: 12; y: 10
                width: parent.width - 24
                spacing: 6
                Label {
                    Layout.fillWidth: true
                    text: issueCard.issue.title || ""
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.warning
                    wrapMode: Text.WordWrap
                }
                Label {
                    Layout.fillWidth: true
                    visible: !!issueCard.issue.text
                    text: issueCard.issue.text || ""
                    font.pixelSize: 12
                    color: Theme.muted
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IssueSide { Layout.preferredWidth: 1.2; chips: issueCard.issue.me || [] }
                    LinkMark { implicitWidth: 30; kind: issueCard.issue.chain || "broken" }
                    IssueSide { Layout.preferredWidth: 1; chips: issueCard.issue.partner || [] }
                }
                RowLayout {
                    visible: !!issueCard.act
                    Layout.fillWidth: true
                    spacing: 8
                    PillButton {
                        primary: true
                        text: issueCard.act ? issueCard.act.text : ""
                        onClicked: {
                            const a = issueCard.act
                            if (a.act === "pick")
                                pairSheet.openPick(issueCard.issue.rows || [], a.a)
                            else
                                page.runAct(a)
                        }
                    }
                    PillButton { text: "Anders …"; onClicked: pairSheet.openRows(issueCard.issue.rows || [], null) }
                }
            }
        }
    }
    component IssueSide: ColumnLayout {
        id: side
        property var chips: []
        Layout.fillWidth: true
        spacing: 4
        EmptySlot { visible: side.chips.length === 0; reason: "" }
        Repeater {
            model: side.chips
            delegate: PairChip {
                required property var modelData
                Layout.fillWidth: true
                mon: modelData
                sub: modelData.sub || ""
                subWarn: modelData.warn === true
            }
        }
    }

    // „Zu prüfen“: Ort + „✓ Passt“, darunter das Paar
    component CheckRow: AbstractButton {
        id: check
        property var row: ({})
        property bool first: false
        readonly property var confirm: row && row.acts ? row.acts.find(a => a.act === "confirm") || null : null
        Layout.fillWidth: true
        implicitHeight: checkContent.implicitHeight + 16
        hoverEnabled: true
        background: Rectangle {
            color: check.hovered ? Theme.windowHover : Theme.window
            Rectangle { visible: !check.first; width: parent.width; height: 1; color: Theme.line }
        }
        contentItem: Item {
            ColumnLayout {
                id: checkContent
                x: 12; y: 8
                width: parent.width - 22
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Label { Layout.fillWidth: true; text: check.row ? check.row.loc || "" : ""; font.pixelSize: 12; color: Theme.muted }
                    SmallButton {
                        visible: !!check.confirm
                        text: check.confirm ? check.confirm.text : ""
                        onClicked: Hub.duoLinkAction("confirm", check.confirm.a, check.confirm.b || "")
                    }
                }
                PairBody { row: check.row || ({}) }
            }
        }
    }

    // ── Knöpfe ──
    // Runder Knopf im Kasten: primary = Akzent
    component PillButton: AbstractButton {
        id: pill
        property bool primary: false
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 38
        hoverEnabled: true
        background: Rectangle {
            radius: 19
            color: pill.primary ? (pill.hovered ? Theme.tint(Theme.accent, "#ffffff", 0.12) : Theme.accent)
                                : (pill.hovered ? Theme.surfaceHover : Theme.surface)
            border.width: pill.primary ? 0 : 1
            border.color: Theme.line
        }
        contentItem: Label {
            text: pill.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 14
            font.weight: Font.Bold
            color: pill.primary ? Theme.accentText : Theme.text
        }
    }
    component SmallButton: AbstractButton {
        id: small
        implicitWidth: smallText.implicitWidth + 20
        implicitHeight: 28
        hoverEnabled: true
        background: Rectangle {
            radius: 14
            color: small.hovered ? Theme.tint(Theme.accent, "#ffffff", 0.12) : Theme.accent
        }
        contentItem: Label {
            id: smallText
            text: small.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 12
            font.weight: Font.Bold
            color: Theme.accentText
        }
    }
    // Schlichter Text-Knopf (Zurückholen, Zurück …)
    component TextAction: AbstractButton {
        id: ta
        property color tone: Theme.accent
        implicitWidth: taText.implicitWidth + 20
        implicitHeight: 36
        hoverEnabled: true
        background: Rectangle { radius: 18; color: ta.hovered ? Theme.surfaceHover : "transparent" }
        contentItem: Label {
            id: taText
            text: ta.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 14
            font.weight: Font.Bold
            color: ta.tone
        }
    }
    // Großer Knopf in der Schublade: primary = Akzent, danger = rötlich, sonst schlicht
    component SheetButton: AbstractButton {
        id: sb
        property string kind: "normal"
        Layout.fillWidth: true
        implicitHeight: 46
        hoverEnabled: true
        background: Rectangle {
            radius: 12
            color: sb.kind === "primary" ? (sb.hovered ? Theme.tint(Theme.accent, "#ffffff", 0.12) : Theme.accent)
                 : sb.kind === "danger" ? Theme.tint(Theme.window, Theme.deadRed, sb.hovered ? 0.42 : 0.3)
                 : sb.hovered ? Theme.surfaceHover : Theme.surface
            border.width: sb.kind === "danger" ? 1 : 0
            border.color: Theme.tint(Theme.window, Theme.deadRed, 0.8)
        }
        contentItem: Label {
            text: sb.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 15
            font.weight: Font.Bold
            color: sb.kind === "primary" ? Theme.accentText : Theme.text
        }
    }

    // ── Bausteine ──

    // Inhalt eines Reiters: scrollt, Ränder wie die anderen Seiten
    component TabScroll: Flickable {
        id: scroll
        default property alias content: holder.data
        clip: true
        contentHeight: holder.childrenRect.height + 2 * Theme.pad
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }
        Item {
            id: holder
            x: Theme.pad
            y: Theme.pad
            width: scroll.width - 2 * Theme.pad
        }
    }

    // Schmale Code-Zeile: Code (antippen = kopieren), wer online ist, ⋯ = Kopieren / Verlassen
    component SessionBar: Rectangle {
        id: bar
        readonly property string code: page.status.code || ""
        readonly property bool online: page.status.state === "online"
        Layout.fillWidth: true
        implicitHeight: 48
        radius: 14
        border.width: 1
        border.color: Theme.line
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.cardTop }
            GradientStop { position: 1; color: Theme.cardBottom }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 2
            spacing: 10
            AbstractButton {
                id: codeButton
                implicitWidth: codeLabel.implicitWidth + 8
                implicitHeight: 36
                hoverEnabled: true
                onClicked: { Hub.copyText(bar.code); copied.restart() }
                ToolTip.text: "Code kopieren"
                ToolTip.visible: hovered
                ToolTip.delay: 600
                background: Rectangle {
                    radius: 8
                    color: codeButton.hovered ? Theme.surfaceHover : "transparent"
                }
                contentItem: Label {
                    id: codeLabel
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: bar.code
                    font.pixelSize: 19
                    font.family: "Consolas"
                    font.weight: Font.Bold
                    font.letterSpacing: 2
                    color: Theme.accent
                }
            }
            Label {
                visible: copied.running
                text: "kopiert"
                font.pixelSize: 12
                color: Theme.muted
                Timer { id: copied; interval: 1500 }
            }
            Item { Layout.fillWidth: true }
            Presence { visible: bar.online; text: "Du"; on: true }
            Presence {
                // Ohne eigene Verbindung wissen wir nicht, ob der Partner da ist
                text: !bar.online ? "Keine Verbindung …" : !page.duo.partner ? "Kein Partner" : page.partnerName
                on: bar.online && page.status.partnerOnline === true
            }
            ToolButton {
                id: moreButton
                text: "⋯"
                font.pixelSize: 20
                font.weight: Font.Bold
                Material.foreground: Theme.muted
                onClicked: barMenu.popup(moreButton, 0, moreButton.height)
                Menu {
                    id: barMenu
                    Material.background: Theme.window
                    MenuItem { text: "Code kopieren"; onTriggered: Hub.copyText(bar.code) }
                    MenuItem { text: "Session verlassen (Spieler " + page.mySlot + ")"; onTriggered: page.confirmLeave = true }
                }
            }
        }
    }

    component Presence: RowLayout {
        id: presence
        property string text
        property bool on: false
        spacing: 6
        Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: presence.on ? "#50e880" : Theme.muted }
        Label { text: presence.text; font.pixelSize: 13; color: presence.on ? Theme.text : Theme.muted }
    }

    // Reiter wie der schlichte Umschalter; „Offen“ mit Zahl, solange etwas zu klären ist
    component DuoTabs: Rectangle {
        id: tabs
        readonly property int todo: page.hasLinks ? (page.links.todo || 0) : 0
        Layout.fillWidth: true
        implicitHeight: 42
        radius: 21
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
        RowLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 0
            Repeater {
                model: [{ key: "team", text: "Team" }, { key: "box", text: "Box" },
                        { key: "grave", text: "Friedhof" }, { key: "open", text: "Offen" }]
                delegate: AbstractButton {
                    id: tab
                    required property var modelData
                    readonly property bool on: page.view === modelData.key
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    hoverEnabled: true
                    onClicked: page.view = modelData.key
                    background: Rectangle {
                        radius: height / 2
                        color: tab.on ? Theme.accent : tab.hovered ? Theme.surfaceHover : Theme.surface
                    }
                    contentItem: Item {
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            Label {
                                text: tab.modelData.text
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: tab.on ? Theme.accentText : Theme.muted
                            }
                            Rectangle {
                                visible: tab.modelData.key === "open" && tabs.todo > 0
                                implicitWidth: Math.max(18, todoText.implicitWidth + 8)
                                implicitHeight: 18
                                radius: 9
                                color: Theme.warning
                                Label {
                                    id: todoText
                                    anchors.centerIn: parent
                                    text: tabs.todo
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: Theme.accentText
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Ein Team (6 Kacheln wie auf der Team-Seite) mit Name, Orden und Live/Kampf/Letzter Stand
    component TeamBlock: ColumnLayout {
        id: block
        property var side: ({})
        property string title
        property string ownerLabel: ""
        property bool showHeader: true
        property bool live: false
        property bool battle: false
        Layout.fillWidth: true
        spacing: 10
        RowLayout {
            visible: block.showHeader
            Layout.fillWidth: true
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label {
                    Layout.fillWidth: true
                    text: block.title
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: Theme.text
                    wrapMode: Text.WordWrap
                }
                Label {
                    Layout.fillWidth: true
                    text: (block.side.champion ? "Champ" : (block.side.badges || 0) + " Orden")
                          + " · " + (block.side.playTime || "") + " h"
                          + (block.side.dead > 0 ? " · " + block.side.dead + " tot" : "")
                    font.pixelSize: 12
                    color: Theme.muted
                }
            }
            LiveChip { lost: !block.live; inBattle: block.live && block.battle }
        }
        Hint {
            visible: !block.side.team || block.side.team.length === 0
            text: "Noch keine Pokémon im Team."
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.topMargin: 6      // Platz für die Schildchen auf dem oberen Rand
            columns: 2
            columnSpacing: 10
            rowSpacing: 14
            Repeater {
                model: block.side.team || []
                delegate: MonTile {
                    required property var modelData
                    mon: modelData
                    death: modelData.dead ? ({ level: modelData.deathLevel }) : undefined
                    mark: page.hasLinks && page.links.marks ? page.links.marks[modelData.key] : undefined
                    partners: page.hasLinks && page.links.partners ? (page.links.partners[modelData.key] || []) : []
                    // Schublade mit Moveset/Details + allen Soul-Link-Zeilen (auch ohne Paar für Partner-Moveset)
                    onClicked: {
                        const ids = page.hasLinks && page.links.byKey ? (page.links.byKey[modelData.key] || []) : []
                        if (ids.length > 0 || !modelData.egg)
                            pairSheet.openRows(ids, modelData, block.ownerLabel || block.title)
                        else
                            page.openPokedex(modelData)
                    }
                }
            }
        }
    }

    component Hint: Label {
        Layout.fillWidth: true
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        font.pixelSize: 13
        color: Theme.muted
    }

    // Großer Knopf in Akzentfarbe (Erstellen, Beitreten); gesperrt grau
    component BigButton: AbstractButton {
        id: big
        Layout.fillWidth: true
        implicitHeight: 48
        hoverEnabled: true
        background: Rectangle {
            radius: 12
            color: !big.enabled ? Theme.surface : big.down ? Theme.tint(Theme.accent, "#000000", 0.15)
                 : big.hovered ? Theme.tint(Theme.accent, "#ffffff", 0.12) : Theme.accent
        }
        contentItem: Label {
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: big.text
            font.pixelSize: 15
            font.weight: Font.Bold
            color: big.enabled ? Theme.accentText : Theme.muted
        }
    }

    component ErrorBox: Rectangle {
        Layout.fillWidth: true
        implicitHeight: errorRow.implicitHeight + 8
        radius: 12
        color: Theme.tint(Theme.window, "#ff8f9f", 0.14)
        border.width: 1
        border.color: Theme.tint(Theme.window, "#ff8f9f", 0.55)
        RowLayout {
            id: errorRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 14
            anchors.rightMargin: 2
            Label {
                Layout.fillWidth: true
                text: page.errorText(page.error)
                wrapMode: Text.WordWrap
                font.pixelSize: 13
                color: Theme.text
            }
            ToolButton {
                text: "✕"
                font.pixelSize: 14
                Material.foreground: Theme.muted
                onClicked: Hub.duoClearError()
            }
        }
    }

    // Rückfrage im Inhalt (kein eigenes Fenster): Titel, Text, Abbrechen / OK
    component ConfirmBox: Rectangle {
        id: confirm
        property string title
        property string text
        property string okText: "OK"
        property bool danger: true
        signal ok()
        signal cancel()
        Layout.fillWidth: true
        implicitHeight: confirmColumn.implicitHeight + 24
        radius: 12
        color: Theme.tint(Theme.window, confirm.danger ? Theme.deadRed : Theme.accent, 0.16)
        border.width: 1
        border.color: Theme.tint(Theme.window, confirm.danger ? Theme.deadRed : Theme.accent, 0.6)
        ColumnLayout {
            id: confirmColumn
            x: 14; y: 12
            width: parent.width - 28
            spacing: 6
            Label {
                Layout.fillWidth: true
                text: confirm.title
                font.pixelSize: 15
                font.weight: Font.Bold
                color: Theme.text
                wrapMode: Text.WordWrap
            }
            Label {
                Layout.fillWidth: true
                text: confirm.text
                font.pixelSize: 13
                color: Theme.muted
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                Button { text: "Abbrechen"; flat: true; onClicked: confirm.cancel() }
                Button {
                    text: confirm.okText
                    highlighted: true
                    Material.accent: confirm.danger ? Theme.deadRed : Theme.accent
                    onClicked: confirm.ok()
                }
            }
        }
    }

    // ── Paar-Schublade: eine oder mehrere Zeilen (Bisaflor mit zwei Partnern, „Anders …“), Partner wählen ──
    // Wie die Details auf der Team-Seite: Popup an der Seite, Einfahren über „slide“ (nie y animieren, QML-Fallen).
    // Zeigt immer den neuesten Stand der Zeilen – sonst den beim Antippen; sind sie ganz weg, geht sie zu.
    function actLists(rows) {
        // „Als tot markieren“ für dasselbe Pokémon nur einmal (Bisaflor mit zwei Partnern steht in zwei Zeilen)
        const shown = {}
        return rows.map(r => (r.acts || []).filter(a => {
            if (a.act !== "kill")
                return true
            if (shown[a.a])
                return false
            shown[a.a] = true
            return true
        }))
    }

    Popup {
        id: pairSheet
        property var ids: []
        property var snapshots: ({})
        property var pokedex: null          // Team-Kachel: Schnappschuss + „Im Pokédex ansehen“
        property string detailKey: ""       // Schlüssel des angetippten Team-Pokémon (KP/Status live über Hub.duo)
        property string detailOwner: ""
        property string pickKey: ""         // "" = Details/Knöpfe, sonst Partner-Auswahl für dieses Pokémon
        property string confirm: ""         // offene Rückfrage: "act:…" oder Schlüssel des Shiny-Kandidaten
        readonly property var detailMon: (page.duo, detailKey !== "" ? (page.liveTeamMon(detailKey) || pokedex) : null)
        readonly property var rows: (page.links, pairSheet.ids.map(id => page.row(id) || pairSheet.snapshots[id]).filter(r => !!r))
        readonly property var acts: page.actLists(rows)

        function openRows(rowIds, mon, owner) {
            const snap = {}
            for (const id of rowIds) {
                const r = page.row(id)
                if (r)
                    snap[id] = r
            }
            ids = rowIds
            snapshots = snap
            pokedex = mon || null
            detailKey = mon && mon.key ? mon.key : ""
            detailOwner = owner || ""
            pickKey = ""
            confirm = ""
            sheetFlick.contentY = 0
            open()
        }
        function openPick(rowIds, key) {
            openRows(rowIds, null)
            pickKey = key
        }
        function showPick(key) {
            pickKey = key
            confirm = ""
            sheetFlick.contentY = 0
        }
        function done() {
            confirm = ""
            close()
        }

        width: page.width
        height: Math.min(page.height * 0.88, sheetColumn.implicitHeight + 2 * Theme.pad + 8)
        x: 0
        y: page.height - height
        padding: 0
        clip: true
        modal: true
        dim: false   // kein Schleier (Nico: nichts halbtransparent); Klicken daneben schließt trotzdem
        background: null
        onAboutToShow: pairSheetBody.y = pairSheet.height > 0 ? pairSheet.height : page.height * 0.6
        onOpened: pairSheetBody.y = 0
        enter: Transition {
            YAnimator {
                target: pairSheetBody
                from: pairSheet.height > 0 ? pairSheet.height : page.height * 0.6
                to: 0
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        exit: Transition {
            YAnimator {
                target: pairSheetBody
                from: 0
                to: pairSheet.height
                duration: 140
                easing.type: Easing.InCubic
            }
        }
        onClosed: { confirm = ""; pickKey = "" }

        // Zeilen weg (z. B. Session verlassen) → zu
        Connections {
            target: Hub
            function onDuoLinksChanged() {
                if (pairSheet.opened && (page.mySlot === 0 || (!pairSheet.detailMon && (!page.hasLinks || pairSheet.rows.length === 0))))
                    pairSheet.close()
            }
        }

        contentItem: Item {
            Rectangle {
                id: pairSheetBody
                width: parent.width
                height: parent.height
                color: Theme.window
                topLeftRadius: 20
                topRightRadius: 20
                border.color: Theme.tint(Theme.line, Theme.accent, 0.4)
                border.width: 1

                Flickable {
                    id: sheetFlick
                    anchors.fill: parent
                    contentHeight: sheetColumn.implicitHeight + 2 * Theme.pad
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollIndicator.vertical: ScrollIndicator { }

            ColumnLayout {
                id: sheetColumn
                x: Theme.pad
                y: Theme.pad
                width: parent.width - 2 * Theme.pad
                spacing: 10

                // Griff
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 40
                    implicitHeight: 4
                    radius: 2
                    color: Theme.line
                }

                // Pokémon-Details + Live-KP + Moveset (beim Antippen einer Team-Kachel, Nico 16.12.2026)
                TeamMonDetail {
                    visible: pairSheet.pickKey === "" && !!pairSheet.detailMon
                    mon: pairSheet.detailMon || ({})
                    owner: pairSheet.detailOwner
                }
                Rectangle {
                    visible: pairSheet.pickKey === "" && !!pairSheet.detailMon && pairSheet.rows.length > 0
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.line
                }

                // Knöpfe der Zeilen
                Repeater {
                    model: pairSheet.pickKey === "" ? pairSheet.rows : []
                    delegate: ColumnLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle { visible: index > 0; Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
                        PairActions { row: modelData; acts: pairSheet.acts[index] || []; labels: index === 0 }
                    }
                }
                SheetButton {
                    visible: pairSheet.pickKey === "" && !!pairSheet.pokedex && !pairSheet.pokedex.egg
                             && (!Hub.features || Hub.features.pokedex !== false)
                    text: "Im Pokédex ansehen"
                    onClicked: {
                        const m = pairSheet.pokedex
                        pairSheet.close()
                        page.openPokedex(m)
                    }
                }

                // Partner wählen
                PickPartner { visible: pairSheet.pickKey !== "" }
            }
                }
            }
        }
    }

    // Details eines Team-Pokémon in der Duo-Schublade: Kopf + Live-KP neben den Typen, Fähigkeit/Item/Wesen (+Wirkung), Attacken
    component TeamMonDetail: ColumnLayout {
        id: td
        property var mon: ({})
        property string owner: ""
        readonly property int hp: mon.hp || 0
        readonly property int maxHp: mon.maxHp || 0
        readonly property real hpPct: maxHp > 0 ? Math.max(0, Math.min(100, hp * 100 / maxHp)) : 0
        readonly property color hpCol: Theme.hpColor(hpPct)
        readonly property string statusTag: mon.dead ? "☠ TOT" : (mon.fainted ? "K.O." : (mon.status || ""))
        Layout.fillWidth: true
        spacing: 12

        // Kopf: Sprite + Name + Art/Lv + Typen & Live-KP nebeneinander
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Image {
                Layout.preferredWidth: 68
                Layout.preferredHeight: 68
                asynchronous: true
                source: td.mon.egg ? "" : Theme.spriteUrl(td.mon.sprite, td.mon.female)
                sourceSize: Theme.smoothSprites ? Qt.size(136, 136) : Qt.size(0, 0)
                smooth: Theme.smoothSprites
                mipmap: Theme.smoothSprites
                fillMode: Image.PreserveAspectFit
                onStatusChanged: {
                    if (status === Image.Error && !td.mon.egg) {
                        const fb = Theme.spriteFallbackUrl(td.mon.sprite, td.mon.female)
                        if (fb !== "" && String(source) !== fb)
                            source = fb
                    }
                }
                layer.enabled: td.mon.fainted === true || td.mon.dead === true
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
                        text: td.mon.nick || ""
                        font.pixelSize: 19
                        font.weight: Font.Bold
                        color: Theme.text
                        elide: Text.ElideRight
                    }
                    GenderMark { gender: td.mon.egg ? 2 : (td.mon.gender ?? 2) }
                }
                Label {
                    Layout.fillWidth: true
                    text: (td.mon.egg ? "Ei" : (td.mon.name || "")
                           + (td.mon.formName ? " (" + td.mon.formName + ")" : "")
                           + " · Lv " + (td.mon.level || 0) + (td.mon.shiny ? "  ✦" : ""))
                          + (td.owner !== "" ? " · " + td.owner : "")
                    font.pixelSize: 12
                    color: Theme.muted
                    elide: Text.ElideRight
                }
                // Typen + Live-KP-Leiste direkt daneben (Nico, 16.12.2026)
                RowLayout {
                    visible: !td.mon.egg
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    spacing: 8
                    Row {
                        spacing: 4
                        Repeater {
                            model: td.mon.types || []
                            TypeChip {
                                required property var modelData
                                enabled: false
                                small: true
                                typeId: modelData
                                text: Hub.types[modelData] ? Hub.types[modelData].de : "???"
                            }
                        }
                    }
                    ColumnLayout {
                        visible: td.maxHp > 0
                        Layout.fillWidth: true
                        Layout.minimumWidth: 88
                        spacing: 3
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Label {
                                text: td.hp + "/" + td.maxHp + " KP"
                                font.pixelSize: 11
                                font.family: "Consolas"
                                font.weight: Font.Bold
                                color: td.hpCol
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: td.statusTag !== ""
                                implicitWidth: stLbl.implicitWidth + 8
                                implicitHeight: 15
                                radius: 4
                                color: Theme.statusColor(td.statusTag)
                                Label {
                                    id: stLbl
                                    anchors.centerIn: parent
                                    text: td.statusTag
                                    font.pixelSize: 9
                                    font.weight: Font.Black
                                    color: Theme.onColor(Theme.statusColor(td.statusTag))
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6
                            radius: 3
                            color: Theme.bg
                            Rectangle {
                                width: parent.width * td.hpPct / 100
                                height: parent.height
                                radius: 3
                                color: td.hpCol
                            }
                        }
                    }
                }
            }
        }

        // Fähigkeit, Item, Wesen (mit +/− bzw. Neutral direkt im Wesen-Feld)
        RowLayout {
            visible: !td.mon.egg && !!(td.mon.ability || td.mon.item || td.mon.nature)
            Layout.fillWidth: true
            spacing: 8
            FactPill {
                label: "Fähigkeit"
                value: td.mon.ability || "—"
            }
            FactPill {
                label: "Item"
                value: td.mon.item || "—"
            }
            FactPill {
                label: "Wesen"
                value: td.mon.nature || "—"
                sub: td.mon.natureEffect || ""
            }
        }

        // Attacken (4 Zeilen mit Typ-Farbbalken, Kategorie-Plakette und AP)
        Label {
            visible: !td.mon.egg && !!td.mon.moves && td.mon.moves.length > 0
            text: "ATTACKEN"
            font.pixelSize: 11
            font.weight: Font.Black
            font.letterSpacing: 1.2
            color: Theme.accent
        }
        ColumnLayout {
            visible: !td.mon.egg && !!td.mon.moves && td.mon.moves.length > 0
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: td.mon.egg ? [] : (td.mon.moves || [])
                RowLayout {
                    id: mvRow
                    required property var modelData
                    readonly property var catStyle: Theme.moveCat(modelData.cat || "status")
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        implicitWidth: 6
                        implicitHeight: 22
                        radius: 3
                        color: Theme.typeColor(mvRow.modelData.type)
                    }
                    Label {
                        Layout.fillWidth: true
                        text: mvRow.modelData.name || ""
                        font.pixelSize: 14
                        color: Theme.text
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        implicitWidth: catLbl.implicitWidth + 10
                        implicitHeight: 20
                        radius: 5
                        color: mvRow.catStyle[0]
                        Label {
                            id: catLbl
                            anchors.centerIn: parent
                            text: mvRow.catStyle[2]
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: mvRow.catStyle[1]
                        }
                    }
                    Label {
                        text: "AP " + (mvRow.modelData.pp ?? 0) + "/" + (mvRow.modelData.maxPp ?? 0)
                        font.pixelSize: 12
                        font.family: "Consolas"
                        color: (mvRow.modelData.pp ?? 1) === 0 ? Theme.faintRed : Theme.muted
                    }
                }
            }
        }
    }

    component FactPill: Rectangle {
        id: fp
        property string label: ""
        property string value: ""
        property string sub: ""
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        implicitHeight: fpCol.implicitHeight + 14
        radius: 10
        color: Theme.surface
        border.width: 1
        border.color: Theme.line
        ColumnLayout {
            id: fpCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 1
            Label {
                Layout.fillWidth: true
                text: fp.label
                font.pixelSize: 11
                color: Theme.muted
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                text: fp.value
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.text
                elide: Text.ElideRight
            }
            Label {
                visible: fp.sub !== ""
                Layout.fillWidth: true
                text: fp.sub
                font.pixelSize: 10
                color: fp.sub === "Neutral" ? Theme.muted : Theme.accent
                elide: Text.ElideRight
            }
        }
    }

    component PairActions: ColumnLayout {
        id: pa
        property var row: ({})
        property var acts: []
        property bool labels: false
        Layout.fillWidth: true
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: pa.row.loc || ""
                font.pixelSize: 17
                font.weight: Font.Bold
                color: Theme.text
                wrapMode: Text.WordWrap
            }
            SrcBadge { kind: pa.row.src || ""; text: pa.row.srcText || "" }
        }
        RowLayout {
            visible: pa.labels
            Layout.fillWidth: true
            Layout.leftMargin: 2
            spacing: 0
            Label { Layout.fillWidth: true; Layout.preferredWidth: 1.2; text: "Du"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.muted }
            Item { implicitWidth: 26 }
            Label { Layout.fillWidth: true; Layout.preferredWidth: 1; text: page.partnerName; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.muted }
        }
        PairBody { row: pa.row }
        Label {
            Layout.fillWidth: true
            visible: pa.row.type !== "solo" && pa.row.type !== "ignored" && !!pa.row.note
            text: pa.row.note || ""
            font.pixelSize: 13
            color: pa.row.state === "team" ? Theme.tint(Qt.color(Theme.text), Theme.warning, 0.5) : Theme.muted
            wrapMode: Text.WordWrap
        }
        Label {
            Layout.fillWidth: true
            visible: !!pa.row.lockNote
            text: pa.row.lockNote || ""
            font.pixelSize: 13
            color: Theme.muted
            wrapMode: Text.WordWrap
        }
        Repeater {
            model: pa.acts
            delegate: ColumnLayout {
                id: actItem
                required property var modelData
                readonly property string confirmId: "act:" + modelData.act + ":" + (modelData.a || "") + ":" + (modelData.b || "")
                readonly property bool asking: !!modelData.confirm && pairSheet.confirm === confirmId
                Layout.fillWidth: true
                spacing: 0
                SheetButton {
                    visible: !actItem.asking
                    text: actItem.modelData.text
                    kind: actItem.modelData.kind || "normal"
                    onClicked: {
                        const a = actItem.modelData
                        if (a.act === "pick")
                            pairSheet.showPick(a.a)
                        else if (a.confirm)
                            pairSheet.confirm = actItem.confirmId   // Rückfrage erscheint an Stelle des Knopfs
                        else {
                            page.runAct(a)
                            pairSheet.done()
                        }
                    }
                }
                ConfirmBox {
                    visible: actItem.asking
                    title: actItem.modelData.confirm ? actItem.modelData.confirm.title : ""
                    text: actItem.modelData.confirm ? actItem.modelData.confirm.text : ""
                    okText: actItem.modelData.confirm ? actItem.modelData.confirm.ok : "OK"
                    onCancel: pairSheet.confirm = ""
                    onOk: {
                        page.runAct(actItem.modelData)
                        pairSheet.done()
                    }
                }
            }
        }
    }

    // Partner wählen (wie Hub openPicker): gleicher Fangort, ohne Partner, schon verknüpft
    component PickPartner: ColumnLayout {
        id: pick
        readonly property var info: (Hub.duoLinks, pairSheet.pickKey !== "" ? Hub.duoPick(pairSheet.pickKey) : ({}))
        readonly property var self: info.self || null
        readonly property var groups: info.groups || []
        readonly property var chosen: {
            if (pairSheet.confirm === "")
                return null
            for (const g of pick.groups)
                for (const it of g.items)
                    if (it.key === pairSheet.confirm)
                        return it
            return null
        }
        Layout.fillWidth: true
        spacing: 10

        Label {
            visible: !pick.self
            Layout.fillWidth: true
            text: "Das geht gerade nicht (Shiny-Link ist fest oder das Pokémon ist weg)."
            font.pixelSize: 14
            color: Theme.muted
            wrapMode: Text.WordWrap
        }
        RowLayout {
            visible: !!pick.self
            Layout.fillWidth: true
            spacing: 10
            MonIcon { mon: pick.self || ({}); scaleFactor: 2 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: "Partner wählen"; font.pixelSize: 18; font.weight: Font.Bold; color: Theme.text }
                Label {
                    Layout.fillWidth: true
                    text: pick.self ? pick.self.nick + " (" + (pick.self.mine ? "deins" : page.partnerName) + ") · " + (pick.info.loc || "") : ""
                    font.pixelSize: 13
                    color: Theme.muted
                    wrapMode: Text.WordWrap
                }
            }
        }
        ColumnLayout {
            visible: !!pick.self && !!pick.info.current
            Layout.fillWidth: true
            spacing: 4
            Label { text: "Jetzt verknüpft mit"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.muted }
            PairChip { Layout.fillWidth: true; mon: pick.info.current || ({}) }
        }
        // Shiny: Link wird fest – vorher fragen
        ConfirmBox {
            visible: !!pick.chosen
            title: "Shiny-Link festlegen?"
            text: pick.chosen && pick.self
                  ? pick.self.nick + " und " + pick.chosen.nick + " werden per Shiny-Link verknüpft. Danach können weder du noch "
                    + page.partnerName + " ihn ändern. Wer schon einen Partner hat, behält ihn (dann zwei)." : ""
            okText: "Festlegen"
            onCancel: pairSheet.confirm = ""
            onOk: {
                Hub.duoLinkAction("link", pairSheet.pickKey, pick.chosen.key)
                pairSheet.done()
            }
        }
        Label {
            visible: !!pick.self && pick.groups.length === 0
            text: "Keine Pokémon auf der anderen Seite frei."
            font.pixelSize: 13
            color: Theme.muted
        }
        Repeater {
            model: pick.self ? pick.groups : []
            delegate: ColumnLayout {
                id: pickGroup
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Label {
                    Layout.leftMargin: 4
                    Layout.topMargin: 4
                    text: (pickGroup.modelData.title || "").toUpperCase()
                    font.pixelSize: 11
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                    color: Theme.accent
                }
                Repeater {
                    model: pickGroup.modelData.items || []
                    delegate: PickItem {
                        required property var modelData
                        item: modelData
                        onClicked: {
                            if (modelData.lock) {
                                pairSheet.confirm = modelData.key
                                sheetFlick.contentY = 0
                            } else {
                                Hub.duoLinkAction("link", pairSheet.pickKey, modelData.key)
                                pairSheet.done()
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            TextAction { text: "Zurück"; tone: Theme.muted; onClicked: { pairSheet.pickKey = ""; pairSheet.confirm = "" } }
            TextAction {
                visible: !!pick.self
                text: "Ohne Partner lassen"
                onClicked: {
                    Hub.duoLinkAction("none", pairSheet.pickKey, "")
                    pairSheet.done()
                }
            }
        }
    }

    // Ein Kandidat: Symbol, Name, Lv · Ort (⇄ aktueller Partner), rechts wo er ist bzw. „Shiny-Link“
    component PickItem: AbstractButton {
        id: pi
        property var item: ({})
        readonly property bool dead: item.dead === true
        Layout.fillWidth: true
        implicitHeight: piRow.implicitHeight + 12
        hoverEnabled: true
        background: Rectangle { radius: 12; color: pi.hovered ? Theme.surfaceHover : Theme.surface }
        contentItem: Item {
            RowLayout {
                id: piRow
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8
                MonIcon { mon: pi.item; scaleFactor: 1; grey: pi.dead }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label {
                        Layout.fillWidth: true
                        text: (pi.item.nick || "") + (pi.item.shiny ? " ✦" : "") + (pi.item.egg ? "" : "  Lv " + pi.item.level)
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: pi.dead ? Theme.muted : Theme.text
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: pi.item.sub || ""
                        font.pixelSize: 12
                        color: Theme.muted
                        wrapMode: Text.WordWrap
                    }
                }
                ColumnLayout {
                    spacing: 0
                    Label {
                        Layout.alignment: Qt.AlignRight
                        text: pi.item.where || ""
                        font.pixelSize: 12
                        color: pi.dead ? Theme.tint(Qt.color(Theme.muted), Theme.deadRed, 0.6) : Theme.muted
                    }
                    Label {
                        Layout.alignment: Qt.AlignRight
                        visible: pi.item.lock === true
                        text: "Shiny-Link"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.tint(Qt.color(Theme.text), Theme.highlight, 0.6)
                    }
                }
            }
        }
    }
}
