package worksheet

import java.awt.{Component, Container, Robot, Toolkit, Window}
import java.awt.event.{InputEvent, WindowEvent}
import java.awt.event.KeyEvent._
import javax.swing._
import scala.swing.Swing

// Loaded only by test-gui.sh so the test exercises the exact packaged entry point.
object SwingChecks {
  def premain(options: String): Unit = {
    val worker = new Thread(() => {
      try runChecks()
      catch {
        case t: Throwable =>
          t.printStackTrace()
          sys.exit(1)
      }
    })
    worker.start()
  }

  private def edt[A](f: => A): A = {
    var result = Option.empty[A]
    Swing.onEDTWait { result = Some(f) }
    result.get
  }

  private def runChecks(): Unit = {
    assert(Toolkit.getDefaultToolkit.getClass.getName == "sun.awt.X11.XToolkit")
    val robot = new Robot
    robot.setAutoDelay(30)
    def await(check: => Boolean): Unit = {
      val deadline = System.nanoTime() + 5000000000L
      while (!edt(check) && System.nanoTime() < deadline) Thread.sleep(30)
      assert(edt(check), "Timed out waiting for Swing")
    }
    await(Window.getWindows.exists(_.isShowing))
    val window = edt(Worksheet.top.peer)
    def tree(c: Component): Seq[Component] = c match {
      case p: Container => c +: p.getComponents.toSeq.flatMap(tree)
      case _ => Seq(c)
    }
    val controls = edt(tree(window))
    val field = controls.collectFirst { case t: JTextField => t }.get
    val buttons = controls.collect { case b: AbstractButton if b.getText != null => b.getText -> b }.toMap
    val history = controls.collectFirst { case l: JList[_] => l }.get
    val labels = controls.collect { case l: JLabel => l }
    def count = history.getModel.getSize

    def tap(key: Int): Unit = {
      robot.keyPress(key)
      robot.keyRelease(key)
      robot.waitForIdle()
    }
    def ctrl(key: Int): Unit = {
      robot.keyPress(VK_CONTROL)
      tap(key)
      robot.keyRelease(VK_CONTROL)
      robot.waitForIdle()
    }
    def click(c: Component, y: Int = -1): Unit = {
      val point = edt {
        val p = c.getLocationOnScreen
        p.translate(c.getWidth / 2, if (y < 0) c.getHeight / 2 else y)
        p
      }
      robot.mouseMove(point.x, point.y)
      robot.mousePress(InputEvent.BUTTON1_DOWN_MASK)
      robot.mouseRelease(InputEvent.BUTTON1_DOWN_MASK)
      robot.waitForIdle()
    }
    def press(key: String): Unit = click(buttons(key))
    def expect(value: String, size: Int): Unit = edt {
      assert(field.getText == value && count == size, s"Got '${field.getText}' and $count rows, expected '$value' and $size")
    }
    def layout(): Unit = edt {
      assert(field.getWidth > 360 && field.getHeight >= 40)
      assert(field.getFont.getSize >= 24 && history.getVisibleRect.height >= 70)
      for (name <- Seq("DEG", "RAD", "sin", "cos", "tan", "asin", "acos", "atan", "x²",
          "√x", "1/x", "ln", "log10", "exp", "π", "e", "x!", "xʸ", "Ans", "=", "Undo", "Clear")) {
        val b = buttons(name)
        assert(b.isShowing && b.getWidth >= b.getPreferredSize.width &&
          b.getHeight >= b.getPreferredSize.height, s"Clipped $name ${b.getSize} / ${b.getPreferredSize}")
        assert(b.getFont.canDisplayUpTo(name) == -1, s"Missing glyph in $name")
      }
      println(s"Layout OK at ${window.getWidth} x ${window.getHeight}")
    }

    await(field.isFocusOwner)
    layout()
    edt(window.setSize(window.getMinimumSize))
    robot.waitForIdle()
    layout()
    assert(edt(buttons("DEG").isSelected))
    tap(VK_9)
    press("xʸ")
    tap(VK_0)
    tap(VK_PERIOD)
    tap(VK_5)
    tap(VK_ENTER)
    expect("3", 1)
    click(history, 16)
    expect("9^0.5", 1)
    tap(VK_ENTER)
    await(field.isFocusOwner)
    tap(VK_HOME)
    tap(VK_DELETE)
    tap(VK_1)
    tap(VK_7)
    ctrl(VK_Z)
    expect("1^0.5", 1)
    tap(VK_6)
    tap(VK_ENTER)
    expect("4", 2)
    assert(edt((0 until count).map(i => history.getModel.getElementAt(i).asInstanceOf[Row].value) == Seq(3, 4)))
    tap(VK_SLASH)
    tap(VK_0)
    tap(VK_ENTER)
    expect("Ans/0", 2)
    assert(edt(labels.exists(_.getText == "Cannot divide by zero")))
    tap(VK_BACK_SPACE)
    tap(VK_2)
    press("=")
    expect("2", 3)
    tap(VK_ESCAPE)
    press("sin")
    press("3")
    press("0")
    press(")")
    tap(VK_ENTER)
    expect("0.5", 4)
    press("RAD")
    tap(VK_ESCAPE)
    press("cos")
    press("π")
    press(")")
    press("=")
    expect("-1", 5)
    tap(VK_F6)
    await(history.isFocusOwner)
    tap(VK_UP)
    expect("sin(30)", 5)
    assert(edt(buttons("DEG").isSelected))
    tap(VK_ENTER)
    ctrl(VK_A)
    tap(VK_8)
    tap(VK_ENTER)
    expect("8", 6)
    edt(window.dispatchEvent(new WindowEvent(window, WindowEvent.WINDOW_CLOSING)))
    await(!window.isDisplayable)
    println("Packaged Swing checks passed")
  }
}
