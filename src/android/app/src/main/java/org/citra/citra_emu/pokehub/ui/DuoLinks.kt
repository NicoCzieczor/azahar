package org.citra.citra_emu.pokehub.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.citra.citra_emu.pokehub.DuoNative
import org.citra.citra_emu.pokehub.DuoTransport

/**
 * PokéHub Emu, Duo: Soul-Link-Paare in den Reitern Box | Friedhof | Offen (Nico, 08.12.2026 – der Reiter Team steht in
 * [DuoPage]) und die Paar-Schublade. Daten: [PokeHubController.duoLinks] = core/hub_views views::duoLinks – alle Texte,
 * Knöpfe und Regeln (Shiny mit zwei Partnern, Tod als Kette, Team-Regel) kommen aus dem Kern. Das eigene Pokémon steht
 * immer links bzw. oben.
 */

fun JsonObject?.ids(key: String): List<String> = arr(key)?.mapNotNull { (it as? JsonPrimitive)?.content } ?: emptyList()
fun JsonObject?.row(id: String): JsonObject? = obj("rows").obj(id)

// ── Kleinteile (LinkMark & MiniIcon stehen in HubSprites.kt) ──

/** Art der Kette einer Zeile */
fun chainOf(row: JsonObject?): String = when {
    row == null -> "none"
    row.str("state") == "dead" -> "dead"
    row.str("type") == "shiny" -> "shiny"
    row.str("type") != "pair" -> "broken"
    row.str("state") == "team" -> "team"
    row.str("src") == "check" -> "check"
    else -> "pair"
}

