// PokéHub Emu – Schadensrechner (Vorlage: Hub DamageCalc/). Formel der Generation des Spiels (Gen 4 Platin, Gen 5 S2/W2)
// aus nuzlocke-core (Hub.damage), geprüft gegen den echten Hub-Code. Welche Werte eine Attacke benutzt (Schmarotzer:
// Angriff des Ziels, Psychoschock: Verteidigung), sagt der Kern (move.atkStat/defStat). Aufbau: Angreifer → Attacke → Verteidiger → Kampf → Ergebnis; unten eine feste Kurzfassung.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Schaden"
    background: Rectangle { color: Theme.bg }

    // ── Angreifer ──
    property int atkSpecies: 0
    property int atkForm: -1
    property int atkLevel: 50
    property int atkNature: 0
    property string atkAbility: ""
    property string atkItem: ""
    property var atkIv: [31, 31, 31, 31, 31, 31]
    property var atkEv: [0, 0, 0, 0, 0, 0]
    property int atkStageAtk: 0
    property int atkStageSpA: 0
    property int atkStageSpe: 0
    property bool atkPar: false
    property bool showAtkMore: false
    // ── Attacke ──
    property var move: null            // { id, name, type, cat, power, varPower }
    property int power: 0              // eigene Stärke bei variabler Stärke
    property bool pickingMove: move === null

    property string shownGame          // Spiel, für das die Formen gewählt wurden (beim Start gesetzt, keine Bindung)
    Component.onCompleted: shownGame = Hub.gameName

    // Daten gewechselt (anderes Spiel oder Original ↔ ROM): Gewähltes an die neuen Daten anpassen
    Connections {
        target: Hub
        function onDataChanged() {
            const otherGame = Hub.gameName !== page.shownGame
            page.shownGame = Hub.gameName
            // Pokémon, die es im Spiel nicht gibt (Victini → Platin), neu wählen; Form-Nummern zählt jedes Spiel
            // anders (Arceus: Platin hat „???“ mittendrin)
            if (page.atkSpecies > Hub.speciesCount)
                page.setAttacker(0)
            else if (otherGame)
                page.atkForm = -1
            if (page.defSpecies > Hub.speciesCount)
                page.setDefender(0)
            else if (otherGame)
                page.defForm = -1
            // Items, die es dort nicht gibt (Juwel, Evolith in Platin)
            if (!Hub.itemOptions(page.atkSpecies, true).some(o => o.value === page.atkItem))
                page.atkItem = ""
            if (!Hub.itemOptions(page.defSpecies, false).some(o => o.value === page.defItem))
                page.defItem = ""
            // Attacke mit den neuen Werten (Typ/Stärke können in der ROM anders sein); gibt es sie nicht → neu wählen
            if (page.move) {
                const m = Hub.damageMove(page.move.id)
                if (m.id) {
                    page.move = m
                } else {
                    page.move = null
                    page.pickingMove = true
                }
            }
        }
    }
    // In der Seite ausgeführt, nicht in der Zeile: Die Trefferliste verschwindet beim Wählen, die Zeile mit ihr
    function chooseMove(m) {
        move = m
        power = 0
        pickingMove = false
        moveSearch.clear()
    }
    // ── Verteidiger ──
    property int defSpecies: 0
    property int defForm: -1
    property int defLevel: 50
    property int defNature: 0
    property string defAbility: ""
    property string defItem: ""
    property var defIv: [31, 31, 31, 31, 31, 31]
    property var defEv: [0, 0, 0, 0, 0, 0]
    property int defStageAtk: 0        // nur für Schmarotzer (Angriff des Ziels)
    property int defStageDef: 0
    property int defStageSpD: 0
    property int defStageSpe: 0
    property bool defPar: false
    property int defHp: 100
    property bool showDefMore: false
    // ── Kampf ──
    property string weather: "none"
    property bool burn: false
    property bool screens: false
    property bool pinch: false

    readonly property bool physical: move ? move.cat === "phys" : true
    // Werte, die in die Rechnung gehen: atk | spa | foeAtk (Angriff des Ziels) bzw. def | spd
    readonly property string atkStat: move && move.atkStat ? move.atkStat : (physical ? "atk" : "spa")
    readonly property string defStat: move && move.defStat ? move.defStat : (physical ? "def" : "spd")
    readonly property var atkAbilities: atkSpecies > 0 ? (Hub.revision, Hub.abilityOptions(atkSpecies, atkForm)) : []
    readonly property var defAbilities: defSpecies > 0 ? (Hub.revision, Hub.abilityOptions(defSpecies, defForm)) : []
    readonly property string moveTypeKey: move && Hub.types[move.type] ? Hub.types[move.type].key : ""
    readonly property bool pinchPossible: atkAbilities.some(a => a.value === atkAbilityEff && a.pinch !== "" && a.pinch === moveTypeKey)
    readonly property var moves: (Hub.revision, Hub.moveOptions(atkSpecies, atkForm, moveSearch.text))
    readonly property var result: atkSpecies > 0 && defSpecies > 0 && move ? (Hub.revision, Hub.damage({
        atk: { species: atkSpecies, form: atkForm, level: atkLevel, nature: atkNature, iv: atkIv, ev: atkEv,
               stageAtk: atkStageAtk, stageSpA: atkStageSpA, stageSpe: atkStageSpe, ability: atkAbilityEff, item: atkItem, par: atkPar },
        def: { species: defSpecies, form: defForm, level: defLevel, nature: defNature, iv: defIv, ev: defEv,
               stageAtk: defStageAtk, stageDef: defStageDef, stageSpD: defStageSpD, stageSpe: defStageSpe, ability: defAbilityEff,
               item: defItem, par: defPar },
        move: move.id, power: power, burn: burn, screens: screens, weather: weather, pinch: pinchPossible && pinch, hp: defHp
    })) : null

    // Wirksame Fähigkeit: die gewählte, wenn das Pokémon sie hat, sonst seine erste. Berechnet statt in einem
    // Änderungs-Handler gesetzt – das hätte während der Ergebnis-Berechnung geschrieben (Bindungsschleife).
    readonly property string atkAbilityEff: atkAbilities.some(a => a.value === atkAbility) ? atkAbility : (atkAbilities.length ? atkAbilities[0].value : "")
    readonly property string defAbilityEff: defAbilities.some(a => a.value === defAbility) ? defAbility : (defAbilities.length ? defAbilities[0].value : "")
    function setAttacker(id) { atkSpecies = id; atkForm = -1; atkAbility = ""; atkItem = "" }
    function setDefender(id) { defSpecies = id; defForm = -1; defAbility = ""; defItem = "" }
    function withValue(list, i, v) { const copy = list.slice(); copy[i] = v; return copy }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.implicitHeight + 2 * Theme.pad
        bottomMargin: summary.visible ? summary.height : 0
        boundsBehavior: Flickable.StopAtBounds
        ScrollIndicator.vertical: ScrollIndicator { }

        ColumnLayout {
            id: col
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad
            spacing: Theme.gap

            // ── Angreifer ──
            Card {
                kicker: "Angreifer"
                MonPicker {
                    speciesId: page.atkSpecies
                    form: page.atkForm
                    onChosen: (id) => page.setAttacker(id)
                    onFormChosen: (f) => page.atkForm = f
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.atkSpecies > 0
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Stepper { label: "Level"; value: page.atkLevel; from: 1; to: 100; onEdited: (v) => page.atkLevel = v }
                        Stepper {
                            label: page.atkStat === "foeAtk" ? "Ang.-Stufe Ziel" : page.atkStat === "atk" ? "Ang.-Stufe" : "Sp.Ang.-Stufe"
                            value: page.atkStat === "foeAtk" ? page.defStageAtk : page.atkStat === "atk" ? page.atkStageAtk : page.atkStageSpA
                            from: -6; to: 6; signedValue: true
                            onEdited: (v) => {
                                if (page.atkStat === "foeAtk") page.defStageAtk = v
                                else if (page.atkStat === "atk") page.atkStageAtk = v
                                else page.atkStageSpA = v
                            }
                        }
                    }
                    Picker {
                        Layout.fillWidth: true
                        label: "Fähigkeit"
                        options: page.atkAbilities
                        current: page.atkAbilityEff
                        onPicked: (v) => page.atkAbility = v
                    }
                    Picker {
                        Layout.fillWidth: true
                        label: "Item"
                        options: (Hub.revision, Hub.itemOptions(page.atkSpecies, true))
                        current: page.atkItem
                        onPicked: (v) => page.atkItem = v
                    }
                    MoreButton { text: "Wesen, IV/EV, Initiative"; open: page.showAtkMore; onClicked: page.showAtkMore = !page.showAtkMore }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: page.showAtkMore
                        spacing: 8
                        Picker {
                            Layout.fillWidth: true
                            label: "Wesen"
                            options: Hub.natureOptions()
                            current: page.atkNature
                            onPicked: (v) => page.atkNature = v
                        }
                        // Schmarotzer: IV/EV des Ziels (dessen Angriff zählt), sonst die eigenen
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            readonly property bool foe: page.atkStat === "foeAtk"
                            readonly property int stat: page.atkStat === "spa" ? 3 : 1
                            readonly property string name: foe ? "Ziel Ang." : stat === 1 ? "Ang." : "Sp.Ang."
                            Stepper {
                                label: parent.name + " IV"
                                value: (parent.foe ? page.defIv : page.atkIv)[parent.stat]
                                from: 0; to: 31
                                onEdited: (v) => parent.foe ? page.defIv = page.withValue(page.defIv, 1, v) : page.atkIv = page.withValue(page.atkIv, parent.stat, v)
                            }
                            Stepper {
                                label: parent.name + " EV"
                                value: (parent.foe ? page.defEv : page.atkEv)[parent.stat]
                                from: 0; to: 252; step: 4
                                onEdited: (v) => parent.foe ? page.defEv = page.withValue(page.defEv, 1, v) : page.atkEv = page.withValue(page.atkEv, parent.stat, v)
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Stepper { label: "Init. IV"; value: page.atkIv[5]; from: 0; to: 31; onEdited: (v) => page.atkIv = page.withValue(page.atkIv, 5, v) }
                            Stepper { label: "Init. EV"; value: page.atkEv[5]; from: 0; to: 252; step: 4; onEdited: (v) => page.atkEv = page.withValue(page.atkEv, 5, v) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Stepper { label: "Init.-Stufe"; value: page.atkStageSpe; from: -6; to: 6; signedValue: true; onEdited: (v) => page.atkStageSpe = v }
                            Item { Layout.fillWidth: true }
                        }
                        Toggle { label: "Paralysiert"; hint: "Initiative ×¼ (Adrenalin: Angriff ×1,5)"; checked: page.atkPar; onToggled: page.atkPar = checked }
                    }
                }
            }

            // ── Attacke ──
            Card {
                kicker: "Attacke"
                RowLayout {
                    Layout.fillWidth: true
                    visible: !page.pickingMove && page.move !== null
                    spacing: 10
                    TypeIcon { typeId: page.move ? page.move.type : -1; size: 34 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label {
                            Layout.fillWidth: true
                            text: page.move ? page.move.name : ""
                            font.pixelSize: 17
                            font.weight: Font.Black
                            color: Theme.text
                            elide: Text.ElideRight
                        }
                        Label {
                            text: page.move ? (page.move.varPower ? "Stärke variabel" : "Stärke " + page.move.power)
                                              + " · " + (page.move.cat === "phys" ? "Physisch" : "Speziell") : ""
                            font.pixelSize: 12
                            color: Theme.muted
                        }
                    }
                    SmallButton { text: "Ändern"; onClicked: { page.pickingMove = true; moveSearch.focusInput() } }
                }
                Stepper {
                    visible: !page.pickingMove && page.move !== null && page.move.varPower
                    label: "Stärke (variabel – selbst eintragen)"
                    value: page.power
                    from: 0
                    to: 250
                    step: 5
                    onEdited: (v) => page.power = v
                }
                SearchBox {
                    id: moveSearch
                    visible: page.pickingMove
                    placeholder: page.atkSpecies > 0 ? "Attacke suchen (lernbare zuerst)" : "Attacke suchen"
                    actionText: page.move !== null ? "Abbrechen" : ""
                    onAction: { page.pickingMove = false; moveSearch.clear() }
                }
                Label {
                    visible: page.pickingMove && moveSearch.text === "" && page.atkSpecies === 0
                    text: "Erst den Angreifer wählen – dann stehen hier seine Attacken. Oder direkt suchen."
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    font.pixelSize: 12
                    color: Theme.muted
                }
                Repeater {
                    model: page.pickingMove ? page.moves.slice(0, 40) : []
                    ItemDelegate {
                        id: mrow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 44
                        leftPadding: 8
                        rightPadding: 8
                        onClicked: page.chooseMove(modelData)
                        background: Rectangle { radius: 10; color: mrow.hovered || mrow.down ? Theme.surfaceHover : "transparent" }
                        contentItem: RowLayout {
                            spacing: 10
                            TypeIcon { typeId: mrow.modelData.type; size: 24 }
                            Label {
                                Layout.fillWidth: true
                                text: mrow.modelData.name
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: mrow.modelData.learn || moveSearch.text === "" ? Theme.text : Theme.muted
                                elide: Text.ElideRight
                            }
                            Label {
                                text: mrow.modelData.varPower ? "var." : mrow.modelData.power
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.muted
                            }
                            Label {
                                Layout.preferredWidth: 46
                                horizontalAlignment: Text.AlignHCenter
                                readonly property var cat: Theme.moveCat(mrow.modelData.cat)
                                text: cat[2]
                                font.pixelSize: 10
                                font.weight: Font.Black
                                font.capitalization: Font.AllUppercase
                                color: cat[1]
                                topPadding: 3; bottomPadding: 3
                                background: Rectangle { radius: 6; color: parent.cat[0] }
                            }
                        }
                    }
                }
            }

            // ── Verteidiger ──
            Card {
                kicker: "Verteidiger"
                MonPicker {
                    speciesId: page.defSpecies
                    form: page.defForm
                    onChosen: (id) => page.setDefender(id)
                    onFormChosen: (f) => page.defForm = f
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.defSpecies > 0
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Stepper { label: "Level"; value: page.defLevel; from: 1; to: 100; onEdited: (v) => page.defLevel = v }
                        Stepper {
                            label: page.defStat === "def" ? "Vert.-Stufe" : "Sp.Vert.-Stufe"
                            value: page.defStat === "def" ? page.defStageDef : page.defStageSpD
                            from: -6; to: 6; signedValue: true
                            onEdited: (v) => page.defStat === "def" ? page.defStageDef = v : page.defStageSpD = v
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: "KP jetzt"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.muted
                        }
                        Label {
                            text: page.defHp + " %" + (page.result && page.result.ok ? "  ·  " + page.result.hpCur + "/" + page.result.hp + " KP" : "")
                            font.pixelSize: 14
                            font.weight: Font.Black
                            color: Theme.hpColor(page.defHp)
                        }
                    }
                    Slider {
                        id: hpSlider
                        Layout.fillWidth: true
                        from: 1
                        to: 100
                        stepSize: 1
                        value: page.defHp
                        onMoved: page.defHp = value
                        background: Rectangle {
                            x: hpSlider.leftPadding
                            y: hpSlider.topPadding + hpSlider.availableHeight / 2 - height / 2
                            width: hpSlider.availableWidth
                            height: 8
                            radius: 4
                            color: Theme.surface
                            Rectangle {
                                width: hpSlider.visualPosition * parent.width
                                height: parent.height
                                radius: 4
                                color: Theme.hpColor(page.defHp)
                            }
                        }
                        handle: Rectangle {
                            x: hpSlider.leftPadding + hpSlider.visualPosition * (hpSlider.availableWidth - width)
                            y: hpSlider.topPadding + hpSlider.availableHeight / 2 - height / 2
                            width: 22
                            height: 22
                            radius: 11
                            color: "#ffffff"
                        }
                    }
                    Picker {
                        Layout.fillWidth: true
                        label: "Fähigkeit"
                        options: page.defAbilities
                        current: page.defAbilityEff
                        onPicked: (v) => page.defAbility = v
                    }
                    Picker {
                        Layout.fillWidth: true
                        label: "Item"
                        options: (Hub.revision, Hub.itemOptions(page.defSpecies, false))
                        current: page.defItem
                        onPicked: (v) => page.defItem = v
                    }
                    MoreButton { text: "Wesen, IV/EV, Initiative"; open: page.showDefMore; onClicked: page.showDefMore = !page.showDefMore }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: page.showDefMore
                        spacing: 8
                        Picker {
                            Layout.fillWidth: true
                            label: "Wesen"
                            options: Hub.natureOptions()
                            current: page.defNature
                            onPicked: (v) => page.defNature = v
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Stepper { label: "KP IV"; value: page.defIv[0]; from: 0; to: 31; onEdited: (v) => page.defIv = page.withValue(page.defIv, 0, v) }
                            Stepper { label: "KP EV"; value: page.defEv[0]; from: 0; to: 252; step: 4; onEdited: (v) => page.defEv = page.withValue(page.defEv, 0, v) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            readonly property int stat: page.defStat === "def" ? 2 : 4
                            Stepper { label: (parent.stat === 2 ? "Vert." : "Sp.Vert.") + " IV"; value: page.defIv[parent.stat]; from: 0; to: 31; onEdited: (v) => page.defIv = page.withValue(page.defIv, parent.stat, v) }
                            Stepper { label: (parent.stat === 2 ? "Vert." : "Sp.Vert.") + " EV"; value: page.defEv[parent.stat]; from: 0; to: 252; step: 4; onEdited: (v) => page.defEv = page.withValue(page.defEv, parent.stat, v) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Stepper { label: "Init. IV"; value: page.defIv[5]; from: 0; to: 31; onEdited: (v) => page.defIv = page.withValue(page.defIv, 5, v) }
                            Stepper { label: "Init. EV"; value: page.defEv[5]; from: 0; to: 252; step: 4; onEdited: (v) => page.defEv = page.withValue(page.defEv, 5, v) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Stepper { label: "Init.-Stufe"; value: page.defStageSpe; from: -6; to: 6; signedValue: true; onEdited: (v) => page.defStageSpe = v }
                            Item { Layout.fillWidth: true }
                        }
                        Toggle { label: "Paralysiert"; hint: "Initiative ×¼"; checked: page.defPar; onToggled: page.defPar = checked }
                    }
                }
            }

            // ── Kampf ──
            Card {
                kicker: "Kampf"
                Segmented {
                    Layout.fillWidth: true
                    fill: true
                    options: [{ value: "none", text: "Kein Wetter" }, { value: "sun", text: "Sonne" }, { value: "rain", text: "Regen" }]
                    current: page.weather
                    onPicked: (v) => page.weather = v
                }
                Toggle { label: "Angreifer verbrannt"; hint: "Physischer Schaden ×½ (nicht mit Adrenalin)"; checked: page.burn; onToggled: page.burn = checked }
                Toggle {
                    label: page.physical ? "Reflektor" : "Lichtschild"
                    hint: "Schaden ×½ beim Verteidiger, außer bei Volltreffern"
                    checked: page.screens
                    onToggled: page.screens = checked
                }
                Toggle {
                    visible: page.pinchPossible
                    label: "Angreifer hat wenig KP"
                    hint: "Unter ⅓ KP: Stärke ×1,5 durch die Fähigkeit"
                    checked: page.pinch
                    onToggled: page.pinch = checked
                }
            }

            // ── Ergebnis ──
            Card {
                id: resultCard
                kicker: "Ergebnis"
                visible: page.result !== null
                Label {
                    Layout.fillWidth: true
                    visible: page.result !== null && !page.result.ok
                    text: page.result && !page.result.ok ? page.result.message : ""
                    wrapMode: Text.WordWrap
                    font.pixelSize: 14
                    color: Theme.muted
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.result !== null && page.result.ok
                    spacing: 10
                    readonly property var r: page.result && page.result.ok ? page.result : null

                    Label {
                        text: parent.r ? parent.r.minPct + " – " + parent.r.maxPct + " %" : ""
                        font.pixelSize: 30
                        font.weight: Font.Black
                        color: Theme.text
                    }
                    Label {
                        Layout.topMargin: -8
                        text: parent.r ? parent.r.min + "–" + parent.r.max + " Schaden von " + parent.r.hp + " KP"
                                         + (parent.r.hpCur < parent.r.hp ? " (jetzt " + parent.r.hpCur + ")" : "") : ""
                        font.pixelSize: 13
                        color: Theme.muted
                    }
                    // KP-Balken: Rest nach dem Treffer (grün), Schadensbereich (orange), sicher verloren (rötlich, deckend)
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 14
                        readonly property var r: parent.r
                        Rectangle { anchors.fill: parent; radius: 7; color: Theme.tint(Theme.window, "#f05050", 0.35) }
                        Rectangle {
                            visible: parent.r !== null
                            height: parent.height
                            radius: 7
                            width: parent.r ? parent.width * Math.max(0, parent.r.barCur - parent.r.barMax) : 0
                            color: "#50e880"
                        }
                        Rectangle {
                            visible: parent.r !== null
                            height: parent.height
                            x: parent.r ? parent.width * Math.max(0, parent.r.barCur - parent.r.barMax) : 0
                            width: parent.r ? parent.width * (Math.min(parent.r.barCur, parent.r.barMax) - Math.min(parent.r.barCur, parent.r.barMin)) : 0
                            color: "#f09040"
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Label {
                            text: parent.parent.r ? parent.parent.r.ko.title : ""
                            font.pixelSize: 18
                            font.weight: Font.Black
                            color: parent.parent.r && parent.parent.r.ko.hits === 1 ? "#ff5555"
                                 : parent.parent.r && parent.parent.r.ko.hits === 2 ? "#ff9944" : Theme.accent
                        }
                        Label {
                            Layout.fillWidth: true
                            text: parent.parent.r ? parent.parent.r.ko.sub : ""
                            font.pixelSize: 13
                            color: Theme.muted
                            wrapMode: Text.WordWrap
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: parent.r ? "Rest-KP nach dem Treffer: " + parent.r.leftMin + "–" + parent.r.leftMax : ""
                        font.pixelSize: 12
                        color: Theme.muted
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
                    Label {
                        Layout.fillWidth: true
                        text: parent.r ? "Volltreffer: " + parent.r.critMinPct + " – " + parent.r.critMaxPct + " %  ·  " + parent.r.koCrit.title
                                         + (parent.r.koCrit.sub ? " (" + parent.r.koCrit.sub + ")" : "") : ""
                        wrapMode: Text.WordWrap
                        font.pixelSize: 13
                        color: Theme.text
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: {
                                const r = parent.parent.r
                                if (!r) return []
                                const notes = [r.effText + (r.stab ? " · mit STAB" : "")]
                                if (r.moveNote) notes.push(r.moveNote)
                                if (r.immuneBy) notes.push("Immun durch " + r.immuneBy)
                                if (r.firstOnly) notes.push(r.firstOnly)
                                if (r.fixed >= 0) notes.push("Fester Schaden")
                                notes.push(r.speed)
                                return notes
                            }
                            Label {
                                required property var modelData
                                text: modelData
                                font.pixelSize: 12
                                color: Theme.text
                                leftPadding: 10; rightPadding: 10; topPadding: 5; bottomPadding: 5
                                background: Rectangle { radius: 12; color: Theme.surface }
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: parent.r ? parent.r.speedValues + "  ·  Würfe: " + parent.r.rolls.join(", ") : ""
                        wrapMode: Text.WordWrap
                        font.pixelSize: 11
                        color: Theme.muted
                    }
                }
            }
        }
    }

    // Feste Kurzfassung unten (sichtbar, während man oben Werte ändert)
    Rectangle {
        id: summary
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: page.result !== null && page.result.ok
        height: 54
        color: Theme.window
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Theme.line }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.pad
            anchors.rightMargin: Theme.pad
            spacing: 12
            Label {
                text: page.result && page.result.ok ? page.result.minPct + " – " + page.result.maxPct + " %" : ""
                font.pixelSize: 18
                font.weight: Font.Black
                color: Theme.text
            }
            Label {
                Layout.fillWidth: true
                text: page.result && page.result.ok ? page.result.ko.title + (page.result.ko.sub ? " · " + page.result.ko.sub : "") : ""
                elide: Text.ElideRight
                font.pixelSize: 13
                color: Theme.muted
            }
            SmallButton { text: "Details"; onClicked: flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height + flick.bottomMargin, resultCard.y)) }
        }
    }

    // ── Bausteine ──
    component SmallButton: AbstractButton {
        id: sb
        implicitHeight: 32
        leftPadding: 14
        rightPadding: 14
        focusPolicy: Qt.NoFocus
        hoverEnabled: true
        background: Rectangle { radius: 16; color: sb.hovered ? Theme.surfaceHover : Theme.surface }
        contentItem: Label {
            text: sb.text
            font.pixelSize: 13
            font.weight: Font.Bold
            color: Theme.accent
            verticalAlignment: Text.AlignVCenter
        }
    }
    component MoreButton: AbstractButton {
        id: mb
        property bool open: false
        Layout.fillWidth: true
        implicitHeight: 36
        focusPolicy: Qt.NoFocus
        hoverEnabled: true
        background: null
        contentItem: RowLayout {
            Label {
                Layout.fillWidth: true
                text: mb.text
                font.pixelSize: 13
                font.weight: Font.Bold
                color: mb.hovered ? Theme.text : Theme.muted
            }
            Label { text: mb.open ? "▴" : "▾"; font.pixelSize: 14; color: Theme.muted }
        }
    }
}
