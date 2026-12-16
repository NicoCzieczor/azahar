package org.citra.citra_emu.pokehub.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.serialization.json.JsonObject

/**
 * PokéHub 3DS: Startseite – zeigt nur Seiten, die das Spiel schon unterstützt (Nico, 15.12.2026).
 * Vorlage: HomePage.qml / HomePage.kt.
 */
// Teil 3: Team, Verlauf, Begegnungen und Duo freigeschaltet (Run in Phase 9, Rechner in Phase 10).
private val BUILT_UI_FEATURES = setOf("team", "history", "routes", "duo")

@Composable
fun HomePage(entry: HubEntry, live: JsonObject?, run: JsonObject?, duo: JsonObject?, onOpen: (HubPage) -> Unit) {
    val data = live.obj("data")
    val state = live.str("state")
    val feat = live.obj("features")
    fun has(key: String): Boolean = key in BUILT_UI_FEATURES && (feat == null || feat.bool(key))

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(entry.scroll)
            .padding(HubDims.pad),
        verticalArrangement = Arrangement.spacedBy(HubDims.gap),
    ) {
        Column(modifier = Modifier.padding(bottom = 4.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(
                text = buildAnnotatedString {
                    append("Poké")
                    withStyle(SpanStyle(color = HubColors.highlight)) { append("Hub") }
                },
                fontSize = 30.sp,
                fontWeight = FontWeight.Bold,
                color = HubColors.text,
            )
            val gameName = data.str("gameName")
            if (gameName.isNotEmpty()) {
                Text(text = gameName + " · " + data.str("label"), fontSize = 13.sp, color = HubColors.muted)
            }
        }

        if (state == "other") {
            val shape = RoundedCornerShape(12.dp)
            Text(
                text = buildAnnotatedString {
                    append("Geladen ist ")
                    withStyle(SpanStyle(fontWeight = FontWeight.Bold)) {
                        append(live.obj("game").str("name").ifEmpty { "ein anderes Spiel" })
                    }
                    append(". Dafür gibt es noch keine eigenen Daten.")
                },
                fontSize = 13.sp,
                color = HubColors.text,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(shape)
                    .background(HubColors.tint(HubColors.window, HubColors.warning, 0.16f))
                    .border(1.dp, HubColors.tint(HubColors.window, HubColors.warning, 0.55f), shape)
                    .padding(horizontal = 14.dp, vertical = 12.dp),
            )
        }

        val myGameRows = buildList<Triple<HubPage, String, () -> Unit>> {
            if (has("team")) {
                val party = live.arr("party")
                val teamText = if (state == "live" && party != null && party.isNotEmpty()) {
                    party.joinToString(", ") { (it as? JsonObject).str("nick") }
                } else {
                    "Team und Boxen live aus dem Spiel."
                }
                add(Triple(HubPage.TEAM, teamText) { onOpen(HubPage.TEAM) })
            }
            if (has("run")) {
                val runPage = run.obj("page")
                val fights = runPage.arr("fights")
                val next = runPage.int("next")
                val nextFight = if (runPage.bool("hasRun") && fights != null && next < fights.size) fights[next] as? JsonObject else null
                val capLevel = runPage.int("capLevel")
                val runText = if (nextFight != null) {
                    "Als Nächstes: " + nextFight.str("kind") + " " + nextFight.str("name") + (if (capLevel > 0) " · Level-Cap $capLevel" else "")
                } else {
                    "Kämpfe, Level-Cap und Friedhof."
                }
                add(Triple(HubPage.RUN, runText) { onOpen(HubPage.RUN) })
            }
            if (has("history")) {
                add(Triple(HubPage.HISTORY, "Fänge, Tode und Entwicklungen dieses Runs.") { onOpen(HubPage.HISTORY) })
            }
            if (has("routes")) {
                add(Triple(HubPage.ROUTES, "Erstbegegnung je Route und gesperrte Arten.") { onOpen(HubPage.ROUTES) })
            }
        }
        if (myGameRows.isNotEmpty()) {
            SectionLabel("Mein Spiel")
            MenuWindow {
                myGameRows.forEachIndexed { idx, (page, desc, action) ->
                    MenuRow(page.icon, page.title, desc, showDivider = idx < myGameRows.lastIndex, onClick = action)
                }
            }
        }

        if (has("duo")) {
            SectionLabel("Soul Link")
            MenuWindow {
                val status = duo.obj("status")
                val partner = duo.obj("partner")
                val duoText = when {
                    duo.int("mySlot") == 0 -> "Mit deinem Partner verbinden – eure Teams live."
                    partner == null -> "Code " + status.str("code") + " · warte auf deinen Partner"
                    else -> "Mit " + partner.str("name").ifEmpty { "Partner" } + " · " + when {
                        status.str("state") != "online" -> "keine Verbindung"
                        status.bool("partnerOnline") -> "online"
                        else -> "offline"
                    }
                }
                MenuRow(HubPage.DUO.icon, HubPage.DUO.title, duoText, showDivider = false) { onOpen(HubPage.DUO) }
            }
        }

        Text(
            text = "Zurück-Geste oder ✕: zurück zum Spiel",
            fontSize = 12.sp,
            color = HubColors.muted,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = HubDims.pad)
                .alpha(0.7f),
        )
    }
}