/** Pokémon in einer Zeile: Symbol, Name (✦ = Shiny), Level · wo es ist */
@Composable
fun PairChip(mon: JsonObject, sub: String? = null, subWarn: Boolean = false) {
    val dead = mon.bool("dead")
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        MonIcon(mon, scale = 1, grey = dead)
        Column {
            Text(
                text = mon.str("nick") + if (mon.bool("shiny")) " ✦" else "",
                fontSize = 14.sp,
                fontWeight = FontWeight.Bold,
                color = if (dead) HubColors.muted else HubColors.text,
                lineHeight = 16.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            val where = mon.str("where")
            Text(
                text = sub ?: if (mon.bool("egg")) where else "Lv ${mon.int("level")} · $where",
                fontSize = 11.sp,
                color = when {
                    subWarn -> HubColors.warning
                    dead -> HubColors.tint(HubColors.muted, DeadRed, 0.6f)
                    else -> HubColors.muted
                },
                lineHeight = 13.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

/** Leerer Platz, wo der Partner fehlt – mit dem Grund */
@Composable
private fun EmptySlot(reason: String) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(min = 40.dp)
            .dashedBorder(HubColors.line, 10.dp)
            .padding(horizontal = 8.dp, vertical = 5.dp),
        verticalArrangement = Arrangement.Center,
    ) {
        Text(text = "Kein Partner", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = HubColors.muted, lineHeight = 14.sp)
        if (reason.isNotEmpty())
            Text(text = reason, fontSize = 11.sp, color = HubColors.muted, lineHeight = 13.sp)
    }
}

/** Herkunft: auto · prüfen · manuell · Shiny */
@Composable
private fun SrcBadge(src: String, text: String) {
    if (text.isEmpty())
        return
    val color = when (src) {
        "check" -> HubColors.warning
        "manual" -> HubColors.accent
        "shiny" -> HubColors.highlight
        else -> HubColors.muted
    }
    Box(
        modifier = Modifier
            .clip(RoundedCornerShape(6.dp))
            .background(HubColors.tint(HubColors.window, color, 0.16f))
            .border(1.dp, HubColors.tint(HubColors.window, color, 0.5f), RoundedCornerShape(6.dp))
            .padding(horizontal = 6.dp, vertical = 1.dp),
    ) {
        Text(text = text, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = HubColors.tint(HubColors.text, color, 0.6f))
    }
}

/** Kleine Überschrift eines Abschnitts: „ZU KLÄREN 2 ……… Du · Partner“ */
@Composable
private fun SecHead(title: String, count: Int? = null, right: String = "", warn: Boolean = false) {
    Row(modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = title.uppercase() + if (count != null) "  $count" else "",
            fontSize = 11.sp,
            fontWeight = FontWeight.Black,
            letterSpacing = 1.1.sp,
            color = if (warn) HubColors.warning else HubColors.muted,
            modifier = Modifier.weight(1f),
        )
        if (right.isNotEmpty())
            Text(text = right, fontSize = 11.sp, color = HubColors.muted)
    }
}

@Composable
private fun EmptyHint(text: String) {
    Text(text = text, fontSize = 13.sp, color = HubColors.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(vertical = 12.dp))
}

// ── Reiter Box: Raster aus Paar-Kacheln (oben du, unten Partner), nach deinen Boxen ──

@Composable
fun BoxTab(links: JsonObject, partnerName: String, onRows: (List<String>) -> Unit) {
    val groups = links.arr("box").objects()
    val ignored = links.ids("ignored")
    var tiles = 0
    groups.forEach { tiles += it.ids("ids").size }
    Row(modifier = Modifier.fillMaxWidth().padding(horizontal = 2.dp)) {
        Text(text = if (tiles == 1) "1 Eintrag" else "$tiles Einträge", fontSize = 12.sp, color = HubColors.muted, modifier = Modifier.weight(1f))
        Text(text = "oben du · unten $partnerName", fontSize = 12.sp, color = HubColors.muted)
    }
    if (groups.isEmpty())
        EmptyHint("In euren Boxen ist noch nichts verknüpft.")
    groups.forEach { g ->
        Column(verticalArrangement = Arrangement.spacedBy(7.dp)) {
            SecHead(g.str("title"))
            g.ids("ids").chunked(4).forEach { line ->
                Row(horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                    line.forEach { id ->
                        Box(Modifier.weight(1f)) { PairTile(links.row(id)) { onRows(listOf(id)) } }
                    }
                    repeat(4 - line.size) { Spacer(Modifier.weight(1f)) }
                }
            }
        }
    }
    if (ignored.isNotEmpty())
        IgnoredList(links, ignored, onRows)
}

@Composable
private fun PairTile(row: JsonObject?, onClick: () -> Unit) {
    val shape = RoundedCornerShape(13.dp)
    val me = row.obj("me")
    val partner = row.obj("partner")
    val solo = me == null || partner == null
    val warn = row.str("state") == "team"
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(HubColors.window)
            .then(
                when {
                    warn -> Modifier.border(1.5.dp, HubColors.warning, shape)
                    solo -> Modifier.dashedBorder(HubColors.line, 13.dp)
                    else -> Modifier.border(1.dp, HubColors.line, shape)
                }
            )
            .clickable(onClick = onClick)
            .padding(top = 2.dp, bottom = 5.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        TileMon(me)
        LinkMark(if (solo) "none" else chainOf(row), width = 24.dp, height = 10.dp, ring = 9.dp)
        TileMon(partner)
        Text(
            text = (me?.let { lvText(it) } ?: "–") + " · " + (partner?.let { lvText(it) } ?: "–"),
            fontSize = 11.sp,
            color = HubColors.muted,
            maxLines = 1,
        )
    }
}

private fun lvText(m: JsonObject): String = if (m.bool("egg")) "Ei" else m.int("level").toString() + if (m.bool("shiny")) "✦" else ""

@Composable
private fun TileMon(mon: JsonObject?) {
    if (mon != null) {
        MiniIcon(mon, width = 48.dp, height = 36.dp, grey = mon.bool("dead"))
    } else {
        Box(Modifier.padding(vertical = 2.dp).size(40.dp, 32.dp).dashedBorder(HubColors.line, 8.dp))
    }
}

/** „N nicht im Run“ – eingeklappt, wie Hub; antippen → Schublade mit „Zurückholen“ */
@Composable
private fun IgnoredList(links: JsonObject, ignored: List<String>, onRows: (List<String>) -> Unit) {
    var open by rememberSaveable { mutableStateOf(false) }
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(
            text = "${ignored.size} nicht im Run · " + if (open) "zuklappen" else "anzeigen",
            fontSize = 13.sp,
            color = HubColors.muted,
            modifier = Modifier
                .clip(RoundedCornerShape(8.dp))
                .clickable { open = !open }
                .padding(horizontal = 4.dp, vertical = 6.dp),
        )
        if (open) {
            Text(
                text = "Gehören nicht zum Run (z. B. VM-Helfer) und werden nicht verknüpft.",
                fontSize = 12.sp,
                color = HubColors.muted,
                modifier = Modifier.padding(start = 4.dp),
            )
            ignored.forEach { id ->
                val r = links.row(id) ?: return@forEach
                val mon = r.obj("me") ?: r.obj("partner") ?: return@forEach
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(HubColors.window)
                        .border(1.dp, HubColors.line, RoundedCornerShape(12.dp))
                        .clickable { onRows(listOf(id)) }
                        .padding(horizontal = 10.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Box(Modifier.weight(1f)) { PairChip(mon) }
                    Text(text = if (r.obj("me") != null) "deins" else "Partner", fontSize = 12.sp, color = HubColors.muted)
                    TextAction("Zurückholen", HubColors.accent) { DuoTransport.linkAction("restore", mon.str("key")) }
                }
            }
        }
    }
}

