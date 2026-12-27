package worksheet

import java.awt.{Color, Font, Insets}
import javax.swing.{JComponent, KeyStroke}
import javax.swing.text.{AbstractDocument, AttributeSet, DocumentFilter}
import scala.swing._
import scala.swing.BorderPanel.Position._
import scala.swing.event.{ButtonClicked, ListSelectionChanged}

object Worksheet extends SimpleSwingApplication {
  override lazy val top = new WorksheetWindow
}

final class WorksheetWindow extends Frame {
  title = "Typed worksheet · Scala"
  override def closeOperation(): Unit = dispose()

  private val ink = new Color(29, 43, 64)
  private val steel = new Color(60, 83, 110)
  private val accent = new Color(162, 35, 50)
  private val paper = new Color(242, 245, 249)
  private def mono(size: Int) = new Font(Font.MONOSPACED, Font.BOLD, size)
  private var sheet = Sheet()
  private var syncing = false
  private var undoCaret = 0

  private val field = new TextField {
    font = mono(26)
    foreground = ink
    peer.setMargin(new Insets(9, 10, 9, 10))
    peer.getAccessibleContext.setAccessibleName("Expression")
    peer.addActionListener(_ => submitEntry())
  }
  private val prompt = new Label("scala>") { font = mono(16); foreground = accent }
  private val feedback = new Label {
    horizontalAlignment = Alignment.Left
    preferredSize = new Dimension(420, 32)
  }
  private val degrees = new RadioButton("DEG") { selected = true }
  private val radians = new RadioButton("RAD")
  private val angleGroup = new ButtonGroup(degrees, radians)

  private def focusEntry(): Unit = field.peer.requestFocusInWindow()

  private def button(label: String, description: String)(run: => Unit): Button = {
    val key = Button(label) { run; focusEntry() }
    key.tooltip = description
    key.peer.setMargin(new Insets(3, 4, 3, 4))
    key.peer.getAccessibleContext.setAccessibleName(description)
    key
  }

  private val undoKey = button("Undo", "Undo edit  (Ctrl+Z)") { undoEdit() }
  private val clearKey = button("Clear", "Clear entry  (Esc)") { clearEntry() }
  private val toolbar = new BorderPanel {
    opaque = false
    layout(new Label("Worksheet") {
      font = font.deriveFont(Font.BOLD, 17f)
      foreground = ink
    }) = West
    layout(new FlowPanel(FlowPanel.Alignment.Right)(
      undoKey, clearKey, Swing.HStrut(12), new Label("Angle"), degrees, radians
    ) { opaque = false }) = East
  }

  private val history = new ListView[Row] {
    selection.intervalMode = ListView.IntervalMode.Single
    fixedCellHeight = 36
    fixedCellWidth = 420
    visibleRowCount = 5
    selectionBackground = new Color(46, 80, 119)
    selectionForeground = Color.WHITE
    peer.getAccessibleContext.setAccessibleName("Evaluated lines")
    renderer = new ListView.Renderer[Row] {
      private val code = new Label { horizontalAlignment = Alignment.Left }
      private val result = new Label { font = mono(14) }
      private val line = new BorderPanel {
        border = Swing.EmptyBorder(3, 9, 3, 9)
        layout(code) = Center
        layout(result) = East
      }
      def componentFor(list: ListView[_ <: Row], selected: Boolean, focused: Boolean,
                       row: Row, i: Int): Component = {
        line.background = if (selected) selectionBackground else if (i % 2 == 1) paper else Color.WHITE
        code.foreground = if (selected) selectionForeground else steel
        result.foreground = if (selected) selectionForeground else ink
        code.text = s"res$i   ${row.mode}    ${row.expression}"
        result.text = "  = " + Engine.display(row.value)
        line
      }
    }
  }

