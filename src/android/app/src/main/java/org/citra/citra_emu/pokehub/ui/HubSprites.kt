package org.citra.citra_emu.pokehub.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import coil.compose.AsyncImagePainter
import coil.compose.rememberAsyncImagePainter
import coil.request.ImageRequest
import kotlinx.serialization.json.JsonObject
import kotlin.math.roundToInt

// PokéHub 3DS: Pokémon-Bilder (online geladen + Coil-Cache).
// Gen 6+ nutzt hochauflösende Pokémon-HOME-Renderbilder (weich skalieren via MonSprite), kleine Team-Symbole
// (40 × 30 px) und Item-Icons bleiben scharfe Pixelgrafik (PixelSprite).

private const val ICON_BASE = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/versions/generation-vii/icons/"
private const val ORAS_FALLBACK_BASE = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/versions/generation-vi/omega-ruby-alpha-sapphire/"

@Composable
fun spriteUrl(id: String, female: Boolean = false): String {
    val base = LocalHubInfo.current.spriteBase
    return if (id.isEmpty() || id == "0" || base.isEmpty()) "" else base + (if (female) "female/" else "") + id + ".png"
}

@Composable
fun spriteFallbackUrl(id: String, female: Boolean = false): String {
    if (id.isEmpty() || id == "0" || LocalHubInfo.current.generation < 6)
        return ""
    return ORAS_FALLBACK_BASE + (if (female) "female/" else "") + id + ".png"
}

fun iconUrl(id: String): String = if (id.isEmpty() || id == "0") "" else "$ICON_BASE$id.png"

fun itemSpriteUrl(key: String): String =
    if (key.isEmpty()) "" else "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/$key.png"

fun greyFilter(brightness: Float): ColorFilter {
    val o = brightness * 255f
    return ColorFilter.colorMatrix(
        ColorMatrix(
            floatArrayOf(
                0.213f, 0.715f, 0.072f, 0f, o,
                0.213f, 0.715f, 0.072f, 0f, o,
                0.213f, 0.715f, 0.072f, 0f, o,
                0f, 0f, 0f, 1f, 0f,
            )
        )
    )
}

val GreyFaint = greyFilter(-0.15f)
val GreyMissing = greyFilter(-0.4f)

/**
 * Großes Pokémon-Sprite: Gen 6+ (hochauflösende HOME-Renderbilder) sauber eingepasst mit weichem Filter + ORAS-Rückfall
 * für seltene Formen; Gen 4/5 als scharfe Pixelgrafik.
 */
@Composable
fun MonSprite(
    id: String,
    box: Dp,
    modifier: Modifier = Modifier,
    female: Boolean = false,
    filter: ColorFilter? = null,
) {
    val info = LocalHubInfo.current
    val url = spriteUrl(id, female)
    val fallback = spriteFallbackUrl(id, female)
    if (info.generation < 6) {
        PixelSprite(url = url, box = box, modifier = modifier, fallbackUrl = fallback, filter = filter)
        return
    }
    val context = LocalContext.current
    var current by remember(url) { mutableStateOf(url) }
    val request = remember(current) {
        ImageRequest.Builder(context).data(current.ifEmpty { null }).build()
    }
    val painter = rememberAsyncImagePainter(model = request, filterQuality = FilterQuality.High)
    if (painter.state is AsyncImagePainter.State.Error && fallback.isNotEmpty() && current != fallback)
        SideEffect { current = fallback }
    Box(modifier = modifier.size(box), contentAlignment = Alignment.Center) {
        Image(
            painter = painter,
            contentDescription = null,
            contentScale = ContentScale.Fit,
            colorFilter = filter,
            modifier = Modifier.fillMaxSize(),
        )
    }
}

@Composable
fun PixelSprite(url: String, box: Dp, modifier: Modifier = Modifier, fallbackUrl: String = "", filter: ColorFilter? = null) =
    PixelSprite(url, box, box, modifier, fallbackUrl, filter)

