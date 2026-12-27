import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue

data class Record(val input: String, val angle: Angle, val result: Double)
private fun atEnd(text: String) = TextFieldValue(text, TextRange(text.length))

data class Session(
    val field: TextFieldValue = TextFieldValue(),
    val angle: Angle = Angle.DEG,
    val answer: Double? = null,
    val committed: Boolean = false,
    val error: String? = null,
    val history: List<Record> = emptyList()
) {
    val text get() = field.text

    fun preview(): Double? = try {
        calculate(text, angle, answer)
    } catch (_: CalculationError) {
        null
    }

    fun commit(): Session {
        if (committed) return this
        return try {
            val record = Record(text, angle, calculate(text, angle, answer))
            copy(history = listOf(record) + history.take(49)).recall(record)
        } catch (failure: CalculationError) {
            copy(error = failure.message)
        }
    }

    fun recall(record: Record) = copy(
        field = atEnd(record.input), answer = record.result, angle = record.angle,
        committed = true, error = null
    )

    fun clear() = copy(field = TextFieldValue(), committed = false, error = null)

    // Preserve Compose's selection, clipboard replacements and IME composition.
    // Only transform an append at the end of a committed expression.
    fun edit(next: TextFieldValue): Session {
        if (text == next.text) return copy(field = next)
        val adjusted = if (committed && field.selection == TextRange(text.length) &&
            next.text.startsWith(text)) {
            val suffix = next.text.drop(text.length)
            when (suffix.first()) {
                in "+-−*/×÷^!" -> atEnd("Ans$suffix")
                ')' -> next
                else -> atEnd(suffix)
            }
        } else next
        if (adjusted.text.length > MAX_INPUT) return copy(error = "Limit of $MAX_INPUT characters")
        return copy(field = adjusted, committed = false, error = null)
    }

    fun insert(token: String): Session {
        val range = field.selection
        val updated = text.replaceRange(range.min, range.max, token)
        return edit(TextFieldValue(updated, TextRange(range.min + token.length)))
    }

    fun backspace(): Session {
        val range = field.selection
        val start = if (range.collapsed) (range.start - 1).coerceAtLeast(0) else range.min
        return edit(TextFieldValue(text.removeRange(start, range.max), TextRange(start)))
    }
}
