import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.key.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.*
import androidx.compose.ui.window.*
import java.awt.Dimension

private val ink = Color(0xff143334)
private val teal = Color(0xff006b62)
private val mist = Color(0xffe1edeb)
private val paper = Color(0xfff4f6f2)
private val amber = Color(0xffffbf74)
private val muted = Color(0xffa7c6c0)
private val rounded = RoundedCornerShape(14.dp)

fun main() = application {
    var session by remember { mutableStateOf(Session()) }
    Window(
        onCloseRequest = ::exitApplication, title = "Arc",
        state = rememberWindowState(width = 920.dp, height = 714.dp)
    ) {
        val minimum = with(LocalDensity.current) { Dimension(500.dp.roundToPx(), 620.dp.roundToPx()) }
        LaunchedEffect(minimum) { window.minimumSize = minimum }
        MaterialTheme(colors = lightColors(primary = teal, onSurface = ink, background = paper)) {
            Calculator(session) { session = it }
        }
    }
}

@Composable
private fun Calculator(state: Session, update: (Session) -> Unit) {
    val editor = remember { FocusRequester() }
    BoxWithConstraints(Modifier.fillMaxSize().background(paper)) {
        val wide = maxWidth >= 800.dp
        var open by remember(wide) { mutableStateOf(false) }
        fun close() {
            open = false
            editor.requestFocus()
        }
        val recall: (Record) -> Unit = { update(state.recall(it)); close() }
        Box(Modifier.fillMaxSize().onPreviewKeyEvent {
            if (it.type != KeyEventType.KeyDown) return@onPreviewKeyEvent false
            when {
                it.key == Key.Escape -> {
                    if (!open) update(state.clear())
                    close()
                    true
                }
                !wide && it.key == Key.H && it.isCtrlPressed -> {
                    if (open) close() else open = true
                    true
                }
                else -> false
            }
        }) {
            Row(Modifier.fillMaxSize()) {
                Column(Modifier.weight(1f).fillMaxHeight().padding(20.dp)) {
                    Header(state.angle, wide, onMode = {
                        update(state.copy(angle = it))
                        editor.requestFocus()
                    }, onHistory = { open = true })
                    Spacer(Modifier.height(12.dp))
                    OutlinedTextField(
                        value = state.field, onValueChange = { update(state.edit(it)) },
                        readOnly = open, singleLine = true, shape = rounded, isError = state.error != null,
                        label = { Text("Expression") },
                        textStyle = LocalTextStyle.current.copy(fontFamily = FontFamily.Monospace, fontSize = 19.sp),
                        modifier = Modifier.fillMaxWidth().focusRequester(editor).onPreviewKeyEvent {
                            if (it.key != Key.Enter && it.key != Key.NumPadEnter) return@onPreviewKeyEvent false
                            if (!open && it.type == KeyEventType.KeyDown) update(state.commit())
                            true
                        }
                    )
                    LaunchedEffect(Unit) { editor.requestFocus() }
                    Readout(state)
                    Keypad { key ->
                        if (open) return@Keypad
                        update(when (key) {
                            "=" -> state.commit()
                            "AC" -> state.clear()
                            "Del" -> state.backspace()
                            else -> state.insert(tokens[key] ?: key)
                        })
                        editor.requestFocus()
                    }
                }
                if (wide) Rail(state.history, recall)
            }
            if (open) Box(Modifier.fillMaxSize().background(ink.copy(alpha = 0.36f)).clickable { close() })
            AnimatedVisibility(
                visible = open, modifier = Modifier.align(Alignment.CenterEnd),
                enter = slideInHorizontally { it }, exit = slideOutHorizontally { it }
            ) { Rail(state.history, recall, ::close) }
        }
    }
}

@Composable
private fun Header(angle: Angle, wide: Boolean, onMode: (Angle) -> Unit, onHistory: () -> Unit) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Canvas(Modifier.size(32.dp)) {
            drawArc(teal, 147f, 246f, false, style = Stroke(4.dp.toPx(), cap = StrokeCap.Round))
            drawLine(teal, center, Offset(size.width, 0f), 3.dp.toPx(), StrokeCap.Round)
            drawCircle(amber, 4.dp.toPx(), center)
        }
        Text("Arc", Modifier.padding(start = 10.dp), color = ink, fontSize = 27.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.weight(1f))
        Row(Modifier.background(mist, RoundedCornerShape(50)).padding(3.dp)) {
            Angle.entries.forEach { unit ->
                Tile(unit.name, Modifier.size(68.dp, 34.dp).semantics { selected = unit == angle },
                    if (angle == unit) teal else mist, 14, RoundedCornerShape(50)) { onMode(unit) }
            }
        }
        if (!wide) {
            Spacer(Modifier.width(12.dp))
            Tile("History", Modifier.size(96.dp, 40.dp), mist, 15, click = onHistory)
        }
    }
}

