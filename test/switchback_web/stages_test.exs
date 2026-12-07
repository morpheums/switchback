defmodule SwitchbackWeb.StagesTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.Stages

  describe "marks/2" do
    @none %{profile?: false, path?: false}

    test "the ribbon waits on Gap analysis until it is read, which hands it on to Learning path" do
      assert Stages.marks(@none) == %{done: [], ribbon: :gap}

      facts = %{@none | profile?: true}
      assert Stages.marks(facts, :profile) == %{done: [:profile], ribbon: :gap}
      assert Stages.marks(facts, :gap) == %{done: [:profile], ribbon: :path}
    end

    test "once a path exists the ribbon is on Progress check from every page" do
      facts = %{profile?: true, path?: true}

      for active <- [nil, :profile, :gap, :path, :progress] do
        assert Stages.marks(facts, active) ==
                 %{done: [:profile, :gap, :path], ribbon: :progress}
      end
    end
  end
end
