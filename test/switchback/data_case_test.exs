defmodule Switchback.DataCaseTest do
  use ExUnit.Case, async: true

  test "a database test that asks for async is refused" do
    assert_raise ArgumentError, ~r/async: false/, fn ->
      Switchback.DataCase.setup_sandbox(%{async: true})
    end
  end
end
