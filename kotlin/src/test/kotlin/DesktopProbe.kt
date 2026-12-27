import androidx.compose.runtime.tooling.ComposeToolingApi
import androidx.compose.ui.awt.ComposeWindow
import androidx.compose.ui.semantics.*
import java.awt.EventQueue
import java.awt.Robot
import java.awt.Window
import java.awt.event.InputEvent
import java.awt.event.KeyEvent.*
import java.awt.event.WindowEvent
import kotlin.concurrent.thread
import kotlin.system.exitProcess

// Loaded only by test-gui.sh. Run actions against the packaged application.
fun premain(options: String?) {
    thread(isDaemon = true) {
        try {
            repeat(100) {
                Thread.sleep(100)
                val window = onUi { Window.getWindows().filterIsInstance<ComposeWindow>().firstOrNull { it.isShowing } }
                if (window != null) {
                    Thread.sleep(850)
                    exercise(window)
                    println("Arc desktop checks passed, dispatching WINDOW_CLOSING")
                    onUi { window.dispatchEvent(WindowEvent(window, WindowEvent.WINDOW_CLOSING)) }
                    return@thread
                }
            }
            error("Arc window did not open")
        } catch (e: Throwable) {
            e.printStackTrace()
            exitProcess(1)
        }
    }
}

private fun <T> onUi(block: () -> T): T {
    val task = java.util.concurrent.FutureTask(block)
    EventQueue.invokeAndWait(task)
    return task.get()
}

private fun SemanticsNode.walk(): List<SemanticsNode> = listOf(this) + children.flatMap { it.walk() }

private val SemanticsNode.labels get() = config.getOrNull(SemanticsProperties.Text)?.map { it.text }.orEmpty()

@OptIn(ComposeToolingApi::class)
private fun exercise(window: ComposeWindow) {
    check(System.getenv("WAYLAND_DISPLAY") == null && System.getenv("WAYLAND_SOCKET") == null)
    check(java.awt.Toolkit.getDefaultToolkit().javaClass.name.endsWith("XToolkit"))
    val robot = Robot().apply { autoDelay = 35 }
    fun nodes() = window.semanticsOwners.flatMap { it.rootSemanticsNode.walk() }
    fun expect(label: String, predicate: (List<SemanticsNode>) -> Boolean) {
        repeat(50) {
            if (onUi { predicate(nodes()) }) return
            Thread.sleep(75)
        }
        error("Expected $label. Found " + onUi { nodes().map { it.labels } })
    }
    fun visible(text: String) = expect(text) { tree -> tree.any { text in it.labels } }
    fun editor(text: String) = expect("focused editor '$text' with caret at end") { tree ->
        tree.any {
            it.config.getOrNull(SemanticsProperties.EditableText)?.text == text &&
                it.config.getOrNull(SemanticsProperties.Focused) == true &&
                it.config.getOrNull(SemanticsProperties.TextSelectionRange)?.start == text.length
        }
    }
    fun angle(mode: String) = expect("angle $mode") { tree ->
        tree.any { mode in it.labels && it.config.getOrNull(SemanticsProperties.Selected) == true }
    }
    fun count(n: Int) = expect("$n history records") { tree ->
        tree.count { it.labels.size == 3 && it.labels[1] in listOf("DEG", "RAD") } == n
    }
    fun click(key: String) {
        val point = onUi {
            val button = nodes().single { key in it.labels && it.config.contains(SemanticsActions.OnClick) }
            val center = button.boundsInWindow.center
            window.locationOnScreen.apply { translate(center.x.toInt(), center.y.toInt()) }
        }
        robot.mouseMove(point.x, point.y)
        robot.mousePress(InputEvent.BUTTON1_DOWN_MASK)
        robot.mouseRelease(InputEvent.BUTTON1_DOWN_MASK)
        Thread.sleep(95)
    }
    fun type(vararg codes: Int) {
        check(onUi { window.isFocused })
        for (code in codes) {
            robot.keyPress(code)
            robot.keyRelease(code)
        }
    }
    fun resize(width: Int, height: Int) {
        onUi { window.setSize(width, height) }
        Thread.sleep(400)
    }
    fun geometry() = onUi {
        val keys = nodes().filter { it.config.contains(SemanticsActions.OnClick) }
        for (name in "sin cos tan asin acos atan x² √x 1/x x! π e ln log10 exp ^ 0 7 Ans Del =".split(' ')) {
            val bounds = keys.single { name in it.labels }.boundsInWindow
            check(bounds.width >= 60 && bounds.height >= 34 && bounds.left >= 0 && bounds.top >= 0 &&
                bounds.right <= window.width && bounds.bottom <= window.height) { "$name has bounds $bounds" }
        }
        println("Verified labels and key geometry at ${window.width} × ${window.height}")
    }

    visible("No results yet")
    angle("DEG")
    editor("")
    geometry()
    type(VK_7)
    robot.keyPress(VK_SHIFT)
    type(VK_8)
    robot.keyRelease(VK_SHIFT)
    type(VK_6)
    editor("7*6")
    visible("42")
    repeat(2) {
        resize(500, 620)
        geometry()
        if (it == 0) click("History") else {
            robot.keyPress(VK_CONTROL)
            type(VK_H)
            robot.keyRelease(VK_CONTROL)
        }
        visible("Close")
        type(VK_9, VK_ENTER)
        visible("No results yet")
        Thread.sleep(450)
        if (it == 0) click("Close") else type(VK_ESCAPE)
        Thread.sleep(450)
        editor("7*6")
        resize(920, 714)
        visible("No results yet")
        count(0)
    }
    type(VK_ENTER)
    visible("RESULT")
    count(1)
    click("RAD")
    angle("RAD")
    click("AC")
    editor("")
    resize(500, 620)
    click("History")
    visible("Close")
    Thread.sleep(450)
    click("7*6")
    editor("7*6")
    angle("DEG")
    type(VK_SLASH, VK_2)
    editor("Ans/2")
    type(VK_ENTER)
    visible("21")
    resize(920, 714)
    count(2)
    println("Verified preview, rail, single commit, recall, mode and continuation")

    click("sin")
    click("3")
    click("0")
    click(")")
    click("=")
    visible("0.5")
    count(3)
    type(VK_1, VK_SLASH, VK_0, VK_ENTER)
    visible("Cannot divide by zero")
    count(3)
    type(VK_BACK_SPACE, VK_4, VK_ENTER)
    visible("0.25")
    count(4)
    type(VK_ESCAPE)
    editor("")
    println("Verified pointer functions, error recovery and Escape")
}