// ── Reiter Friedhof ──

@Composable
fun GraveTab(links: JsonObject, onRows: (List<String>) -> Unit) {
    val graves = links.ids("graves")
    val solo = links.ids("gravesSolo")
    if (graves.isEmpty() && solo.isEmpty()) {
        EmptyHint("Noch niemand gestorben.")
        return
    }
    if (graves.isNotEmpty()) {
        Text(
            text = (if (graves.size == 1) "1 Paar tot" else "${graves.size} Paare tot") + " · neueste zuerst",
            fontSize = 12.sp,
            color = HubColors.muted,
            modifier = Modifier.padding(horizontal = 2.dp),
        )
        GraveGrid(links, graves, onRows)
    }
    if (solo.isNotEmpty()) {
        SecHead("Ohne Partner gestorben", solo.size)
        GraveGrid(links, solo, onRows)
    }
}

@Composable
private fun GraveGrid(links: JsonObject, ids: List<String>, onRows: (List<String>) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        ids.chunked(3).forEach { line ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                line.forEach { id -> Box(Modifier.weight(1f)) { GraveTile(links.row(id)) { onRows(listOf(id)) } } }
                repeat(3 - line.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
private fun GraveTile(row: JsonObject?, onClick: () -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    val me = row.obj("me")
    val partner = row.obj("partner")
    val bg = HubColors.tint(HubColors.window, Color.Black, 0.25f)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(bg)
            .border(1.dp, HubColors.tint(HubColors.line, Color.Black, 0.2f), shape)
            .clickable(onClick = onClick)
            .padding(horizontal = 4.dp, vertical = 7.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(1.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (me != null) MiniIcon(me, width = 40.dp, height = 30.dp, grey = true)
            if (me != null && partner != null)
                Text(text = "✝", fontSize = 12.sp, color = HubColors.tint(HubColors.muted, DeadRed, 0.3f), modifier = Modifier.padding(horizontal = 1.dp))
            if (partner != null) MiniIcon(partner, width = 40.dp, height = 30.dp, grey = true)
        }
        fun lv(m: JsonObject) = "Lv " + (m.int("deathLevel").takeIf { it > 0 } ?: m.int("level"))
        Text(
            text = listOfNotNull(me?.let { lv(it) }, partner?.let { lv(it).removePrefix("Lv ") }).joinToString(" · "),
            fontSize = 12.sp,
            color = HubColors.tint(HubColors.muted, HubColors.text, 0.25f),
        )
        Text(text = row.str("loc"), fontSize = 11.sp, color = HubColors.muted, maxLines = 1, overflow = TextOverflow.Ellipsis, textAlign = TextAlign.Center)
        val link = when {
            me?.bool("linkDead") == true -> "Du: Soul Link"
            partner?.bool("linkDead") == true -> "Partner: Soul Link"
            else -> ""
        }
        if (link.isNotEmpty())
            Text(text = link, fontSize = 10.sp, fontWeight = FontWeight.Bold, color = HubColors.tint(HubColors.muted, DeadRed, 0.45f))
    }
}

// ── Reiter Offen: ein Kasten pro Problem, darunter „Zu prüfen“ ──

@Composable
fun OpenTab(links: JsonObject, partnerName: String, onRows: (List<String>) -> Unit, onPick: (List<String>, String) -> Unit) {
    val open = links.arr("open").objects()
    val check = links.ids("check")
    if (open.isEmpty() && check.isEmpty()) {
        EmptyHint("Alles geklärt ✓")
        return
    }
    if (open.isNotEmpty()) {
        SecHead("Zu klären", open.size, right = "Du · $partnerName", warn = true)
        open.forEach { IssueCard(it, onRows, onPick) }
    } else {
        EmptyHint("Nichts zu klären ✓")
    }
    if (check.isNotEmpty()) {
        SecHead("Zu prüfen", check.size, right = "mehrere Fänge am Ort")
        val shape = RoundedCornerShape(16.dp)
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(shape)
                .background(HubColors.window)
                .border(1.dp, HubColors.line, shape),
        ) {
            check.forEachIndexed { i, id ->
                if (i > 0)
                    Box(Modifier.fillMaxWidth().height(1.dp).background(HubColors.line))
                CheckRow(links.row(id) ?: return@forEachIndexed) { onRows(listOf(id)) }
            }
        }
    }
}

@Composable
private fun IssueCard(issue: JsonObject, onRows: (List<String>) -> Unit, onPick: (List<String>, String) -> Unit) {
    val shape = RoundedCornerShape(16.dp)
    val rows = issue.ids("rows")
    val act = issue.obj("act")
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(HubColors.window)
            .border(1.5.dp, HubColors.warning, shape)
            .clickable { onRows(rows) }
            .padding(start = 12.dp, end = 12.dp, top = 10.dp, bottom = 10.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text(text = issue.str("title"), fontSize = 13.sp, fontWeight = FontWeight.Bold, color = HubColors.warning)
        val text = issue.str("text")
        if (text.isNotEmpty())
            Text(text = text, fontSize = 12.sp, color = HubColors.muted)
        Row(verticalAlignment = Alignment.CenterVertically) {
            IssueSide(issue.arr("me").objects(), Modifier.weight(1.2f))
            LinkMark(issue.str("chain"), width = 30.dp)
            IssueSide(issue.arr("partner").objects(), Modifier.weight(1f))
        }
        if (act != null) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                PillButton(act.str("text"), primary = true, modifier = Modifier.weight(1f)) {
                    when (act.str("act")) {
                        "pick" -> onPick(rows, act.str("a"))
                        else -> DuoTransport.linkAction(act.str("act"), act.str("a"), act.str("b"))
                    }
                }
                PillButton("Anders …", primary = false, modifier = Modifier.weight(1f)) { onRows(rows) }
            }
        }
    }
}

