import desk.{
  Append, Backspace, Clear, Commit, Edit, Estimate, Invalid, Pending, Preview,
  Saved, SelectResult, SetAngle, initial, update,
}
import engine.{Radians}
import gleam/list
import gleam/string

pub fn history_test() {
  let first = initial() |> update(Edit("2+2")) |> update(Commit)
  assert first.ans == 4.0
  let next = first |> update(Append("^")) |> update(Append("3"))
  assert next.input == "Ans^3"
  let second = update(next, Commit)
  assert second.ans == 64.0
  assert update(second, Edit("7")).input == "7"
  assert update(second, Edit("*3")).input == "Ans*3"
  let recalled = update(second, SelectResult(1))
  assert recalled.ans == 4.0
  assert recalled.history == second.history
  assert recalled.reading == Saved
}

pub fn preview_test() {
  let partial = initial() |> update(Edit("7/0"))
  let corrected = partial |> update(Backspace) |> update(Append("2"))
  assert corrected.reading == Pending
  assert update(corrected, Preview(partial.revision)) == corrected
  let visible = update(corrected, Preview(corrected.revision))
  assert visible.reading == Estimate(3.5)
  assert update(visible, Preview(partial.revision)) == visible
  let changed = update(visible, SetAngle(Radians))
  assert update(changed, Preview(visible.revision)) == changed
  let saved = update(changed, Commit)
  assert update(saved, Preview(changed.revision)) == saved
  assert update(saved, Clear).ans == 3.5
}

pub fn recover_test() {
  let saved = initial() |> update(Edit("1/3")) |> update(Commit)
  list.each(["ln(-1)", "1/0", "10^500", string.repeat("2", 257)], fn(bad) {
    let failed = saved |> update(Edit(bad)) |> update(Commit)
    let assert Invalid(_) = failed.reading
    assert failed.history == saved.history
    assert failed.ans == saved.ans
    let fixed = failed |> update(Edit("Ans*3")) |> update(Commit)
    assert fixed.ans == 1.0
  })
}
