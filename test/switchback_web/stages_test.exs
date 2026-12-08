defmodule SwitchbackWeb.StagesTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.Stages

  describe "marks/2" do
    @none %{profile?: false, goal?: false, path?: false}

    test "without a goal the ribbon is on Goal, from every page" do
      assert Stages.marks(@none) == %{done: [], ribbon: :goal}

      facts = %{@none | profile?: true}

      for active <- [nil, :profile, :goal, :gap, :path, :progress],
          do: assert(Stages.marks(facts, active) == %{done: [:profile], ribbon: :goal})
    end

    test "a set goal is ticked, and the ribbon waits on Gap analysis until it is read, which hands it on to Learning path" do
      facts = %{@none | profile?: true, goal?: true}

      assert Stages.marks(facts, :profile) == %{done: [:profile, :goal], ribbon: :gap}
      assert Stages.marks(facts, :goal) == %{done: [:profile, :goal], ribbon: :gap}
      assert Stages.marks(facts, :gap) == %{done: [:profile, :goal], ribbon: :path}
    end

    test "once a path exists the ribbon is on Progress check from every page" do
      facts = %{profile?: true, goal?: true, path?: true}

      for active <- [nil, :profile, :goal, :gap, :path, :progress] do
        assert Stages.marks(facts, active) ==
                 %{done: [:profile, :goal, :gap, :path], ribbon: :progress}
      end
    end
  end
end
