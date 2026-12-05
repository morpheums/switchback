defmodule Switchback.Clock do
  @moduledoc "Today's date, with a dev-only offset in days so a missed day can be tried out."

  @doc "The UTC date plus `:clock_offset_days` from the app env (default 0)."
  @spec today() :: Date.t()
  def today do
    offset = Application.get_env(:switchback, :clock_offset_days, 0)
    Date.add(Date.utc_today(), offset)
  end
end
