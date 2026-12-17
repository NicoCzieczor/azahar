package org.citra.citra_emu.pokehub.ui

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material.Icon
import androidx.compose.material.IconButton
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import org.citra.citra_emu.R
import org.citra.citra_emu.pokehub.DuoNative
import org.citra.citra_emu.pokehub.PokeHubNative

/**
 * PokéHub 3DS: Vollbild-Overlay über dem laufenden 3DS-Spiel (Spiel wird nie pausiert).
 * Zurück-Geste: eine Seite zurück, auf der Startseite zurück zum Spiel.
 */
@Composable
fun PokeHubOverlay(controller: PokeHubController) {
    val keyboard = LocalSoftwareKeyboardController.current
    val focusManager = LocalFocusManager.current
    LaunchedEffect(controller.isOpen, controller.stack.size) {
        focusManager.clearFocus(force = true)
        keyboard?.hide()
    }

    // Dezentes Erstbegegnungs-Schild über dem Spiel (nur bei geschlossenem PokéHub)
    EncounterBadge(controller)

    AnimatedVisibility(
        visible = controller.isOpen,
        enter = fadeIn(tween(150)) + slideInVertically(tween(200)) { it / 16 },
        exit = fadeOut(tween(120)),
    ) {
        PokeHubTheme {
            BackHandler(enabled = controller.isOpen) { controller.back() }
            LivePolling(controller)

            val types by rememberView("types")
            val typeSheet by rememberTypeSheet()
            val data = controller.live.obj("data")
            CompositionLocalProvider(
                LocalHubTypes provides remember(types) { parseTypes(types) },
                LocalTypeSheet provides typeSheet,
                LocalHubInfo provides HubInfo(
                    gameName = data.str("gameName"),
                    dataLabel = data.str("label"),
                    revision = data.dbl("revision").toLong(),
                    generation = data.int("generation").takeIf { it > 0 } ?: 6,
                    speciesCount = data.int("speciesCount"),
                    spriteBase = data.str("spriteBase"),
                ),
                LocalHubController provides controller,
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(HubColors.bg)
                        .pointerInput(Unit) {
                            awaitPointerEventScope {
                                while (true) awaitPointerEvent()
                            }
                        }
                        .windowInsetsPadding(WindowInsets.safeDrawing)
                ) {
                    Column(modifier = Modifier.fillMaxSize()) {
                        val top = controller.stack.last()
                        HubTopBar(
                            title = top.title,
                            canGoBack = controller.stack.size > 1,
                            onBack = controller::back,
                            onClose = controller::close,
                        )
                        AnimatedContent(
                            targetState = controller.stack.size to top,
                            transitionSpec = {
                                val forward = targetState.first >= initialState.first
                                (slideInHorizontally(tween(200)) { if (forward) it / 4 else -it / 4 } + fadeIn(tween(200)))
                                    .togetherWith(
                                        slideOutHorizontally(tween(200)) { if (forward) -it / 4 else it / 4 } + fadeOut(tween(150))
                                    )
                            },
                            label = "PokeHubPage",
                        ) { (_, shown) ->
                            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
                                Box(modifier = Modifier.widthIn(max = 600.dp)) {
                                    when (shown.page) {
                                        HubPage.HOME -> HomePage(shown, controller.live, controller.run, controller.duo, onOpen = controller::open)
                                        HubPage.TEAM -> TeamPage(shown, controller)
                                        HubPage.RUN -> RunPage(shown, controller)
                                        HubPage.HISTORY -> HistoryPage(shown, controller)
                                        HubPage.ROUTES -> RoutesPage(shown, controller)
                                        HubPage.DUO -> DuoPage(shown, controller)
                                        else -> HomePage(shown, controller.live, controller.run, controller.duo, onOpen = controller::open)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun LivePolling(controller: PokeHubController) {
    LaunchedEffect(Unit) {
        var seenLive = Long.MIN_VALUE
        var seenRun = Long.MIN_VALUE
        var seenData = Long.MIN_VALUE
        var seenDuo = Long.MIN_VALUE
        var seenDuoData = Long.MIN_VALUE
        var seenLinks = Long.MIN_VALUE
        var seenBattle = Long.MIN_VALUE
        var seenRoutesDuo = Long.MIN_VALUE
        while (isActive) {
            val duoRevision = DuoNative.revision()
            val duoData = PokeHubNative.dataRevision()
            if (duoRevision != seenDuo || duoData != seenDuoData) {
                seenDuo = duoRevision
                seenDuoData = duoData
                withContext(Dispatchers.Default) { parseObject(DuoNative.pageJson()) }?.let { controller.duo = it }
                val links = withContext(Dispatchers.Default) {
                    val revision = DuoNative.linksRevision()
                    if (revision != seenLinks) revision to parseObject(DuoNative.linksJson()) else null
                }
                if (links != null) {
                    seenLinks = links.first
                    controller.duoLinks = links.second
                }
            }

            val liveRevision = PokeHubNative.liveRevision()
            val runRevision = PokeHubNative.runRevision()
            val dataRevision = PokeHubNative.dataRevision()
            val battleRevision = PokeHubNative.battleRevision()
            if (liveRevision != seenLive || runRevision != seenRun || dataRevision != seenData ||
                battleRevision != seenBattle || duoRevision != seenRoutesDuo
            ) {
                seenBattle = battleRevision
                seenRoutesDuo = duoRevision
                withContext(Dispatchers.Default) { parseObject(PokeHubNative.routesJson()) }?.let { controller.routes = it }
            }
            if (liveRevision != seenLive || runRevision != seenRun || dataRevision != seenData) {
                val logToo = runRevision != seenRun || dataRevision != seenData
                seenLive = liveRevision
                seenRun = runRevision
                seenData = dataRevision
                val (live, run, log) = withContext(Dispatchers.Default) {
                    Triple(
                        parseObject(PokeHubNative.liveJson()),
                        parseObject(PokeHubNative.runJson()),
                        if (logToo) runCatching { Json.parseToJsonElement(PokeHubNative.runLogJson()).jsonArray }.getOrNull() else null,
                    )
                }
                if (live != null) {
                    controller.live = live
                    controller.liveCount++
                }
                if (run != null)
                    controller.run = run
                if (log != null)
                    controller.runLog = log
            }
            delay(250)
        }
    }
}

private fun parseObject(text: String): JsonObject? =
    runCatching { Json.parseToJsonElement(text).jsonObject }.getOrNull()

@Composable
private fun HubTopBar(title: String, canGoBack: Boolean, onBack: () -> Unit, onClose: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .height(HubDims.toolbarHeight)
            .background(if (canGoBack) HubColors.window else HubColors.bg)
            .padding(horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (canGoBack) {
            IconButton(onClick = onBack) {
                Icon(painterResource(R.drawable.pokehub_ic_back), contentDescription = "Zurück", tint = Color.Unspecified)
            }
        } else {
            Spacer(Modifier.width(12.dp))
        }
        Text(
            text = title,
            fontSize = 19.sp,
            fontWeight = FontWeight.SemiBold,
            color = HubColors.text,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f),
        )
        IconButton(onClick = onClose) {
            Icon(painterResource(R.drawable.pokehub_ic_close), contentDescription = "Zurück zum Spiel", tint = HubColors.muted)
        }
    }
}

fun Modifier.hubTextInput(controller: PokeHubController): Modifier =
    onFocusChanged { controller.textInputFocused = it.isFocused }

val LocalHubController = staticCompositionLocalOf<PokeHubController?> { null }
