package worksheet

final case class Row(expression: String, mode: Angle, argument: Option[Double], value: Double)
final case class Entry(text: String = "", revision: Option[Int] = None, committed: Boolean = false)

final case class Sheet(
  rows: Vector[Row] = Vector.empty,
  mode: Angle = DEG,
  entry: Entry = Entry(),
  previous: Option[Entry] = None,
  error: Option[Failure] = None
) {
  def answer: Option[Double] = rows.lastOption.map(_.value)

  // Bind Ans as it was at the time of the original calculation during a revision.
  def argument: Option[Double] = entry.revision match {
    case Some(i) => rows(i).argument
    case None => answer
  }

  def revise(i: Int): Sheet =
    copy(mode = rows(i).mode, entry = Entry(rows(i).expression, Some(i)), previous = None, error = None)

  def clear: Sheet = copy(entry = Entry(), previous = Some(entry), error = None)

  def undo: Sheet = previous.fold(this)(saved => copy(entry = saved, previous = None, error = None))

  def replace(from: Int, until: Int, inserted: String): Sheet = {
    val afterResult = entry.committed && inserted.nonEmpty &&
      until == entry.text.length && (from == until || from == 0)
    val text =
      if (!afterResult) entry.text.patch(from, inserted, until - from)
      else if ("+-−*/×÷^!".contains(inserted.head)) "Ans" + inserted
      else inserted
    if (text.length > Engine.MaxLength)
      copy(error = Some(Syntax(s"Limit expressions to ${Engine.MaxLength} characters")))
    else copy(entry = entry.copy(text = text, committed = false), previous = Some(entry), error = None)
  }

  def submit: Sheet = {
    if (entry.committed) this
    else Engine.evaluate(entry.text, mode, argument) match {
      case Left(problem) => copy(error = Some(problem))
      case Right(n) =>
        val row = Row(entry.text, mode, argument, n)
        copy(rows = rows :+ row, entry = Entry(Engine.display(n), committed = true),
          previous = None, error = None)
    }
  }
}