@Composable
fun PixelSprite(
    url: String,
    width: Dp,
    height: Dp,
    modifier: Modifier = Modifier,
    fallbackUrl: String = "",
    filter: ColorFilter? = null,
) {
    val context = LocalContext.current
    val density = LocalDensity.current
    var current by remember(url) { mutableStateOf(url) }
    val request = remember(current) {
        ImageRequest.Builder(context).data(current.ifEmpty { null }).size(coil.size.Size.ORIGINAL).build()
    }
    val painter = rememberAsyncImagePainter(model = request, filterQuality = FilterQuality.None)
    if (painter.state is AsyncImagePainter.State.Error && fallbackUrl.isNotEmpty() && current != fallbackUrl)
        SideEffect { current = fallbackUrl }
    val intrinsic = painter.intrinsicSize

    Box(modifier = modifier.size(width, height).clipToBounds(), contentAlignment = Alignment.Center) {
        if (intrinsic.isSpecified && intrinsic.width > 0f && intrinsic.height > 0f) {
            val boxPx = with(density) { width.toPx() }
            val scale = (boxPx / intrinsic.width).roundToInt().coerceAtLeast(1)
            Image(
                painter = painter,
                contentDescription = null,
                contentScale = ContentScale.FillBounds,
                colorFilter = filter,
                modifier = Modifier.requiredSize(
                    with(density) { (intrinsic.width * scale).toDp() },
                    with(density) { (intrinsic.height * scale).toDp() },
                ),
            )
        }
    }
}

@Composable
fun BadgeImage(url: String, size: Dp, earned: Boolean = true) {
    AsyncImage(
        model = url.ifEmpty { null },
        contentDescription = null,
        contentScale = ContentScale.Fit,
        colorFilter = if (earned) null else GreyMissing,
        modifier = Modifier.size(size),
    )
}

/** Kettenglied für Soul-Link-Hinweise auf Team- und Duo-Kacheln */
@Composable
fun LinkMark(kind: String, width: Dp = 26.dp, height: Dp = 14.dp, ring: Dp = 11.dp) {
    val color = when (kind) {
        "check", "team" -> HubColors.warning
        "shiny" -> HubColors.highlight
        "dead" -> HubColors.tint(HubColors.muted, DeadRed, 0.4f)
        "broken", "none", "muted" -> HubColors.muted
        else -> HubColors.accent
    }
    if (kind == "none") {
        Spacer(Modifier.size(width, height))
        return
    }
    val broken = kind == "broken"
    Canvas(modifier = Modifier.size(width = width, height = height)) {
        val stroke = Stroke(width = (if (ring < 10.dp) 1.6f else 2f).dp.toPx())
        val w = (if (broken) ring * 0.82f else ring).toPx()
        val h = ring.toPx() * 0.72f
        val y = (size.height - h) / 2
        val gap = if (broken) 4.dp.toPx() else -ring.toPx() * 0.27f
        val left = (size.width - (2 * w + gap)) / 2
        drawRoundRect(color, Offset(left, y), Size(w, h), CornerRadius(h / 2), style = stroke)
        drawRoundRect(color, Offset(left + w + gap, y), Size(w, h), CornerRadius(h / 2), style = stroke)
    }
}

/** Kleines Pokémon-Symbol (Partner-Vorschau an der Team-Kachel, Box-Raster im Duo) */
@Composable
fun MiniIcon(mon: JsonObject, width: Dp = 32.dp, height: Dp = 24.dp, grey: Boolean = false) {
    val species = mon.int("species").toString()
    val id = mon.str("sprite").ifEmpty { species }
    PixelSprite(
        url = iconUrl(id),
        width = width,
        height = height,
        fallbackUrl = if (id != species && id != "egg") iconUrl(species) else "",
        filter = if (grey) GreyFaint else null,
    )
}
