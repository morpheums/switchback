defmodule Switchback.LiveFormatter do
  @moduledoc """
  ExUnit formatter for the live suite: one PASS, FAIL, UNAVAILABLE or SKIPPED line per test and a
  summary, also written to `_build/live/summary.txt`. A test stopped by
  `Switchback.LiveUnavailable` is UNAVAILABLE; any other failure is FAIL.
  """

  use GenServer

  alias Mix.Tasks.Switchback.Live

  @labels %{pass: "PASS", fail: "FAIL", unavailable: "UNAVAILABLE", skipped: "SKIPPED"}

  @impl GenServer
  def init(_opts), do: {:ok, []}

  @impl GenServer
  def handle_cast({:test_finished, %ExUnit.Test{} = test}, lines) do
    case classify(test) do
      :excluded ->
        {:noreply, lines}

      verdict ->
        line = line(verdict, test)
        IO.puts(line)
        {:noreply, [{verdict, line} | lines]}
    end
  end

  def handle_cast({:suite_finished, _times}, lines) do
    lines = Enum.reverse(lines)
    summary = summary(Enum.map(lines, &elem(&1, 0)))
    IO.puts("\n" <> summary)
    text = Enum.map_join(lines, "\n", &elem(&1, 1)) <> "\n\n" <> summary <> "\n"
    File.mkdir_p!(Live.artifacts_dir())
    File.write!(Path.join(Live.artifacts_dir(), "summary.txt"), text)
    {:noreply, lines}
  end

  def handle_cast(_event, lines), do: {:noreply, lines}

  @doc "The verdict for a finished test."
  @spec classify(ExUnit.Test.t()) :: :pass | :fail | :unavailable | :skipped | :excluded
  def classify(%ExUnit.Test{state: nil}), do: :pass
  def classify(%ExUnit.Test{state: {:skipped, _}}), do: :skipped
  def classify(%ExUnit.Test{state: {:excluded, _}}), do: :excluded

  def classify(%ExUnit.Test{state: {:failed, failures}}) do
    if Enum.any?(failures, &match?({:error, %Switchback.LiveUnavailable{}, _}, &1)),
      do: :unavailable,
      else: :fail
  end

  def classify(%ExUnit.Test{}), do: :fail

  @doc "The run's summary line."
  @spec summary([atom()]) :: String.t()
  def summary(verdicts) do
    counts = Enum.frequencies(verdicts)

    parts =
      for verdict <- [:pass, :fail, :unavailable, :skipped],
          do: "#{Map.get(counts, verdict, 0)} #{@labels[verdict]}"

    "Live run: " <> Enum.join(parts, ", ")
  end

  defp line(verdict, test) do
    name = test.name |> to_string() |> String.replace_prefix("test ", "")
    label = String.pad_trailing(@labels[verdict], 12)

    case {verdict, test.state} do
      {:skipped, {:skipped, reason}} -> "#{label}#{name} (#{reason})"
      {:unavailable, {:failed, failures}} -> "#{label}#{name} (#{unavailable_reason(failures)})"
      _ -> label <> name
    end
  end

  defp unavailable_reason(failures) do
    Enum.find_value(failures, fn
      {:error, %Switchback.LiveUnavailable{message: message}, _} -> message
      _ -> nil
    end)
  end
end
