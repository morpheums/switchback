defmodule SwitchbackWeb.PageContextTest do
  use Switchback.DataCase, async: false

  alias Switchback.{Clock, Learners}
  alias Switchback.Learners.Scope
  alias SwitchbackWeb.PageContext

  defp socket(scope),
    do: %Phoenix.LiveView.Socket{assigns: %{__changed__: %{}, current_scope: scope}}

  test "assigns today's date and the marks for the page the learner is on" do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    on_gap = PageContext.assign(socket(scope), :gap).assigns
    on_profile = PageContext.assign(socket(scope), :profile).assigns

    assert on_gap.today == Clock.today()
    assert on_gap.marks == %{done: [], ribbon: :path}
    assert on_profile.marks == %{done: [], ribbon: :gap}
  end
end
