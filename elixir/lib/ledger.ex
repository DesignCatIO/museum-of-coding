defmodule Ledger do
  @moduledoc "The window's lifetime determines the lifetime of the supervision tree."

  def run do
    # Avoid formatting GTK's Unicode startup notices as Erlang byte strings.
    :logger.set_primary_config(:level, :warning)

    children = [
      {Ledger.Session, name: Ledger.Session},
      {Ledger.Window, self()}
    ]

    {:ok, supervisor} = Supervisor.start_link(children, strategy: :one_for_all)

    receive do
      {:window_opened, pid} ->
        monitor = Process.monitor(pid)

        receive do
          {:DOWN, ^monitor, :process, ^pid, reason} ->
            Supervisor.stop(supervisor)
            if reason not in [:normal, :noproc], do: exit(reason)
        end
    end
  end
end
