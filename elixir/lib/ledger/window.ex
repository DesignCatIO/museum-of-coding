defmodule Ledger.Window do
  @moduledoc "Single owner of the wx environment. Native editing stays in wxTextCtrl."
  use GenServer, restart: :temporary
  alias Ledger.{Session, View}

  def start_link(caller), do: GenServer.start_link(__MODULE__, caller, name: __MODULE__)

  @impl true
  def init(caller) do
    Process.flag(:trap_exit, true)
    root = :wx.new()
    view = :wx.batch(fn -> View.new(root) end)
    View.render(view, Session.command(Session, :read))
    :wxFrame.show(view.frame)
    :wxTextCtrl.setFocus(view.input)
    send(caller, {:window_opened, self()})
    {:ok, view}
  end

  @impl true
  def terminate(_, view) do
    :wxFrame.destroy(view.frame)
    :wx.destroy()
  end

  @impl true
  def handle_info({:wx, _, _, :close, _}, view), do: {:stop, :normal, view}

  def handle_info({:enter, text}, view) do
    state = Session.command(Session, {:commit, text})

    if match?({:error, _}, state.status) and current(view) == text do
      :wxTextCtrl.setInsertionPointEnd(view.input)
    end

    View.render(view, state)
    {:noreply, view}
  end

  def handle_info({:wx, _, _, :edit, {:wxCommand, _, chars, _, _}}, view) do
    text = List.to_string(chars)
    if current(view) == text, do: perform({:edit, text}, view)
    {:noreply, view}
  end

  def handle_info({:wx, _, _, action, _}, view) do
    perform(action, view)
    {:noreply, view}
  end

  defp perform(:quit, view), do: :wxFrame.close(view.frame)

  defp perform({:edit, text}, view) do
    state = Session.command(Session, {:edit, text})

    if state.source != text do
      :wxTextCtrl.changeValue(view.input, state.source)
      :wxTextCtrl.setInsertionPointEnd(view.input)
    end

    View.feedback(view, state)
  end

  defp perform({:write, token}, view) do
    refocus(view.input)
    :wxTextCtrl.writeText(view.input, token)
  end

  defp perform(:backspace, view) do
    refocus(view.input)
    {first, last} = :wxTextCtrl.getSelection(view.input)
    from = if first == last, do: max(first - 1, 0), else: first
    :wxTextCtrl.remove(view.input, from, last)
  end

  defp perform(action, view) do
    command =
      case action do
        :commit ->
          {:commit, current(view)}

        {:receipt, index} ->
          receipt = Enum.at(Session.command(Session, :read).receipts, index)
          {:recall, receipt.id}

        other ->
          other
      end

    state = Session.command(Session, command)
    refocus(view.input)

    if state.source != current(view), do: :wxTextCtrl.changeValue(view.input, state.source)
    if match?({:result, _}, state.status), do: :wxTextCtrl.setSelection(view.input, -1, -1)
    if match?({:error, _}, state.status), do: :wxTextCtrl.setInsertionPointEnd(view.input)
    View.render(view, state)
  end

  # GTK selects all text when a keypad button yields focus to the editor.
  defp refocus(input) do
    {first, last} = :wxTextCtrl.getSelection(input)
    :wxTextCtrl.setFocus(input)
    :wxTextCtrl.setSelection(input, first, last)
  end

  defp current(view), do: :wxTextCtrl.getValue(view.input) |> List.to_string()
end
