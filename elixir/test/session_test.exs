defmodule Ledger.SessionTest do
  use ExUnit.Case, async: true
  alias Ledger.Session

  setup do
    server = start_supervised!(Session)
    %{send: &Session.command(server, &1)}
  end

  test "ordered receipts survive a failed root and recall", %{send: command} do
    assert %{answer: 4.0} = command.({:commit, "2+2"})
    assert %{answer: 12.0} = command.({:commit, "Ans*3"})
    assert %{answer: 12.0, status: {:error, _}} = command.({:commit, "sqrt(-1)"})

    assert %{
             answer: 4.0,
             status: {:result, 1},
             receipts: [
               %{id: 2, value: 12.0},
               %{id: 1, value: 4.0}
             ]
           } = command.({:recall, 1})

    assert %{answer: 20.0, status: {:result, 3}} = command.({:commit, "×5"})
  end

  test "editing, clearing, mode change and unrounded continuation", %{send: command} do
    command.({:commit, "1/3"})
    assert %{source: "Ans*"} = command.({:edit, "*"})
    assert %{answer: 1.0} = command.({:commit, "Ans*3"})
    assert %{source: "2"} = command.({:edit, "2"})
    assert %{source: "", answer: 1.0} = command.(:clear)
    assert %{answer: -2.0} = command.({:commit, "-2"})
    assert %{mode: :rad} = command.(:toggle)
    assert %{answer: -1.0, receipts: [%{mode: :rad} | _]} = command.({:commit, "cos(pi)"})
  end

  test "bad domains, overflow and zero division preserve Ans and can be corrected", %{
    send: command
  } do
    command.({:commit, "7"})

    for source <- ["ln(-2)", "1e300^2", "4/0", "1+"] do
      assert %{answer: 7.0, source: ^source, status: {:error, _}, next: 2} =
               command.({:commit, source})
    end

    assert %{answer: 3.5, next: 3} = command.({:commit, "Ans/2"})
  end

  test "receipt ids remain unique across eviction", %{send: command} do
    for _ <- 1..20, do: command.({:commit, "Ans+1"})
    state = command.(:read)
    assert length(state.receipts) == Session.capacity()
    assert hd(state.receipts).id == 20
    assert command.({:recall, 1}) == state
  end
end