@Composable
private fun IssueSide(chips: List<JsonObject>, modifier: Modifier) {
    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        if (chips.isEmpty())
            EmptySlot("")
        chips.forEach { c -> PairChip(c, sub = c.str("sub"), subWarn = c.bool("warn")) }
    }
}

@Composable
private fun CheckRow(row: JsonObject, onClick: () -> Unit) {
    val confirm = row.arr("acts").objects().firstOrNull { it.str("act") == "confirm" }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(start = 12.dp, end = 10.dp, top = 8.dp, bottom = 8.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(text = row.str("loc"), fontSize = 12.sp, color = HubColors.muted, modifier = Modifier.weight(1f))
            if (confirm != null)
                SmallButton(confirm.str("text"), onClick = { DuoTransport.linkAction("confirm", confirm.str("a"), confirm.str("b")) })
        }
        PairBody(row)
    }
}

/** Runder Knopf im Kasten: primary = Akzent */
@Composable
private fun PillButton(text: String, primary: Boolean, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(18.dp)
    Box(
        modifier = modifier
            .height(38.dp)
            .clip(shape)
            .background(if (primary) HubColors.accent else HubColors.surface)
            .then(if (primary) Modifier else Modifier.border(1.dp, HubColors.line, shape))
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(text = text, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = if (primary) HubColors.accentText else HubColors.text)
    }
}

/** Dein Pokémon – Kette – Pokémon des Partners (leerer Platz mit Grund, wo einer fehlt) */
@Composable
private fun PairBody(row: JsonObject) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        val me = row.obj("me")
        val partner = row.obj("partner")
        Box(Modifier.weight(1.2f)) { if (me != null) PairChip(me) else EmptySlot(row.str("note")) }
        LinkMark(chainOf(row))
        Box(Modifier.weight(1f)) { if (partner != null) PairChip(partner) else EmptySlot(row.str("note")) }
    }
}

// ── Schublade: eine oder mehrere Zeilen (Bisaflor mit zwei Partnern, „Anders …“), Partner wählen ──

/** Was die Paar-Schublade zeigt – bleibt erhalten, solange die Duo-Seite im Stapel liegt */
@Stable
class PairSheetState {
    val sheet = HubSheetState()
    var ids by mutableStateOf<List<String>>(emptyList())
    var snapshots by mutableStateOf<Map<String, JsonObject>>(emptyMap())   // Stand beim Antippen, falls Zeilen verschwinden
    var detailKey by mutableStateOf("")                                     // Team-Kachel: Schlüssel für Live-KP in der Schublade
    var detailOwner by mutableStateOf("")                                   // Besitzer-Name (Partner oder „Du“)
    var detailFallback by mutableStateOf<JsonObject?>(null)                 // Stand beim Antippen (auch falls nicht mehr im Team)
    var pickKey by mutableStateOf("")                                       // "" = Knöpfe, sonst Partner-Auswahl
    var confirm by mutableStateOf("")                                       // offene Rückfrage: Shiny-Kandidat | "act:…"

    val hasDetail: Boolean get() = detailFallback != null

