// PokéHub Emu – Pokédex-Detailseite (Vorlage: Hub PokemonInfo/). Daten (Original oder aus der ROM) aus nuzlocke-core (Hub.speciesDetail).
// Reihenfolge wie im Hub: Steckbrief, Basiswerte, Typ-Wirkung, Fähigkeiten, Entwicklung, Attacken, Fundorte, Details.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    property int speciesId: 1
    property int form: -1
    property string moveTab: "level"
    property bool female: false      // weibliches Sprite zeigen (nur bei Pokémon mit Geschlechtsunterschied)

    readonly property var detail: (Hub.revision, Hub.speciesDetail(speciesId, form))
    // Angezeigter Stand: bleibt beim letzten gültigen, wenn es die Art nach einem Spielwechsel nicht gibt (Victini →
    // Platin; die Seite schließt sich dann, onDataChanged) – sonst liefen alle Bindungen auf ein leeres Objekt
    property var info: detail
    property string shownGame          // Spiel, für das die Form gewählt wurde
    Component.onCompleted: { info = detail; shownGame = Hub.gameName }   // ab hier ohne Bindung
    onDetailChanged: if (detail.id) info = detail
    title: info.name || ""
    background: Rectangle { color: Theme.bg }

    Connections {
        target: Hub
        function onDataChanged() {
            if (page.speciesId <= Hub.speciesCount) {
                // Form-Nummern zählt jedes Spiel anders (Arceus: Platin hat „???“ mittendrin)
                if (Hub.gameName !== page.shownGame) {
                    page.shownGame = Hub.gameName
                    page.form = -1
                }
                return
            }
            // Art gibt es im geladenen Spiel nicht → Seite (und alles darüber) schließen
            const view = page.StackView.view
            const i = page.StackView.index
            if (view && i > 0 && view.get(i) === page)
                view.pop(view.get(i - 1))
        }
    }

    function openSpecies(id) {
        if (id !== speciesId)
            page.StackView.view.push(Qt.resolvedUrl("PokemonPage.qml"), { speciesId: id })
    }
    function typeName(t) { return Hub.types[t] ? Hub.types[t].de : "" }

    Flickable {
        id: flick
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

            // ── Steckbrief ──
            Card {
                // Nur das Sprite, groß und mittig (Nico: kein Kreis, kein Schein – einfach das Bild).
                // Oben rechts ♂/♀, wenn das Weibchen anders aussieht (Gen 4: 93 Pokémon, z. B. Hippopotas)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 160
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 160
                        height: 160
                        source: Theme.spriteUrl(page.info.sprite, page.female && page.info.hasFemale)
                        asynchronous: true
                        sourceSize: Theme.smoothSprites ? Qt.size(320, 320) : Qt.size(0, 0)
                        smooth: Theme.smoothSprites        // Gen 4/5 scharfe Pixel, Gen 6+ weiche HOME-Bilder
                        mipmap: Theme.smoothSprites
                        fillMode: Image.PreserveAspectFit
                    }
                    Segmented {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        visible: page.info.hasFemale === true
                        height: 32
                        partMinWidth: 36
                        options: [{ value: false, text: "♂" }, { value: true, text: "♀" }]
                        current: page.female
                        onPicked: (value) => page.female = value
                    }
                }
                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: page.info.name || ""
                    font.pixelSize: 26
                    font.weight: Font.Black
                    color: Theme.text
                }
                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: -8
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: "#" + String(page.speciesId).padStart(3, "0") + (page.info.category ? "  ·  " + page.info.category : "")
                    font.pixelSize: 13
                    color: Theme.muted
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6
                    Repeater {
                        model: page.info.types || []
                        TypeChip {
                            required property var modelData
                            enabled: false
                            typeId: modelData
                            text: page.typeName(modelData)
                        }
                    }
                }

                // Formen (Giratina, Shaymin …): bis 3 als Umschalter aus einem Stück, mehr (Rotom, Deoxys) oder zu lange
                // Namen (Kyurem) als Auswahlliste – beides mittig
                Segmented {
                    id: formSeg
                    Layout.alignment: Qt.AlignHCenter
                    maxWidth: parent ? parent.width : 0
                    visible: forms.length > 0 && forms.length <= 3 && !elides
                    readonly property var forms: page.info.forms || []
                    options: forms.map(f => ({ value: f.index, text: f.name }))
                    current: page.form
                    onPicked: (value) => page.form = value
                }
                ComboBox {
                    id: formBox
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 220
                    visible: forms.length > 3 || (forms.length > 0 && formSeg.elides)
                    readonly property var forms: page.info.forms || []
                    model: forms.map(f => f.name)
                    currentIndex: Math.max(0, forms.findIndex(f => f.index === page.form))
                    onActivated: (i) => page.form = forms[i].index
                    implicitHeight: 38
                    hoverEnabled: true
                    focusPolicy: Qt.NoFocus
                    Material.background: Theme.surface
                    Material.foreground: Theme.text
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    // gleiche Optik wie der Umschalter: deckend, rund, kleiner Pfeil
                    background: Rectangle {
                        radius: height / 2
                        color: formBox.hovered || formBox.popup.visible ? Theme.surfaceHover : Theme.surface
                        border.color: formBox.popup.visible ? Theme.accent : Theme.line
                    }
                    contentItem: Label {
                        leftPadding: 18
                        rightPadding: 34
                        text: formBox.displayText
                        font: formBox.font
                        color: Theme.text
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                    indicator: Label {
                        x: formBox.width - width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "▾"
                        font.pixelSize: 14
                        color: Theme.muted
                    }
                }

                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: -4
                    visible: text !== ""
                    text: page.info.formNote || ""
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.pixelSize: 12
                    color: Theme.muted
                }

                // Kurzinfos
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 8
                    rowSpacing: 8
                    Fact { label: "Größe"; value: page.info.height || "" }
                    Fact { label: "Gewicht"; value: page.info.weight || "" }
                    Fact { label: "Fangrate"; value: String(page.info.catchRate ?? "") }
                    Fact { Layout.columnSpan: 3; label: "Geschlecht"; value: page.info.gender || "" }
                }
            }

            // ── Basiswerte ──
            Card {
                kicker: "Basiswerte"
                Repeater {
                    model: page.info.stats || []
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 10
                        Label {
                            Layout.preferredWidth: 92
                            horizontalAlignment: Text.AlignRight
                            text: modelData.label
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.muted
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: 4
                            color: Theme.surface
                            Rectangle {
                                width: parent.width * Math.min(1, modelData.value / 255)
                                height: parent.height
                                radius: 4
                                color: Theme.statColor(modelData.value)
                                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                            }
                        }
                        Label {
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignRight
                            text: modelData.value
                            font.pixelSize: 13
                            font.weight: Font.Black
                            color: Theme.text
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Gesamt"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }
                    Label {
                        text: page.info.total ?? ""
                        font.pixelSize: 18
                        font.weight: Font.Black
                        color: Theme.accent
                    }
                }
            }

            // ── Typ-Wirkung ──
            Card {
                kicker: "Typ-Wirkung"
                sub: "Wie Attacken jedes Typs auf " + (page.info.name || "") + " wirken"
                EffectRow { mult: 4; label: "Doppelt schwach"; list: page.info.defense ? page.info.defense.x4 : [] }
                EffectRow { mult: 2; label: "Schwach"; list: page.info.defense ? page.info.defense.x2 : [] }
                EffectRow { mult: 0.5; label: "Resistent"; list: page.info.defense ? page.info.defense.x05 : [] }
                EffectRow { mult: 0.25; label: "Doppelt resistent"; list: page.info.defense ? page.info.defense.x025 : [] }
                EffectRow { mult: 0; label: "Immun"; list: page.info.defense ? page.info.defense.x0 : [] }
            }

            // ── Fähigkeiten ──
            Card {
                kicker: "Fähigkeiten"
                Repeater {
                    model: page.info.abilities || []
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: abilityCol.implicitHeight + 24
                        radius: 12
                        color: Theme.surface
                        border.color: Theme.line
                        ColumnLayout {
                            id: abilityCol
                            x: 14
                            y: 12
                            width: parent.width - 28
                            spacing: 4
                            Label {
                                text: modelData.name
                                font.pixelSize: 15
                                font.weight: Font.Black
                                color: Theme.text
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData.desc
                                wrapMode: Text.WordWrap
                                font.pixelSize: 13
                                lineHeight: 1.25
                                color: Theme.muted
                            }
                        }
                    }
                }
            }

            // ── Entwicklung ── gemeinsame Anfangsstufen einmal, darunter eingerückt die Zweige (z. B. Evoli)
            Card {
                id: evoCard
                kicker: "Entwicklung"
                readonly property var paths: page.info.evolutions || []
                readonly property bool none: paths.length === 1 && paths[0].length === 1
                readonly property int shared: {
                    if (paths.length <= 1)
                        return paths.length ? paths[0].length : 0
                    let k = 0
                    while (paths.every(p => p.length > k && p[k].id === paths[0][k].id))
                        k++
                    return k
                }
                Label {
                    Layout.fillWidth: true
                    visible: evoCard.none
                    text: "Entwickelt sich nicht."
                    font.pixelSize: 13
                    font.italic: true
                    color: Theme.muted
                }
                EvoRow {
                    visible: !evoCard.none
                    steps: evoCard.paths.length ? evoCard.paths[0].slice(0, evoCard.shared) : []
                }
                Repeater {
                    model: evoCard.paths.length > 1 ? evoCard.paths : []
                    EvoRow {
                        required property var modelData
                        Layout.leftMargin: 28
                        arrowWidth: 112
                        steps: modelData.slice(evoCard.shared)
                    }
                }
            }

            // ── Attacken ──
            Card {
                id: movesCard
                kicker: "Attacken"
                readonly property var moves: page.info.moves || ({})
                readonly property var current: moves[page.moveTab] || []

                Segmented {
                    Layout.fillWidth: true
                    fill: true
                    options: [["level", "Level"], ["tm", "TM/VM"], ["tutor", "Tutor"], ["egg", "Ei"]]
                        .map(t => ({ value: t[0], text: t[1] + " " + (movesCard.moves[t[0]] || []).length }))
                    current: page.moveTab
                    onPicked: (value) => page.moveTab = value
                }
                Label {
                    visible: movesCard.current.length === 0
                    text: "Keine."
                    font.pixelSize: 13
                    font.italic: true
                    color: Theme.muted
                }
                Repeater {
                    model: movesCard.current
                    MoveRow {
                        required property var modelData
                        move: modelData
                    }
                }
            }

            // ── Fundorte ──
            Card {
                kicker: "Fundorte in " + Hub.gameName
                sub: (page.info.encounters || []).length === 0
                     ? "Nicht wild anzutreffen – z. B. Starter, Geschenk, Entwicklung, Ei oder besondere Begegnung."
                     : "Wilde Pokémon (" + Hub.dataLabel + ")"
                Repeater {
                    model: page.info.encounters || []
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: modelData.location + (modelData.area ? " · " + modelData.area : "")
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.text
                        }
                        Repeater {
                            model: modelData.rows
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 8
                                Label {
                                    // Gen 5 hat lange Methoden („Superangel (Blasen)“) → umbrechen statt überlappen
                                    Layout.preferredWidth: 84
                                    Layout.alignment: Qt.AlignTop
                                    text: modelData.label
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.accent
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.detail
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: 12
                                    color: Theme.muted
                                }
                                Label {
                                    Layout.alignment: Qt.AlignTop
                                    text: modelData.levels
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.text
                                }
                            }
                        }
                    }
                }
            }

            // ── Details ──
            Card {
                kicker: "Details"
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8
                    DetailRow { label: "Wachstum"; value: page.info.growth || "" }
                    DetailRow { label: "Ei-Gruppen"; value: page.info.eggGroups || "" }
                    DetailRow { label: "Schlüpfen"; value: page.info.hatch || "" }
                    DetailRow { label: "Basis-EP"; value: String(page.info.baseExp ?? "") }
                    DetailRow { label: "EV-Ertrag"; value: page.info.evYield || "" }
                    DetailRow { label: "Freundschaft"; value: String(page.info.friendship ?? "") }
                    DetailRow { label: "Trägt (wild)"; value: page.info.heldItems || "—" }
                }
            }
        }
    }

    // ── Bausteine ──

    // Kurzinfo-Kachel (Größe, Gewicht …)
    component Fact: Rectangle {
        property string label
        property string value
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 52
        radius: 12
        color: Theme.surface
        border.color: Theme.line
        Column {
            anchors.centerIn: parent
            spacing: 2
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.parent.label
                font.pixelSize: 10
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.6
                color: Theme.muted
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.parent.value
                font.pixelSize: 14
                font.weight: Font.Black
                color: Theme.text
            }
        }
    }

    // Zeile im Details-Raster
    component DetailRow: RowLayout {
        property string label
        property string value
        Layout.columnSpan: 2
        Layout.fillWidth: true
        spacing: 12
        Label {
            Layout.preferredWidth: 96
            Layout.alignment: Qt.AlignTop
            text: parent.label
            font.pixelSize: 12
            font.weight: Font.Bold
            color: Theme.muted
        }
        Label {
            Layout.fillWidth: true
            text: parent.value
            wrapMode: Text.WordWrap
            font.pixelSize: 13
            color: Theme.text
        }
    }

    // Eine Attacke: Level/TM, Name, Werte, Typ, Klasse
    component MoveRow: RowLayout {
        id: mrow
        property var move: ({})
        readonly property var cat: Theme.moveCat(move.cat)
        Layout.fillWidth: true
        spacing: 10
        Label {
            Layout.preferredWidth: 40
            text: mrow.move.tag || ""
            font.pixelSize: 12
            font.weight: Font.Black
            color: Theme.accent
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label {
                Layout.fillWidth: true
                text: mrow.move.name || ""
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.text
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                text: "Stärke " + mrow.move.power + " · Gen. " + mrow.move.acc + " · AP " + mrow.move.pp
                font.pixelSize: 11
                color: Theme.muted
                elide: Text.ElideRight
            }
        }
        TypeIcon {
            typeId: mrow.move.type ?? -1
            size: 22
        }
        Label {
            Layout.preferredWidth: 46
            horizontalAlignment: Text.AlignHCenter
            text: mrow.cat[2]
            font.pixelSize: 10
            font.weight: Font.Black
            font.capitalization: Font.AllUppercase
            color: mrow.cat[1]
            topPadding: 3; bottomPadding: 3
            background: Rectangle { radius: 6; color: mrow.cat[0] }
        }
    }

    // Eine Reihe Entwicklungsstufen; vor jeder Stufe mit Bedingung ein Pfeil samt Bedingung
    component EvoRow: Flow {
        id: evoRow
        property var steps: []
        property int arrowWidth: 0   // > 0: feste Breite (Zweige stehen bündig untereinander)
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: evoRow.steps
            Row {
                required property var modelData
                spacing: 4
                Column {
                    visible: modelData.cond !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: evoRow.arrowWidth > 0 ? evoRow.arrowWidth : Math.min(110, Math.max(44, condLabel.implicitWidth + 4))
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "→"
                        font.pixelSize: 16
                        color: Theme.muted
                    }
                    Label {
                        id: condLabel
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: modelData.cond
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Theme.accent
                    }
                }
                AbstractButton {
                    id: stage
                    width: 76
                    height: 92
                    hoverEnabled: true
                    focusPolicy: Qt.NoFocus
                    onClicked: page.openSpecies(modelData.id)
                    background: Rectangle {
                        radius: 14
                        color: stage.hovered ? Theme.surfaceHover : Theme.surface
                        border.width: 1
                        border.color: modelData.id === page.speciesId || stage.hovered ? Theme.accent : Theme.line
                    }
                    contentItem: Column {
                        spacing: 0
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 64
                            height: 64
                            source: Theme.spriteUrl(modelData.id)
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            fillMode: Image.PreserveAspectFit
                        }
                        Label {
                            width: stage.width - 8
                            anchors.horizontalCenter: parent.horizontalCenter
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.name
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.text
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
