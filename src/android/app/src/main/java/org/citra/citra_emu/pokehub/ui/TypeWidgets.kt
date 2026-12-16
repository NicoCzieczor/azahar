package org.citra.citra_emu.pokehub.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt

// PokéHub 3DS: Typ-Bausteine (mit Gen-6-Fee-Unterstützung)

@Composable
fun TypeIcon(typeId: Int, size: Dp, modifier: Modifier = Modifier) {
    val sheet = LocalTypeSheet.current
    val gen = LocalHubInfo.current.generation
    val pos = typeIconPos(typeId, gen)
    if (sheet == null || pos == null) {
        Box(modifier.size(size).clip(CircleShape).background(HubTypeColors.of(typeId, gen)))
        return
    }
    Canvas(modifier.size(size)) {
        val cx = pos[0] * 216f + pos[2]
        val cy = pos[1] * 239f + pos[3]
        val src = 144f
        val left = (cx - src / 2).roundToInt().coerceIn(0, sheet.width - src.toInt())
        val top = (cy - src / 2).roundToInt().coerceIn(0, sheet.height - src.toInt())
        drawImage(
            image = sheet,
            srcOffset = IntOffset(left, top),
            srcSize = IntSize(src.toInt(), src.toInt()),
            dstOffset = IntOffset.Zero,
            dstSize = IntSize(this.size.width.roundToInt(), this.size.height.roundToInt()),
            filterQuality = FilterQuality.High,
        )
    }
}

@Composable
fun TypeChip(
    typeId: Int,
    text: String,
    modifier: Modifier = Modifier,
    selected: Boolean = false,
    small: Boolean = false,
    onClick: (() -> Unit)? = null,
) {
    val gen = LocalHubInfo.current.generation
    val tc = HubTypeColors.of(typeId, gen)
    val pill = RoundedCornerShape(50)
    Row(
        modifier = modifier
            .drawBehind {
                if (selected) {
                    val inset = 3.dp.toPx()
                    drawRoundRect(
                        color = HubColors.text,
                        topLeft = Offset(-inset, -inset),
                        size = Size(size.width + 2 * inset, size.height + 2 * inset),
                        cornerRadius = CornerRadius(size.height / 2 + inset),
                        style = Stroke(width = 2.dp.toPx()),
                    )
                }
            }
            .height(if (small) 30.dp else 42.dp)
            .clip(pill)
            .background(tc)
            .let { if (onClick != null) it.clickable(onClick = onClick) else it }
            .padding(start = if (small) 4.dp else 5.dp, end = if (small) 11.dp else 13.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(if (small) 5.dp else 7.dp),
    ) {
        TypeIcon(typeId, if (small) 22.dp else 32.dp)
        Text(
            text = text,
            fontSize = if (small) 12.sp else 13.sp,
            fontWeight = FontWeight.Bold,
            color = onColor(tc),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun EffectRow(mult: Double, label: String, types: List<Int>, modifier: Modifier = Modifier) {
    if (types.isEmpty())
        return
    val allTypes = LocalHubTypes.current
    val mc = multColor(mult)
    Row(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(HubColors.surface)
            .padding(10.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
        verticalAlignment = Alignment.Top,
    ) {
        Column(modifier = Modifier.width(64.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(text = multText(mult), fontSize = 18.sp, fontWeight = FontWeight.Black, color = mc)
            Text(text = label, fontSize = 11.sp, color = HubColors.muted, maxLines = 1)
        }
        FlowRow(
            modifier = Modifier.weight(1f),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            for (t in types)
                TypeChip(typeId = t, text = allTypes.nameOf(t), small = true)
        }
    }
}
