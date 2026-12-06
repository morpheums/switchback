defmodule Switchback.LiveUnavailable do
  @moduledoc "Raised by a live test when the service, not the app, stopped it: reported UNAVAILABLE, never PASS."

  defexception [:message]
end