  private def status(): Unit = {
    val revision = sheet.entry.revision
    prompt.text = if (sheet.entry.committed) s"res${sheet.rows.size - 1}" else "scala>"
    feedback.foreground = if (sheet.error.isDefined) accent else steel
    feedback.text = sheet.error.map(_.message).getOrElse {
      if (sheet.entry.committed) s"${sheet.rows.last.mode}    ${sheet.rows.last.expression}"
      else {
        val ans = sheet.argument.map(n => s"Ans = ${Engine.display(n)}").getOrElse("Enter an expression")
        revision.fold(ans)(i => s"Revising res$i    ·    $ans")
      }
    }
    undoKey.enabled = sheet.previous.nonEmpty
  }

  private def refresh(next: Sheet): Unit = {
    syncing = true
    try {
      val added = next.rows.size != sheet.rows.size
      sheet = next
      if (added) {
        history.listData = sheet.rows
        history.ensureIndexIsVisible(sheet.rows.size - 1)
      }
      history.peer.setSelectedIndex(sheet.entry.revision.getOrElse(-1))
      if (sheet.entry.revision.isEmpty) history.peer.clearSelection()
      if (sheet.mode == DEG) degrees.selected = true else radians.selected = true
      field.text = sheet.entry.text
      field.peer.setCaretPosition(field.text.length)
      status()
    } finally syncing = false
  }

  private def undoEdit(): Unit = if (sheet.previous.nonEmpty) {
    refresh(sheet.undo)
    field.peer.setCaretPosition(undoCaret)
  }

  private def clearEntry(): Unit = {
    undoCaret = field.peer.getCaretPosition
    refresh(sheet.clear)
  }

  private def submitEntry(): Unit = refresh(sheet.submit)

  // Use a document filter so a paste or selection replacement is a single undo step.
  field.peer.getDocument.asInstanceOf[AbstractDocument].setDocumentFilter(new DocumentFilter {
    type Bypass = DocumentFilter.FilterBypass
    override def insertString(fb: Bypass, offset: Int, s: String, attrs: AttributeSet): Unit =
      replace(fb, offset, 0, s, attrs)
    override def remove(fb: Bypass, offset: Int, length: Int): Unit =
      replace(fb, offset, length, "", null)
    override def replace(fb: Bypass, offset: Int, length: Int, s: String, attrs: AttributeSet): Unit = {
      val value = Option(s).getOrElse("")
      if (syncing) fb.replace(offset, length, value, attrs)
      else {
        val old = sheet.entry.text
        sheet = sheet.replace(offset, offset + length, value)
        if (sheet.error.isEmpty) {
          undoCaret = field.peer.getCaretPosition
          if (old.patch(offset, value, length) == sheet.entry.text) fb.replace(offset, length, value, attrs)
          else fb.replace(0, old.length, sheet.entry.text, attrs)
        }
        status()
      }
    }
  })

  private def insert(s: String): Unit = field.peer.replaceSelection(s)

  private def applyFunction(fn: String): Unit = {
    val argument = Option(field.selected).orElse {
      if (sheet.entry.committed) Some("Ans")
      else if (field.peer.getCaretPosition == field.text.length && field.text.nonEmpty &&
               "0123456789)!πeEsS".contains(field.text.last)) Some(field.text)
      else None
    }
    argument match {
      case None => insert(fn + "(")
      case Some(x) =>
        if (field.selected == null) field.selectAll()
        insert(s"$fn($x)")
    }
  }

  private val functions = new GridPanel(3, 6) {
    opaque = false
    hGap = 5
    vGap = 5
    preferredSize = new Dimension(460, 112)
    val padKeys = Seq(
      "sin" -> "sin", "cos" -> "cos", "tan" -> "tan",
      "asin" -> "asin", "acos" -> "acos", "atan" -> "atan",
      "x²" -> "sq", "√x" -> "sqrt", "1/x" -> "inv",
      "ln" -> "ln", "log10" -> "log10", "exp" -> "exp",
      "π" -> "π", "e" -> "e", "x!" -> "fact", "(" -> "(", ")" -> ")", "xʸ" -> "^"
    )
    for ((label, token) <- padKeys) {
      val fn = token.length > 1
      val key = button(label, if (fn) s"$token(x)" else token) {
        if (fn) applyFunction(token) else insert(token)
      }
      key.foreground = steel
      key.background = new Color(226, 234, 244)
      key.font = key.font.deriveFont(14f)
      contents += key
    }
  }

