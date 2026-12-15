// PokéHub Emu – Typen-Seite (Vorlage und Gestaltung: Hub Typrechner/). Gen 4 = Platin: kein Fee-Typ,
// Stahl widersteht Geist und Unlicht. Drei Felder: Angriff → Verteidiger, 2. Typ. Angetippte Typen füllen das aktive Feld.
// Die Rechnung macht nuzlocke-core (über Hub.*), hier wird nur angezeigt.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQuick.Shapes
import PokeHub

Page {
    id: page
    title: "Typen"
    background: Rectangle { color: Theme.bg }

    property int atk: -1
    property int def1: -1
    property int def2: -1
    property string active: "def1"   // Feld, das der nächste angetippte Typ füllt: "atk", "def1", "def2"

    readonly property var types: Hub.types
    readonly property bool hasAtk: atk >= 0
    readonly property bool hasDef: def1 >= 0
    readonly property var defense: hasDef ? Hub.defenseProfile(def1, def2) : ({})
    readonly property var offense: hasAtk ? Hub.offenseProfile(atk) : ({})
    readonly property real matchup: hasAtk && hasDef ? Hub.effectiveness(atk, def1, def2) : -1
    readonly property var examples: hasDef ? (Hub.revision, Hub.speciesWithTypes(def1, def2)) : []

    function typeName(t) { return t >= 0 && t < types.length ? types[t].de : "" }
    function defName() { return typeName(def1) + (def2 >= 0 ? " / " + typeName(def2) : "") }
    function multText(m) { return m >= 4 ? "×4" : m >= 2 ? "×2" : m >= 1 ? "×1" : m >= 0.5 ? "×½" : m > 0 ? "×¼" : "×0" }
    function matchupText(m) {
        return m >= 4 ? "Extrem effektiv" : m >= 2 ? "Sehr effektiv" : m >= 1 ? "Neutral"
             : m >= 0.5 ? "Nicht sehr effektiv" : m > 0 ? "Kaum wirksam" : "Keine Wirkung"
    }
    function roleName(r) { return r === "atk" ? "Angriff" : r === "def1" ? "Verteidiger" : "2. Typ" }

    function pick(t) {
        if (active === "atk") {
            atk = (atk === t) ? -1 : t
            if (atk >= 0 && def1 < 0)
                active = "def1"
            return
        }
        // Verteidiger: schon gewählten Typ antippen = wieder abwählen (2. Typ rückt nach)
        if (t === def1) { def1 = def2; def2 = -1; active = "def1"; return }
        if (t === def2) { def2 = -1; return }
        if (active === "def1" || def1 < 0) {
            def1 = t
            if (def2 < 0)
                active = "def2"
        } else {
            def2 = t
        }
    }
    function clearSlot(role) {
        if (role === "atk") atk = -1
        else if (role === "def1") { def1 = def2; def2 = -1 }
        else def2 = -1
        active = role === "def2" && def1 < 0 ? "def1" : role
    }
    function clearAll() { atk = -1; def1 = -1; def2 = -1; active = "def1" }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 2 * Theme.pad
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }

        ColumnLayout {
            id: col
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: Theme.gap

            // ── Auswahl ──
            Card {
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Slot { role: "atk"; typeId: page.atk; placeholder: "Typ wählen" }
                    Label {
                        text: "→"
                        font.pixelSize: 18
                        color: Theme.accent
                        opacity: 0.7
                    }
                    Slot { role: "def1"; typeId: page.def1; placeholder: "Typ wählen" }
                    Slot { role: "def2"; typeId: page.def2; placeholder: "optional" }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Label {
                        Layout.fillWidth: true
                        text: "Typ für <font color='" + Theme.accent + "'><b>" + page.roleName(page.active) + "</b></font> antippen"
                        textFormat: Text.StyledText
                        font.pixelSize: 13
                        color: Theme.muted
                    }
                    Label {
                        visible: page.hasAtk || page.hasDef
                        text: "Leeren"
                        font.pixelSize: 13
                        color: clearArea.containsMouse ? Theme.text : Theme.muted
                        MouseArea {
                            id: clearArea
                            anchors.fill: parent
                            anchors.margins: -8
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.clearAll()
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 8
                    rowSpacing: 8
                    Repeater {
                        model: page.types
                        TypeChip {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            typeId: modelData.id
                            text: modelData.de
                            selected: modelData.id === page.atk || modelData.id === page.def1 || modelData.id === page.def2
                            onClicked: page.pick(modelData.id)
                        }
                    }
                }
            }

            // ── Ergebnis: Angriff gegen Verteidiger ──
            Card {
                visible: page.matchup >= 0
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16
                    Label {
                        text: page.multText(page.matchup)
                        font.pixelSize: 36
                        font.weight: Font.Black
                        color: Theme.multColor(page.matchup)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Label {
                            Layout.fillWidth: true
                            text: page.matchupText(page.matchup)
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            color: Theme.text
                        }
                        RowLayout {
                            spacing: 6
                            TypeIcon { typeId: page.atk; size: 20 }
                            Label { text: page.typeName(page.atk); font.pixelSize: 13; color: Theme.muted }
                            Label { text: "gegen"; font.pixelSize: 13; color: Theme.muted; opacity: 0.7 }
                            TypeIcon { typeId: page.def1; size: 20 }
                            TypeIcon { typeId: page.def2; size: 20; visible: page.def2 >= 0 }
                            Label { text: page.defName(); font.pixelSize: 13; color: Theme.muted; Layout.fillWidth: true; elide: Text.ElideRight }
                        }
                    }
                }
            }

            // ── Verteidiger ──
            Card {
                visible: page.hasDef
                heading: page.defName() + " verteidigt"
                sub: "Gegen Attacken jedes Typs"
                EffectRow { mult: 4; label: "Doppelt schwach"; list: page.defense.x4 || [] }
                EffectRow { mult: 2; label: "Schwach"; list: page.defense.x2 || [] }
                EffectRow { mult: 0.5; label: "Resistent"; list: page.defense.x05 || [] }
                EffectRow { mult: 0.25; label: "Doppelt resistent"; list: page.defense.x025 || [] }
                EffectRow { mult: 0; label: "Immun"; list: page.defense.x0 || [] }
            }

            // ── Angreifer ──
            Card {
                visible: page.hasAtk
                heading: page.typeName(page.atk) + "-Attacken"
                sub: "Gegen einzelne Typen"
                EffectRow { mult: 2; label: "Sehr effektiv"; list: page.offense.x2 || [] }
                EffectRow { mult: 0.5; label: "Nicht sehr effektiv"; list: page.offense.x05 || [] }
                EffectRow { mult: 0; label: "Keine Wirkung"; list: page.offense.x0 || [] }
            }

            // ── Pokémon mit dieser Kombination ──
            Card {
                visible: page.hasDef && page.examples.length > 0
                heading: "Pokémon mit " + page.defName()
                sub: page.examples.length + " in " + Hub.gameName + " (" + Hub.dataLabel + ")"
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: page.examples
                        Label {
                            required property var modelData
                            text: modelData.name
                            font.pixelSize: 13
                            color: Theme.text
                            leftPadding: 10; rightPadding: 10; topPadding: 5; bottomPadding: 5
                            background: Rectangle { radius: 13; color: Theme.surface; border.color: Theme.line }
                        }
                    }
                }
            }

            // Noch nichts gewählt
            Rectangle {
                Layout.fillWidth: true
                visible: !page.hasAtk && !page.hasDef
                implicitHeight: emptyText.implicitHeight + 56
                radius: Theme.radius
                color: "transparent"
                Shape {
                    id: emptyFrame
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.line
                        strokeWidth: 1
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [4, 3]
                        fillColor: "transparent"
                        // Achtung: parent wäre hier der ShapePath (kein Item) → Größe über die id
                        PathRectangle { x: 0.5; y: 0.5; width: emptyFrame.width - 1; height: emptyFrame.height - 1; radius: Theme.radius }
                    }
                }
                Label {
                    id: emptyText
                    anchors.centerIn: parent
                    width: parent.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: "Wähle oben einen Angriffstyp, einen Verteidiger – oder beides."
                    font.pixelSize: 14
                    color: Theme.muted
                }
            }
        }
    }

    // ── Bausteine ──

    // Auswahlfeld (Angriff / Verteidiger / 2. Typ) wie im Hub (.slot): leer gestrichelt, gefüllt in der Typfarbe
    component Slot: AbstractButton {
        id: slot
        required property string role
        property int typeId: -1
        property string placeholder
        readonly property bool isActive: page.active === role
        readonly property bool filled: typeId >= 0
        readonly property color tc: Theme.typeColor(typeId)

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 100
        focusPolicy: Qt.NoFocus
        hoverEnabled: true
        onClicked: page.active = role

        background: Item {
            // gefüllt: volle Typfarbe, aktiv mit weißem Ring
            Rectangle {
                anchors.fill: parent
                radius: 16
                visible: slot.filled
                color: slot.hovered ? Qt.lighter(slot.tc, 1.08) : slot.tc
                border.width: slot.isActive ? 3 : 0
                border.color: "#ffffff"
            }
            // leer: deckende Fläche; aktiv mit durchgehendem Rand in Akzentfarbe
            Rectangle {
                anchors.fill: parent
                radius: 16
                visible: !slot.filled
                color: slot.hovered && !slot.isActive ? Theme.surfaceHover : Theme.surface
                border.width: slot.isActive ? 2 : 0
                border.color: Theme.accent
            }
            // leer und nicht aktiv: gestrichelter Rand
            Shape {
                anchors.fill: parent
                visible: !slot.filled && !slot.isActive
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: slot.hovered ? Theme.accent : "#4a4e85"
                    strokeWidth: 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [4, 3]
                    fillColor: "transparent"
                    PathRectangle { x: 0.5; y: 0.5; width: slot.width - 1; height: slot.height - 1; radius: 16 }
                }
            }
        }

        contentItem: Item {
            Label {
                anchors.top: parent.top
                anchors.topMargin: 2
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.roleName(slot.role)
                font.pixelSize: 10
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.8
                color: slot.filled ? Theme.onColor(slot.tc) : slot.isActive ? Theme.accent : Theme.muted
                opacity: slot.filled ? 0.8 : 1
            }
            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 8
                spacing: 5
                visible: slot.filled
                TypeIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    typeId: slot.typeId
                    size: 32
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, slot.width - 12)
                    text: page.typeName(slot.typeId)
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.onColor(slot.tc)
                    elide: Text.ElideRight
                }
            }
            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 8
                spacing: 5
                visible: !slot.filled
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 28; height: 28; radius: 14
                    color: Theme.surfaceHover
                    border.color: Theme.line
                    Label {
                        anchors.centerIn: parent
                        text: "+"
                        font.pixelSize: 17
                        color: slot.isActive ? Theme.accent : Theme.muted
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: slot.placeholder
                    font.pixelSize: 12
                    color: Theme.muted
                }
            }
        }

        // ✕ unten rechts: Feld leeren (oben ist zu wenig Platz neben „VERTEIDIGER“)
        AbstractButton {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: 5
            width: 22
            height: 22
            visible: slot.filled
            focusPolicy: Qt.NoFocus
            hoverEnabled: true
            onClicked: page.clearSlot(slot.role)
            background: Rectangle { radius: 11; color: Qt.darker(slot.tc, parent.hovered ? 1.7 : 1.4) }
            contentItem: Label {
                text: "✕"
                font.pixelSize: 10
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.text
            }
        }
    }
}
