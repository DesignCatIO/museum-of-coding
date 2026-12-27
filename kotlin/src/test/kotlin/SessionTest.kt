import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import org.junit.Assert.*
import org.junit.Test

class SessionTest {
    @Test fun previewAndRecall() {
        val draft = Session(angle = Angle.RAD).insert("7*6")
        repeat(20) { assertEquals(42.0, draft.preview()) }
        assertTrue(draft.history.isEmpty())
        val saved = draft.commit()
        assertEquals(1, saved.commit().history.size)
        val other = saved.copy(angle = Angle.DEG).insert("2").commit()
        assertEquals(2.0, other.answer)
        val recalled = other.recall(other.history.last())
        assertEquals(TextRange(3), recalled.field.selection)
        assertEquals(Angle.RAD, recalled.angle)
        assertEquals(2, recalled.history.size)
        assertEquals(21.0, recalled.insert("/").insert("2").commit().answer)
    }

    @Test fun workingPrecision() {
        val third = Session().insert("1/3").commit()
        val next = third.edit(TextFieldValue("1/3*3", TextRange(5)))
        assertEquals("Ans*3", next.text)
        assertEquals(1.0, next.commit().answer)
        assertEquals("3", third.edit(TextFieldValue("1/33", TextRange(4))).text)
    }

    @Test fun failedCommitIsEditable() {
        val initial = Session().insert("9").commit()
        for (bad in listOf("sqrt(-1)", "1/0", "exp(999)", "2+")) {
            val failed = initial.clear().insert(bad).commit()
            assertNotNull(failed.error)
            assertEquals(bad, failed.text)
            assertEquals(initial.history, failed.history)
            assertEquals(9.0, failed.answer)
            assertEquals(3.0, failed.clear().insert("sqrt(Ans)").commit().answer)
        }
        val corrected = initial.clear().insert("1/0").commit().backspace().insert("4")
        assertNull(corrected.error)
        assertEquals(0.25, corrected.commit().answer)
    }

    @Test fun selectionAndLimits() {
        val selected = Session().edit(TextFieldValue("125", TextRange(2, 1)))
        assertEquals("135", selected.insert("3").text)
        assertEquals("15", selected.backspace().text)
        assertNotNull(selected.insert("3".repeat(MAX_INPUT)).error)
        var state = Session()
        repeat(60) { state = state.insert(it.toString()).commit() }
        assertEquals(50, state.history.size)
        assertEquals("59", state.history.first().input)
    }
}