    fun open(rowIds: List<String>, links: JsonObject?, mon: JsonObject? = null, owner: String = "") {
        ids = rowIds
        snapshots = rowIds.mapNotNull { id -> links.row(id)?.let { id to it } }.toMap()
        detailKey = mon?.str("key") ?: ""
        detailOwner = owner
        detailFallback = mon
        pickKey = ""
        confirm = ""
        sheet.show()
    }

    fun hide() {
        sheet.hide()
        confirm = ""
    }

    /** Gleich die Partner-Auswahl für key (Knopf „Partner wählen“ im Offen-Kasten); Zurück führt zu den Knöpfen */
    fun openPick(rowIds: List<String>, links: JsonObject?, key: String) {
        open(rowIds, links)
        pickKey = key
    }

    /** Neuester Stand der Zeilen – sonst der beim Antippen */
    fun rows(links: JsonObject?): List<JsonObject> = ids.mapNotNull { links.row(it) ?: snapshots[it] }
}

/** Inhalt der Paar-Schublade (Variante A, Phase 7): oben Team-Details + Live-KP + Attacken, darunter Soul-Link-Aktionen */
@Composable
fun ColumnScope.PairSheet(
    links: JsonObject?,
    p: PairSheetState,
    partnerName: String,
    teamMon: JsonObject? = null,
    onPokedex: ((JsonObject) -> Unit)? = null,
) {
    if (p.pickKey.isNotEmpty()) {
        PickPartner(p, links, partnerName)
        return
    }
    val rows = p.rows(links)
    if (teamMon != null) {
        TeamMonDetail(mon = teamMon, owner = p.detailOwner)
        if (rows.isNotEmpty()) {
            Box(Modifier.fillMaxWidth().padding(vertical = 2.dp).height(1.dp).background(HubColors.line))
        }
    }
    val shown = mutableSetOf<String>()   // Bisaflor mit zwei Partnern: „Als tot markieren“ nur einmal
    rows.forEachIndexed { i, row ->
        if (i > 0)
            Box(Modifier.fillMaxWidth().padding(vertical = 4.dp).height(1.dp).background(HubColors.line))
        PairActions(row, p, partnerName, labels = i == 0, shown = shown)
    }
    if (teamMon != null && !teamMon.bool("egg") && onPokedex != null)
        SheetButton("Im Pokédex ansehen", "normal") { onPokedex(teamMon) }
}

