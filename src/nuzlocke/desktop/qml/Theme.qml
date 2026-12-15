// PokéHub Emu – Farben und Maße aller Seiten (angelehnt an das Hub-Theme „Klassik“, theme.css)
// Gleiche Werte später in Jetpack Compose übernehmen, damit Windows-Vorschau und Android gleich aussehen.
pragma Singleton
import QtQuick
import PokeHub

QtObject {
    // Flächen (dunkles Navy wie die Hub-Handyseite)
    readonly property color bg: "#0d0f2b"          // Hintergrund
    readonly property color window: "#161838"      // Menüfenster / Karten
    readonly property color windowHover: "#1e2150"
    readonly property color line: "#2b2e5e"                // Ränder (deckend)
    // Deckende Flächen auf Karten (Nico: nichts halbtransparent, alles ganz gefüllt)
    readonly property color surface: "#20234f"             // Kacheln, Knöpfe, Felder
    readonly property color surfaceHover: "#2a2e63"
    readonly property color cardTop: "#262952"             // Karten-Verlauf wie Hub .card, aber deckend
    readonly property color cardBottom: "#191b42"
    readonly property color accentText: "#0b1530"            // Schrift auf Akzentfläche
    // Deckende Mischung: Farbe c mit Anteil a über einer deckenden Grundfarbe base
    // c darf ein Farbwert oder Text („#f05050“) sein – Text erst in eine Farbe umwandeln (sonst wird es schwarz)
    function tint(base, c, a) { const col = Qt.color(c); return Qt.tint(base, Qt.rgba(col.r, col.g, col.b, a)) }

    // Schrift
    readonly property color text: "#e0e8f9"
    readonly property color muted: "#8899cc"

    // Akzente: Cyan für Bedienelemente, Gelb nur für kleine Hervorhebungen (nie für Knöpfe)
    readonly property color accent: "#57d2ff"
    readonly property color highlight: "#ffda08"
    // Hinweise (Level-Cap überschritten, Soul Link: Partner fehlt) – orange, nie knallgelb
    readonly property color warning: "#ff9944"

    // Multiplikator-Farben wie im Hub (Typrechner/style.css .m4 … .m0)
    function multColor(m) {
        return m >= 4 ? "#ff5555" : m >= 2 ? "#ff9944" : m >= 1 ? "#a9abc2" : m >= 0.5 ? "#40c8cc" : m > 0 ? "#68b0f5" : "#8a8aa0"
    }

    // Typ-Symbole: Grafik der Hub-Webseite (WebP mit Transparenz, trotz .png). Wird einmal geladen und neben der .exe
    // zwischengespeichert (PokeHubNet) – liegt bewusst nicht im Repo.
    readonly property url typeSheet: "https://nicoczieczor.github.io/Pokemon-Hub/Typrechner/Types.png"
    // Lage je Typ in der Grafik (5 × 4 Felder à 216 × 239 px): [Spalte, Zeile, Mitte x, Mitte y] – aus Hub Typrechner/app.js
    readonly property var typeIcons: [
        [4, 0, 104.5, 110],   // Normal
        [0, 1, 114, 108],     // Kampf
        [1, 2, 105, 102],     // Flug
        [2, 3, 118.9, 95.8],  // Gift (magenta Totenkopf – im Hub fälschlich die Psycho-Spirale)
        [0, 3, 108, 96.5],    // Boden
        [1, 3, 104, 94],      // Gestein
        [0, 2, 111, 102.5],   // Käfer
        [2, 2, 114, 101.5],   // Geist
        [2, 1, 113.5, 108],   // Stahl
        [1, 0, 103.5, 111],   // Feuer
        [2, 0, 115, 110.5],   // Wasser
        [0, 0, 115, 109],     // Pflanze
        [3, 0, 112, 111],     // Elektro
        [3, 2, 112.8, 102.7], // Psycho (rosa Spirale – im Hub fälschlich das TCG-Auge [4, 2])
        [3, 3, 116, 95.5],    // Eis
        [3, 1, 112, 108],     // Drache
        [1, 1, 106, 107],     // Unlicht
        [4, 3, 104, 96]       // ??? (Gen 4/5; in Gen 6 ist 17 = Fee → typeIcon())
    ]
    function typeIcon(t) {
        if (t === 17 && Hub.generation >= 6) return [4, 1, 104, 108]   // Fee in Types.png
        return typeIcons[t] ?? [0, 0, 108, 108]
    }

    // Pokémon-Sprites des angezeigten Spiels (PokeAPI, wie im Hub online geladen und zwischengespeichert; Ordner kommt
    // aus den Spieldaten: Platin generation-iv/platinum, S2/W2 generation-v/black-white). Formen haben eigene
    // PokeAPI-Nummern (z. B. 10007 = Giratina-Urform).
    // id: Zahl oder Name („392“, „10007“, „493-flying“, „201-b“). female: weibliches Sprite (nur Grundform)
    // Gen 6+ nutzt hochauflösende Pokémon-HOME-Renderbilder (weich skalieren); Gen 4/5 = Pixel-Art (scharfe Pixel)
    readonly property bool smoothSprites: Hub.generation >= 6
    function spriteUrl(id, female) {
        const name = String(id ?? "")
        if (name === "" || name === "0" || name === "undefined" || !Hub.spriteBase)
            return ""
        return Hub.spriteBase + (female ? "female/" : "") + name + ".png"
    }
    // Rückfall für seltene Gen-6-Formen ohne HOME-Bild (z. B. Cosplay-Pikachu → ORAS-Sprite)
    function spriteFallbackUrl(id, female) {
        const name = String(id ?? "")
        if (name === "" || name === "0" || name === "undefined" || Hub.generation < 6)
            return ""
        return "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/versions/generation-vi/omega-ruby-alpha-sapphire/"
             + (female ? "female/" : "") + name + ".png"
    }
    // Kleine Pokémon-Symbole wie im Team-Menü (PokeAPI generation-vii/icons, wie Hub SaveViewer ICON_SPR).
    // 40 × 30 Pixel – nur in ganzen Vielfachen zeigen (smooth: false), sonst verschwimmen die Pixel
    function iconUrl(id) {
        const name = String(id ?? "")
        if (name === "" || name === "0" || name === "undefined")
            return ""
        return "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/versions/generation-vii/icons/"
             + name + ".png"
    }
    // Orden- und Trainer-Bilder kommen als Adresse aus dem Kern (je Spiel, GameData::badgeImage/trainerImage)
    // Item-Bilder (Bälle …) von PokeAPI, Name wie „poke-ball“
    function itemSpriteUrl(key) {
        return key ? "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/" + key + ".png" : ""
    }
    // Fangchance und KP wie im Hub (Catchrate probColor / hpTextColor)
    function probColor(p) {
        return p >= 1 ? "#50e880" : p >= 0.5 ? "#80e060" : p >= 0.2 ? "#ffda08" : p >= 0.05 ? "#f09040" : "#f05050"
    }
    function hpColor(v) { return v > 50 ? "#50e880" : v > 20 ? "#ffda08" : "#f05050" }
    // Statusprobleme wie im Spiel (Kürzel aus Hub.live): Grundfarbe der Plakette
    readonly property color faintRed: "#f05050"
    readonly property color deadRed: "#b0384c"   // tot (bleibt tot) – dunkler als K.O.
    function statusColor(label) {
        return label === "☠ TOT" ? "#6e2232" : label === "K.O." ? faintRed : label === "PAR" ? "#c9b02e" : label === "GIF" ? "#a050c0"
             : label === "BRT" ? "#e06030" : label === "GFR" ? "#60b0e0" : "#8090a0"
    }

    // Wertebalken wie im Hub (PokemonInfo statBarColor)
    function statColor(v) { return v < 50 ? "#F87171" : v < 80 ? "#FBBF24" : v < 100 ? "#A3E635" : "#34D399" }
    // Attacken-Klasse wie im Hub (.move-cat-*): [Hintergrund, Schrift, Text]
    function moveCat(cat) {
        // Hintergrund deckend gemischt (wie Hub, aber ohne Durchsicht)
        return cat === "phys" ? [tint(window, "#c03028", 0.35), "#f87171", "Phys."]
             : cat === "spec" ? [tint(window, "#6050a0", 0.45), "#a78bfa", "Spez."]
             : [tint(window, "#488488", 0.40), "#6dd8d8", "Status"]
    }

    // Typfarben = Kreisfarbe des jeweiligen Typ-Symbols in Types.png (ausgelesen, Median eines Rings im Kreis) –
    // so passen Plakette und Symbol zusammen. Reihenfolge 0 Normal … 16 Unlicht, 17 ???
    readonly property var typeColors: ["#eeece1", "#d84f19", "#baa6fc", "#cc49e2", "#e5ba60", "#b47307", "#9bce2f",
        "#6c3eca", "#9ba1a8", "#eb2e26", "#0784e7", "#21a34c", "#f4e411", "#fd509a", "#87dbec", "#ccb001", "#1f495f", "#68a190"]
    function typeColor(t) {
        if (t === 17 && Hub.generation >= 6) return "#f08cd0"   // Fee (Gen 6)
        return t >= 0 && t < typeColors.length ? typeColors[t] : "#888888"
    }
    // Schrift auf einer farbigen Fläche: dunkel auf hellen Farben (Elektro, Eis …), sonst weiß
    function onColor(c) {
        const col = Qt.color(c)
        return 0.299 * col.r + 0.587 * col.g + 0.114 * col.b > 0.6 ? "#111827" : "#ffffff"
    }

    // Maße (logische Pixel ≈ dp auf Android)
    readonly property int pad: 16
    readonly property int gap: 12
    readonly property int radius: 16
    readonly property int rowHeight: 68
}
