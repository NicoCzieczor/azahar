// PokéHub Emu – kleines Pokémon-Symbol wie im Team-Menü (40 × 30, nur ganze Vielfache). Form ohne eigenes Symbol → Grundform.
import QtQuick
import QtQuick.Effects

Image {
    id: icon
    property var mon: ({})
    property int scaleFactor: 2
    property bool grey: false
    width: 40 * scaleFactor
    height: 30 * scaleFactor
    asynchronous: true
    smooth: false
    fillMode: Image.PreserveAspectFit
    source: Theme.iconUrl(mon.sprite || mon.species)
    onStatusChanged: if (status === Image.Error && String(source) !== String(Theme.iconUrl(mon.species))) source = Theme.iconUrl(mon.species)
    layer.enabled: grey
    layer.effect: MultiEffect { saturation: -1.0; brightness: -0.15 }
}
