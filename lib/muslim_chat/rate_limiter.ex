defmodule MuslimChat.RateLimiter do
  @moduledoc """
  Rate limiter berbasis ETS (sliding window) untuk membatasi permintaan AI Chat
  dan melindungi kuota API serta endpoint sensitif.
  """

  use GenServer

  @table :muslim_chat_rate_limiter

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Memeriksa dan mencatat pemakaian kuota untuk `key` dalam jendela `window_ms`.
  Mengembalikan `:ok` atau `{:error, :rate_limited, retry_after_seconds}`.
  """
  def check_rate(key, limit \\ 20, window_ms \\ 60_000) do
    if :ets.whereis(@table) == :undefined do
      :ok
    else
      now = System.monotonic_time(:millisecond)
      cutoff = now - window_ms

      timestamps =
        case :ets.lookup(@table, key) do
          [{^key, list}] -> Enum.filter(list, &(&1 > cutoff))
          [] -> []
        end

      if length(timestamps) >= limit do
        oldest = Enum.min(timestamps)
        retry_after = max(1, div(oldest + window_ms - now, 1000))
        {:error, :rate_limited, retry_after}
      else
        :ets.insert(@table, {key, [now | timestamps]})
        :ok
      end
    end
  end

  def reset(key) do
    if :ets.whereis(@table) != :undefined do
      :ets.delete(@table, key)
    end

    :ok
  end

  @impl true
  def init(_opts) do
    :ets.new(@table, [
      :named_table,
      :public,
      :set,
      read_concurrency: true,
      write_concurrency: true
    ])

    schedule_cleanup()
    {:ok, %{}}
  end

  @impl true
  def handle_info(:cleanup, state) do
    now = System.monotonic_time(:millisecond)
    cutoff = now - 300_000

    :ets.tab2list(@table)
    |> Enum.each(fn {key, timestamps} ->
      recent = Enum.filter(timestamps, &(&1 > cutoff))
      if recent == [], do: :ets.delete(@table, key), else: :ets.insert(@table, {key, recent})
    end)

    schedule_cleanup()
    {:noreply, state}
  end

  defp schedule_cleanup do
    Process.send_after(self(), :cleanup, 60_000)
  end
end