/** Team-Pokémon-Details oben in der Duo-Schublade (Vorlage DuoPage.qml Variante A, Nico 16.12.2026) */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ColumnScope.TeamMonDetail(mon: JsonObject, owner: String) {
    val c = HubColors
    val types = LocalHubTypes.current
    val gen = LocalHubInfo.current.generation
    val egg = mon.bool("egg")
    val dead = mon.bool("dead")
    val fainted = mon.bool("fainted")
    val maxHp = mon.int("maxHp")
    val hp = mon.int("hp").coerceIn(0, maxOf(1, maxHp))
    val hpPct = if (maxHp > 0) (hp * 100.0 / maxHp).coerceIn(0.0, 100.0) else 0.0
    val hpCol = if (dead) DeadRed else if (fainted || hp == 0) FaintRed else hpColor(hpPct)
    val statusTag = when {
        dead -> "☠ TOT"
        fainted -> "K.O."
        else -> mon.str("status")
    }

    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        if (egg) {
            PixelSprite(url = iconUrl("egg"), box = 72.dp, filter = if (dead || fainted) GreyFaint else null)
        } else {
            MonSprite(
                id = mon.str("sprite").ifEmpty { mon.int("species").toString() },
                box = 72.dp,
                female = mon.bool("female"),
                filter = if (dead || fainted) GreyFaint else null,
            )
        }
        Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    text = mon.str("nick"),
                    fontSize = 19.sp,
                    fontWeight = FontWeight.Bold,
                    color = c.text,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f),
                )
                GenderMark(if (egg) 2 else mon.int("gender"))
            }
            Text(
                text = (if (egg) "Ei" else mon.str("name") +
                    (if (mon.str("formName").isNotEmpty()) " (" + mon.str("formName") + ")" else "") +
                    " · Lv " + mon.int("level") + (if (mon.bool("shiny")) "  ✦" else "")) +
                    (if (owner.isNotEmpty()) " · $owner" else ""),
                fontSize = 12.sp,
                color = c.muted,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (!egg) {
                // Typen + Live-KP-Leiste direkt daneben
                Row(
                    modifier = Modifier.fillMaxWidth().padding(top = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        mon.arr("types")?.forEach { t ->
                            val id = (t as? JsonPrimitive)?.content?.toIntOrNull() ?: return@forEach
                            TypeChip(typeId = id, text = types.nameOf(id).ifEmpty { "???" }, small = true)
                        }
                    }
                    if (maxHp > 0) {
                        Column(
                            modifier = Modifier.weight(1f).widthIn(min = 84.dp),
                            verticalArrangement = Arrangement.spacedBy(3.dp),
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                Text(
                                    text = "$hp/$maxHp KP",
                                    fontSize = 11.sp,
                                    fontFamily = FontFamily.Monospace,
                                    fontWeight = FontWeight.Bold,
                                    color = hpCol,
                                    maxLines = 1,
                                )
                                Spacer(Modifier.weight(1f))
                                if (statusTag.isNotEmpty()) {
                                    val sc = statusColor(statusTag)
                                    Box(
                                        modifier = Modifier
                                            .clip(RoundedCornerShape(4.dp))
                                            .background(sc)
                                            .padding(horizontal = 4.dp, vertical = 1.dp),
                                    ) {
                                        Text(
                                            text = statusTag,
                                            fontSize = 9.sp,
                                            fontWeight = FontWeight.Black,
                                            color = onColor(sc),
                                        )
                                    }
                                }
                            }
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(6.dp)
                                    .clip(RoundedCornerShape(3.dp))
                                    .background(c.bg),
                            ) {
                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth((hpPct / 100.0).toFloat())
                                        .fillMaxHeight()
                                        .clip(RoundedCornerShape(3.dp))
                                        .background(hpCol),
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    // Fähigkeit, Item, Wesen (mit +/− bzw. Neutral direkt im Wesen-Feld)
    val ability = mon.str("ability")
    val item = mon.str("item")
    val nature = mon.str("nature")
    val natureEffect = mon.str("natureEffect")
    if (!egg && (ability.isNotEmpty() || item.isNotEmpty() || nature.isNotEmpty())) {
        Row(
            modifier = Modifier.fillMaxWidth().height(IntrinsicSize.Min),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            DuoFactPill("Fähigkeit", ability.ifEmpty { "—" }, modifier = Modifier.weight(1f).fillMaxHeight())
            DuoFactPill("Item", item.ifEmpty { "—" }, modifier = Modifier.weight(1f).fillMaxHeight())
            DuoFactPill("Wesen", nature.ifEmpty { "—" }, sub = natureEffect, modifier = Modifier.weight(1f).fillMaxHeight())
        }
    }

    // Attacken (4 Zeilen mit Typ-Farbbalken, Kategorie-Plakette und AP)
    val moves = if (egg) emptyList() else mon.arr("moves").objects()
    if (moves.isNotEmpty()) {
        Text(
            text = "ATTACKEN",
            fontSize = 11.sp,
            fontWeight = FontWeight.Black,
            letterSpacing = 1.2.sp,
            color = c.accent,
        )
        Column(modifier = Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            moves.forEach { mv ->
                val cat = moveCatStyle(mv.str("cat").ifEmpty { "status" })
                val pp = mv.int("pp")
                val maxPp = mv.int("maxPp")
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Box(
                        modifier = Modifier
                            .width(6.dp)
                            .height(22.dp)
                            .clip(RoundedCornerShape(3.dp))
                            .background(HubTypeColors.of(mv.int("type"), gen)),
                    )
                    Text(
                        text = mv.str("name"),
                        fontSize = 14.sp,
                        color = c.text,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f),
                    )
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(5.dp))
                            .background(cat.bg)
                            .padding(horizontal = 6.dp, vertical = 2.dp),
                    ) {
                        Text(
                            text = cat.label,
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = cat.fg,
                        )
                    }
                    Text(
                        text = "AP $pp/$maxPp",
                        fontSize = 12.sp,
                        fontFamily = FontFamily.Monospace,
                        color = if (pp == 0) FaintRed else c.muted,
                    )
                }
            }
        }
    }
}

