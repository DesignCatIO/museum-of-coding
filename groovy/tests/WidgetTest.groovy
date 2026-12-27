import java.awt.*
import java.awt.event.*
import javax.swing.*
import static java.awt.event.KeyEvent.*

class WidgetTest {
    static void premain(String options) {
        Thread.start {
            try {
                new WidgetTest().run()
            } catch (Throwable problem) {
                problem.printStackTrace()
                System.exit(1)
            }
        }
    }

    JFrame frame
    Map controls = [:]
    Robot robot

    void edt(Closure action) {
        SwingUtilities.invokeAndWait(action)
    }

    void visit(Component child) {
        if (child.name) controls[child.name] = child
        if (child instanceof Container) child.components.each { visit(it) }
    }

    void run() {
        assert System.getenv('WAYLAND_DISPLAY') == null && System.getenv('WAYLAND_SOCKET') == null
        assert System.getenv('DBUS_SESSION_BUS_ADDRESS')
        assert Toolkit.defaultToolkit.class.name.contains('XToolkit')
        for (int i = 0; i < 100 && frame == null; i++) {
            Thread.sleep(100)
            edt { frame = Frame.frames.find { it instanceof JFrame && it.isShowing() } }
        }
        assert frame
        robot = new Robot()
        robot.autoDelay = 40
        robot.waitForIdle()
        edt {
            visit(frame)
            println "Window ${frame.size}, focus ${frame.getFocusOwner()?.name}"
            assert frame.getFocusOwner()?.name == '0'
            assert controls.readout.text == '0'
        }
        exercises()
        key(VK_Q, VK_CONTROL)
        edt { assert !frame.displayable }
        println 'Packaged launcher and close passed'
    }

    void key(int code, int modifier = 0) {
        if (modifier) robot.keyPress(modifier)
        robot.keyPress(code)
        robot.keyRelease(code)
        if (modifier) robot.keyRelease(modifier)
        robot.waitForIdle()
    }

    void click(String id) {
        Point center
        edt {
            Component c = controls[id]
            center = c.locationOnScreen
            center.translate(c.width.intdiv(2), c.height.intdiv(2))
        }
        robot.mouseMove(center.x as int, center.y as int)
        robot.mousePress(InputEvent.BUTTON1_DOWN_MASK)
        robot.mouseRelease(InputEvent.BUTTON1_DOWN_MASK)
        robot.waitForIdle()
    }

    void layoutCheck() {
        edt {
            def buttons = controls.values().findAll { it instanceof AbstractButton && it.text }
            assert buttons.size() == 36
            def bounds = []
            (buttons + [controls.readout, controls.state, controls.notice, controls.count]).each { c ->
                assert c.showing
                def metrics = c.getFontMetrics(c.font)
                assert c.width >= metrics.stringWidth(c.text) + c.insets.left + c.insets.right : c.name
                assert c.height >= metrics.height + c.insets.top + c.insets.bottom : c.name
                assert c.font.canDisplayUpTo(c.text) == -1 : c.text
                Rectangle rect = SwingUtilities.convertRectangle(c.parent, c.bounds, frame.contentPane)
                assert frame.contentPane.visibleRect.contains(rect)
                assert !bounds.any { it.intersects(rect) }
                bounds << rect
            }
            assert buttons.every { it.focusPainted && it.focusable }
            assert controls['='].background != controls['0'].background
            assert controls.receipts.width < controls.readout.width
            assert !controls.receipts.editable
        }
    }

    void exercises() {
        layoutCheck()
        key(VK_1)
        edt { assert controls.readout.text == '1' && frame.getFocusOwner().name == '1' }
        key(VK_0)
        key(VK_EQUALS, VK_SHIFT)
        edt { assert controls.state.text.endsWith('10   +') }
        key(VK_2)
        ['12','14','16'].eachWithIndex { expected, i ->
            key(VK_ENTER)
            edt {
                assert controls.readout.text == expected
                assert controls.receipts.text.count('=') == i + 1
            }
        }
        key(VK_ESCAPE)
        key(VK_7)
        key(VK_ENTER)
        edt { assert controls.readout.text == '7' && controls.receipts.text.count('=') == 3 }
        click('paper')
        edt { assert controls.receipts.text.empty && controls.readout.text == '7' }
        click('/')
        click('0')
        click('=')
        edt { assert controls.notice.text.contains('Division by zero') }
        key(VK_DELETE)
        key(VK_2)
        key(VK_ENTER)
        edt { assert controls.readout.text == '3.5' }
        click('receipts')
        key(VK_3)
        key(VK_6)
        key(VK_BACK_SPACE)
        key(VK_0)
        click('sin')
        edt { assert controls.readout.text == '0.5' }
        click('shift')
        edt { assert controls.sin.text == 'sin⁻¹' && controls.state.text.contains('INV') }
        layoutCheck()
        click('sin')
        edt { assert controls.readout.text == '30' }
        key(VK_F2)
        click('mode')
        edt { assert controls.mode.text == 'RAD' && controls.state.text.contains('RAD') }
        click('pi')
        click('cos')
        edt { assert controls.readout.text == '-1' }
        key(VK_2)
        key(VK_6, VK_SHIFT)
        key(VK_3)
        key(VK_EQUALS)
        edt { assert controls.readout.text == '8' }
        key(VK_1)
        key(VK_7)
        key(VK_0)
        click('fact')
        key(VK_F9)
        edt { assert controls.readout.text.startsWith('-7.25741561531E306') }
        layoutCheck()
        edt { frame.setSize(frame.width + 100, frame.height + 100) }
        robot.waitForIdle()
        layoutCheck()
        edt { frame.size = frame.minimumSize }
        robot.waitForIdle()
        layoutCheck()
        println 'Geometry, labels, focus, click and key dispatch, repeat, recovery and modes passed'
    }
}
