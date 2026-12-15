// PokéHub Emu – Pokédex: Liste aller Pokémon des Spiels (Platin 493, S2/W2 649) mit Suche (Name oder Nummer). Antippen öffnet die Detailseite.
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import PokeHub

Page {
    id: page
    title: "Pokédex"
    background: Rectangle { color: Theme.bg }

    property alias query: search.text      // auch zum Vorbelegen (z. B. Bildschirmfotos)
    readonly property var results: (Hub.revision, Hub.searchSpecies(search.text))

    function open(id) {
        page.StackView.view.push(Qt.resolvedUrl("PokemonPage.qml"), { speciesId: id })
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Suche
        SearchBox {
            id: search
            Layout.margins: Theme.pad
            Layout.bottomMargin: 8
            placeholder: "Name oder Nummer"
            onAccepted: if (page.results.length > 0) page.open(page.results[0].id)
        }

        Label {
            Layout.leftMargin: Theme.pad + 4
            Layout.bottomMargin: 6
            text: search.text.trim() === "" ? page.results.length + " Pokémon" : page.results.length + " Treffer"
            font.pixelSize: 12
            color: Theme.muted
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: page.results
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: true
            ScrollIndicator.vertical: ScrollIndicator { }

            delegate: ItemDelegate {
                id: row
                required property var modelData
                width: ListView.view.width
                height: 64
                leftPadding: Theme.pad
                rightPadding: Theme.pad
                onClicked: page.open(modelData.id)

                background: Rectangle {
                    color: row.down || row.hovered ? Theme.windowHover : "transparent"
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: Theme.pad + 68
                        height: 1
                        color: Theme.line
                    }
                }

                contentItem: RowLayout {
                    spacing: 12
                    // Sprite genau auf seinen Platz (Giratina füllt seinen Bildrahmen ganz aus) und nichts über die Zeile hinaus
                    Item {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: Theme.spriteUrl(row.modelData.id)
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            fillMode: Image.PreserveAspectFit
                        }
                    }
                    Label {
                        Layout.preferredWidth: 40
                        text: "#" + String(row.modelData.id).padStart(3, "0")
                        font.pixelSize: 12
                        font.family: "Consolas"
                        color: Theme.muted
                    }
                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        color: Theme.text
                        elide: Text.ElideRight
                    }
                    Row {
                        spacing: 4
                        Repeater {
                            model: row.modelData.types
                            TypeIcon {
                                required property var modelData
                                typeId: modelData
                                size: 22
                            }
                        }
                    }
                }
            }
        }
    }
}