@Composable
private fun DuoFactPill(label: String, value: String, sub: String = "", modifier: Modifier = Modifier) {
    val c = HubColors
    val shape = RoundedCornerShape(10.dp)
    Column(
        modifier = modifier
            .clip(shape)
            .background(c.surface)
            .border(1.dp, c.line, shape)
            .padding(horizontal = 10.dp, vertical = 7.dp),
        verticalArrangement = Arrangement.Center,
    ) {
        Text(text = label, fontSize = 11.sp, color = c.muted, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Text(
            text = value,
            fontSize = 13.sp,
            fontWeight = FontWeight.SemiBold,
            color = c.text,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        if (sub.isNotEmpty()) {
            Text(
                text = sub,
                fontSize = 10.sp,
                color = if (sub == "Neutral") c.muted else c.accent,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
private fun ColumnScope.PairActions(row: JsonObject, p: PairSheetState, partnerName: String, labels: Boolean, shown: MutableSet<String>) {
    val c = HubColors
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(text = row.str("loc"), fontSize = 17.sp, fontWeight = FontWeight.Bold, color = c.text, modifier = Modifier.weight(1f))
        SrcBadge(row.str("src"), row.str("srcText"))
    }
    if (labels) {
        Row(modifier = Modifier.fillMaxWidth().padding(horizontal = 2.dp)) {
            Text(text = "Du", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = c.muted, modifier = Modifier.weight(1.2f))
            Box(Modifier.size(width = 26.dp, height = 1.dp))
            Text(text = partnerName, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = c.muted, modifier = Modifier.weight(1f))
        }
    }
    PairBody(row)

    val state = row.str("state")
    val note = row.str("note")
    val type = row.str("type")
    if (type != "solo" && type != "ignored" && note.isNotEmpty())
        Text(text = note, fontSize = 13.sp, color = if (state == "team") c.tint(c.text, c.warning, 0.5f) else c.muted)
    val lockNote = row.str("lockNote")
    if (lockNote.isNotEmpty())
        Text(text = lockNote, fontSize = 13.sp, color = c.muted)

    val acts = row.arr("acts").objects().filter { it.str("act") != "kill" || shown.add("kill:" + it.str("a")) }
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        acts.forEach { act ->
            val a = act.str("a")
            val b = act.str("b")
            val kind = act.str("act")
            // Knöpfe mit Rückfrage (Tod zurücknehmen / als tot markieren): Rückfrage erscheint an Stelle des Knopfs
            val confirm = act.obj("confirm")
            val confirmId = "act:$kind:$a:$b"
            val run = {
                when (kind) {
                    "revive", "kill" -> DuoTransport.fateAction(kind, a, b)   // Tod im Duo – eigenes sofort, Partner per Auftrag
                    else -> DuoTransport.linkAction(kind, a, b)
                }
                p.hide()
            }
            when {
                kind == "pick" -> SheetButton(act.str("text"), act.str("kind")) {
                    p.pickKey = a
                    p.confirm = ""
                    p.sheet.scrollToTop()
                }
                confirm != null && p.confirm == confirmId -> ConfirmBox(
                    title = confirm.str("title"),
                    text = confirm.str("text"),
                    ok = confirm.str("ok"),
                    onCancel = { p.confirm = "" },
                    onOk = run,
                )
                confirm != null -> SheetButton(act.str("text"), act.str("kind")) { p.confirm = confirmId }
                else -> SheetButton(act.str("text"), act.str("kind"), run)
            }
        }
    }
}

/** Partner wählen (wie Hub openPicker): gleicher Fangort, ohne Partner, schon verknüpft */
@Composable
private fun ColumnScope.PickPartner(p: PairSheetState, links: JsonObject?, partnerName: String) {
    val c = HubColors
    val key = p.pickKey
    BackHandler { p.pickKey = ""; p.confirm = "" }   // Zurück = wieder die Knöpfe (die Schublade selbst bleibt offen)
    val pick by produceState<JsonObject?>(initialValue = null, key, links) {
        value = withContext(Dispatchers.Default) {
            runCatching { Json.parseToJsonElement(DuoNative.pickJson(key)) as? JsonObject }.getOrNull()
        }
    }
    val data = pick ?: return
    val self = data.obj("self")
    if (self == null) {
        Text(text = "Das geht gerade nicht (Shiny-Link ist fest oder das Pokémon ist weg).", fontSize = 14.sp, color = c.muted)
        TextAction("Zurück", c.accent) { p.pickKey = "" }
        return
    }

    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        MonIcon(self, scale = 2)
        Column(modifier = Modifier.weight(1f)) {
            Text(text = "Partner wählen", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = c.text)
            Text(
                text = self.str("nick") + " (" + (if (self.bool("mine")) "deins" else partnerName) + ") · " + data.str("loc"),
                fontSize = 13.sp,
                color = c.muted,
            )
        }
    }
    val current = data.obj("current")
    if (current != null) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(text = "Jetzt verknüpft mit", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = c.muted)
            PairChip(current)
        }
    }

    // Shiny: Link wird fest – vorher fragen
    if (p.confirm.isNotEmpty()) {
        val chosen = data.arr("groups").objects().flatMap { it.arr("items").objects() }.firstOrNull { it.str("key") == p.confirm }
        if (chosen != null) {
            ConfirmBox(
                title = "Shiny-Link festlegen?",
                text = self.str("nick") + " und " + chosen.str("nick") + " werden per Shiny-Link verknüpft. Danach können " +
                    "weder du noch " + partnerName + " ihn ändern. Wer schon einen Partner hat, behält ihn (dann zwei).",
                ok = "Festlegen",
                onCancel = { p.confirm = "" },
                onOk = {
                    DuoTransport.linkAction("link", key, chosen.str("key"))
                    p.hide()
                },
            )
        }
    }

    val groups = data.arr("groups").objects()
    if (groups.isEmpty())
        Text(text = "Keine Pokémon auf der anderen Seite frei.", fontSize = 13.sp, color = c.muted)
    groups.forEach { g ->
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(
                text = g.str("title").uppercase(),
                fontSize = 11.sp,
                fontWeight = FontWeight.Black,
                letterSpacing = 1.2.sp,
                color = c.accent,
                modifier = Modifier.padding(start = 4.dp, top = 4.dp),
            )
            g.arr("items").objects().forEach { item ->
                PickItem(item) {
                    if (item.bool("lock")) {
                        p.confirm = item.str("key")
                        p.sheet.scrollToTop()
                    } else {
                        DuoTransport.linkAction("link", key, item.str("key"))
                        p.hide()
                    }
                }
            }
        }
    }

    Row(modifier = Modifier.align(Alignment.CenterHorizontally)) {
        TextAction("Zurück", c.muted) { p.pickKey = ""; p.confirm = "" }
        TextAction("Ohne Partner lassen", c.accent) {
            DuoTransport.linkAction("none", key)
            p.hide()
        }
    }
}

