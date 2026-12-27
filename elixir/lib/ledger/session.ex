defmodule Ledger.Session do
  @moduledoc "Owns the angle setting, unrounded answer and six numbered receipts."
  use GenServer
  alias Ledger.Math

  @capacity 6
  defstruct mode: :deg, answer: 0.0, receipts: [], next: 1, status: :ready, source: ""

  def capacity, do: @capacity
  def start_link(opts), do: GenServer.start_link(__MODULE__, [], opts)
  def command(server, action), do: GenServer.call(server, action)

  @impl true
  def init([]), do: {:ok, %__MODULE__{}}

  @impl true
  def handle_call(action, _, state) do
    updated = handle(action, state)
    {:reply, updated, updated}
  end

  defp handle(:read, state), do: state
  defp handle(:clear, state), do: %{state | source: "", status: :ready}

  defp handle(:toggle, state) do
    %{state | mode: if(state.mode == :deg, do: :rad, else: :deg)}
  end

  defp handle({:edit, text}, state) do
    %{state | source: continue(text, state), status: :editing}
  end

  defp handle({:commit, text}, state) do
    source = continue(text, state)

    case Math.evaluate(source, state.mode, state.answer) do
      {:ok, value} ->
        receipt = %{id: state.next, value: value, source: source, mode: state.mode}

        %{
          state
          | source: source,
            status: {:result, receipt.id},
            answer: value,
            next: state.next + 1,
            receipts: [receipt | Enum.take(state.receipts, @capacity - 1)]
        }

      {:error, reason} ->
        %{state | source: source, status: {:error, reason}}
    end
  end

  defp handle({:recall, id}, state) do
    case Enum.find(state.receipts, &(&1.id == id)) do
      nil ->
        state

      receipt ->
        %{state | source: "Ans", status: {:result, id}, answer: receipt.value}
    end
  end

  # The editor selects the whole expression on success. Replacing it with
  # an operator starts a new expression using the unrounded answer.
  defp continue(text, %{status: {:result, _}, source: old}) when text != old do
    if String.starts_with?(text, ~w(+ - − * × / ÷ ^ !)), do: "Ans" <> text, else: text
  end

  defp continue(text, _), do: text
end