@Composable
private fun Readout(state: Session) {
    val error = state.error
    val result = remember(state.text, state.angle, state.answer, state.committed) {
        when {
            state.committed -> display(requireNotNull(state.answer))
            state.text.isBlank() -> "0"
            else -> state.preview()?.let(::display) ?: "—"
        }
    }
    Row(Modifier.fillMaxWidth().height(74.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(when {
            error != null -> "CHECK"
            state.committed -> "RESULT"
            else -> "PREVIEW"
        }, color = teal, fontWeight = FontWeight.Bold, letterSpacing = 1.sp, fontSize = 12.sp)
        Spacer(Modifier.weight(1f))
        SelectionContainerText(error, result)
    }
}

@Composable
private fun SelectionContainerText(error: String?, result: String) {
    androidx.compose.foundation.text.selection.SelectionContainer {
        Text(error ?: result, color = if (error != null) MaterialTheme.colors.error else ink,
            fontSize = when {
                error != null -> 18.sp
                result.length > 13 -> 26.sp
                else -> 40.sp
            }, maxLines = 1, fontWeight = FontWeight.Medium)
    }
}

private val rows = listOf(
    listOf("sin", "cos", "tan", "asin", "acos", "atan"),
    listOf("ln", "log10", "exp", "√x", "x²", "1/x"),
    listOf("π", "e", "x!", "(", ")", "^"),
    listOf("7", "8", "9", "÷", "Del"),
    listOf("4", "5", "6", "×", "AC"),
    listOf("1", "2", "3", "−", "Ans"),
    listOf("0", ".", "+", "=")
)
private val tokens = mapOf(
    "sin" to "sin(", "cos" to "cos(", "tan" to "tan(", "asin" to "asin(",
    "acos" to "acos(", "atan" to "atan(", "ln" to "ln(", "log10" to "log10(",
    "exp" to "exp(", "√x" to "sqrt(", "x²" to "^2", "1/x" to "inv(", "x!" to "!"
)

@Composable
private fun Keypad(press: (String) -> Unit) {
    Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(7.dp)) {
        rows.forEachIndexed { index, row ->
            val science = index < 3
            if (index == 3) Spacer(Modifier.height(1.dp).fillMaxWidth().background(Color(0xffc7d6d2)))
            Row(Modifier.fillMaxWidth().weight(if (science) 0.78f else 1f),
                horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                for (key in row) {
                    val number = key.first().isDigit() && !science || key == "."
                    val color = when {
                        science -> mist
                        number -> Color.White
                        key == "=" -> teal
                        key == "AC" -> amber
                        key == "Del" || key == "Ans" -> Color(0xffeae7dc)
                        else -> Color(0xffbde2db)
                    }
                    val size = if (science) 16 else if (key.length > 1) 18 else 25
                    Tile(key, Modifier.weight(if (key == "0") 2f else 1f).fillMaxHeight(), color, size) {
                        press(key)
                    }
                }
            }
        }
    }
}

@Composable
private fun Tile(
    label: String, modifier: Modifier, fill: Color, size: Int,
    shape: RoundedCornerShape = rounded, click: () -> Unit
) {
    val interaction = remember { MutableInteractionSource() }
    val focused by interaction.collectIsFocusedAsState()
    Button(
        onClick = click, modifier = modifier, shape = shape, elevation = null,
        interactionSource = interaction, contentPadding = PaddingValues(0.dp),
        border = if (focused) BorderStroke(2.dp, if (fill == teal) amber else ink) else null,
        colors = ButtonDefaults.buttonColors(backgroundColor = fill, contentColor = if (fill == teal) Color.White else ink)
    ) { Text(label, fontSize = size.sp, maxLines = 1) }
}

@Composable
private fun Rail(history: List<Record>, recall: (Record) -> Unit, close: (() -> Unit)? = null) {
    Column(Modifier.width(276.dp).fillMaxHeight().background(ink).padding(18.dp)) {
        Row(Modifier.height(44.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("History", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Medium)
            Text(history.size.toString(), Modifier.padding(start = 12.dp), color = amber, fontSize = 17.sp)
            Spacer(Modifier.weight(1f))
            if (close != null) TextButton(onClick = close) { Text("Close", color = Color.White) }
        }
        Spacer(Modifier.height(16.dp))
        if (history.isEmpty()) {
            Text("No results yet", color = Color.White, fontSize = 16.sp)
            Text("Press Enter or = to save a result here.", Modifier.padding(top = 6.dp),
                color = muted, fontSize = 15.sp, lineHeight = 22.sp)
        } else {
            Text("Select a result to recall it", color = muted, fontSize = 14.sp)
            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp), contentPadding = PaddingValues(vertical = 14.dp)) {
                items(history) { record ->
                    Column(Modifier.fillMaxWidth().clip(rounded).background(Color(0xff224748))
                        .clickable { recall(record) }.padding(14.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(record.input, Modifier.weight(1f), color = Color.White,
                                fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            Text(record.angle.name, Modifier.padding(start = 8.dp), color = amber, fontSize = 12.sp)
                        }
                        val value = display(record.result)
                        Text(value, Modifier.padding(top = 6.dp).align(Alignment.End),
                            color = Color.White, fontSize = if (value.length > 16) 16.sp else 19.sp, fontWeight = FontWeight.Medium)
                    }
                }
            }
        }
    }
}