/** Ein Kandidat: Symbol, Name, Lv · Ort (⇄ aktueller Partner), rechts wo er ist bzw. „Shiny-Link“ */
@Composable
private fun PickItem(item: JsonObject, onClick: () -> Unit) {
    val c = HubColors
    val shape = RoundedCornerShape(12.dp)
    val dead = item.bool("dead")
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(c.surface)
            .clickable(onClick = onClick)
            .padding(horizontal = 10.dp, vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        MonIcon(item, scale = 1, grey = dead)
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = item.str("nick") + (if (item.bool("shiny")) " ✦" else "") + (if (item.bool("egg")) "" else "  Lv " + item.int("level")),
                fontSize = 14.sp,
                fontWeight = FontWeight.Bold,
                color = if (dead) c.muted else c.text,
            )
            Text(text = item.str("sub"), fontSize = 12.sp, color = c.muted, lineHeight = 14.sp)
        }
        Column(horizontalAlignment = Alignment.End) {
            Text(text = item.str("where"), fontSize = 12.sp, color = if (dead) c.tint(c.muted, DeadRed, 0.6f) else c.muted)
            if (item.bool("lock"))
                Text(text = "Shiny-Link", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = c.tint(c.text, c.highlight, 0.6f))
        }
    }
}

/** Großer Knopf in der Schublade: primary = Akzent, danger = rötlich, sonst schlicht */
@Composable
private fun SheetButton(text: String, kind: String, onClick: () -> Unit) {
    val c = HubColors
    val shape = RoundedCornerShape(12.dp)
    val (bg, fg) = when (kind) {
        "primary" -> c.accent to c.accentText
        "danger" -> c.tint(c.window, DeadRed, 0.3f) to c.text
        else -> c.surface to c.text
    }
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(46.dp)
            .clip(shape)
            .background(bg)
            .let { if (kind == "danger") it.border(1.dp, c.tint(c.window, DeadRed, 0.8f), shape) else it }
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(text = text, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = fg)
    }
}

/** Rückfrage in der Schublade (statt eines Dialogs – der wäre ein eigenes Fenster über dem Spiel) */
@Composable
fun ConfirmBox(title: String, text: String, ok: String, onCancel: () -> Unit, onOk: () -> Unit) {
    val c = HubColors
    val shape = RoundedCornerShape(12.dp)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(c.tint(c.window, DeadRed, 0.22f))
            .border(1.dp, c.tint(c.window, DeadRed, 0.7f), shape)
            .padding(start = 12.dp, end = 4.dp, top = 6.dp, bottom = 6.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        Text(text = title, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = c.text, modifier = Modifier.padding(top = 4.dp))
        Text(text = text, fontSize = 14.sp, color = c.text, modifier = Modifier.padding(end = 8.dp))
        Row(modifier = Modifier.align(Alignment.End)) {
            TextAction("Abbrechen", c.muted, onCancel)
            TextAction(ok, Color(0xFFFF8F9F), onOk)
        }
    }
}
