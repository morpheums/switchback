defmodule Switchback.Clock do
  @moduledoc "Today's date, with a dev-only offset in days so a missed day can be tried out."

  @doc "The UTC date plus the demo offset, which is 0 unless `:demo_clock` is on."
  @spec today() :: Date.t()
  def today, do: Date.add(Date.utc_today(), offset())

  @doc "The UTC time to the second, plus the same demo offset as `today/0`."
  @spec now() :: DateTime.t()
  def now, do: DateTime.add(DateTime.utc_now(:second), offset(), :day)

  @doc "Days the demo clock is ahead; always 0 outside dev and test."
  @spec offset() :: non_neg_integer()
  def offset do
    if enabled?(), do: Application.get_env(:switchback, :clock_offset_days, 0), else: 0
  end

  @doc "Sets the demo offset; refused unless the demo clock is on."
  @spec set_offset(non_neg_integer()) :: :ok | {:error, :disabled}
  def set_offset(days) when is_integer(days) and days >= 0 do
    if enabled?(),
      do: Application.put_env(:switchback, :clock_offset_days, days),
      else: {:error, :disabled}
  end

  @doc "Whether the demo clock is on: dev and test only."
  @spec enabled?() :: boolean()
  def enabled?, do: Application.get_env(:switchback, :demo_clock, false)
end
