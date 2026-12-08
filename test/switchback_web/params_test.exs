defmodule SwitchbackWeb.ParamsTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.Params

  describe "pin_target/3" do
    @numbers %{7 => 1, 9 => 2}

    test "a click pins the step's number, and a second click on the pinned step unpins it" do
      assert Params.pin_target("9", @numbers, nil) == {:ok, 2}
      assert Params.pin_target("9", @numbers, 7) == {:ok, 2}
      assert Params.pin_target("9", @numbers, 9) == {:ok, nil}
    end

    test "an id that is not a step on the page, or not an id, changes nothing" do
      assert Params.pin_target("8", @numbers, nil) == :error
      assert Params.pin_target("nine", @numbers, nil) == :error
      assert Params.pin_target(nil, @numbers, nil) == :error
    end
  end
end