  private val keypad = new GridPanel(4, 5) {
    opaque = false
    hGap = 5
    vGap = 5
    preferredSize = new Dimension(460, 180)
    val padKeys = Seq("7", "8", "9", "÷", "Back",
                   "4", "5", "6", "×", "Ans",
                   "1", "2", "3", "−", "E",
                   "0", ".", "±", "+", "=")
    val tips = Map("E" -> "Exponent, e.g. 1E-3", "±" -> "Negate", "=" -> "Evaluate  (Enter)",
      "Back" -> "Backspace", "Ans" -> "Previous answer")
    for (label <- padKeys) {
      val key = button(label, tips.getOrElse(label, label)) {
        label match {
          case "=" => submitEntry()
          case "Back" =>
            if (field.selected != null) insert("")
            else if (field.peer.getCaretPosition > 0) {
              field.peer.getDocument.remove(field.peer.getCaretPosition - 1, 1)
            }
          case "±" => if (field.text.isEmpty) insert("-") else applyFunction("negate")
          case _ => insert(label)
        }
      }
      key.font = key.font.deriveFont(if (label.length == 1) 19f else 15f)
      key.foreground = if (label == "=") Color.WHITE else ink
      key.background = if (label == "=") accent
        else if ("0123456789.".contains(label)) Color.WHITE else new Color(208, 223, 240)
      contents += key
    }
  }

  private def bind(component: JComponent, stroke: String)(run: => Unit): Unit = {
    component.getInputMap(JComponent.WHEN_FOCUSED).put(KeyStroke.getKeyStroke(stroke), stroke)
    component.getActionMap.put(stroke, Action(stroke)(run).peer)
  }
  bind(field.peer, "ESCAPE") { clearEntry() }
  bind(field.peer, "ctrl Z") { undoEdit() }
  bind(field.peer, "F6") {
    if (sheet.rows.nonEmpty) {
      history.peer.requestFocusInWindow()
      history.peer.setSelectedIndex(sheet.rows.size - 1)
      history.ensureIndexIsVisible(sheet.rows.size - 1)
    }
  }
  bind(history.peer, "ENTER") { focusEntry() }

  listenTo(degrees, radians, history.selection)
  reactions += {
    case ButtonClicked(source) if !syncing =>
      sheet = sheet.copy(mode = if (source == degrees) DEG else RAD)
      focusEntry()
    case e: ListSelectionChanged[_] if !syncing && !e.live =>
      val i = history.peer.getSelectedIndex
      if (i >= 0) refresh(sheet.revise(i))
  }

  contents = new BorderPanel {
    background = paper
    border = Swing.EmptyBorder(10, 16, 14, 16)
    layout(new BorderPanel {
      opaque = false
      layout(toolbar) = North
      layout(new BorderPanel {
        opaque = false
        border = Swing.EmptyBorder(8, 0, 0, 0)
        layoutManager.setHgap(10)
        layout(prompt) = West
        layout(field) = Center
        layout(feedback) = South
      }) = Center
      layout(new BorderPanel {
        opaque = false
        layoutManager.setVgap(10)
        layout(functions) = North
        layout(keypad) = Center
        layout(new Label("Evaluated lines     ·     Select a line to revise it") {
          horizontalAlignment = Alignment.Left
          foreground = steel
          border = Swing.EmptyBorder(4, 0, 8, 0)
        }) = South
      }) = South
    }) = North
    layout(new ScrollPane(history)) = Center
  }
  status()
  peer.setMinimumSize(new Dimension(500, 620))
  size = new Dimension(548, 706)
  peer.setLocationRelativeTo(null)
  Swing.onEDT { focusEntry() }
}
