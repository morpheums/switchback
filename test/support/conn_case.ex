defmodule SwitchbackWeb.ConnCase do
  @moduledoc "Test case for connection tests; database tests run `async: false` on SQLite."

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint SwitchbackWeb.Endpoint

      use SwitchbackWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import SwitchbackWeb.ConnCase
    end
  end

  setup tags do
    Switchback.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
