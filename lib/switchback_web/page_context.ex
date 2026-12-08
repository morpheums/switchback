defmodule SwitchbackWeb.PageContext do
  @moduledoc "The shell context every stage page assigns: the stage marks and today's date."

  alias Switchback.{Clock, Learners, Paths}
  alias SwitchbackWeb.Stages

  @doc "Assigns `:marks` for the `active` stage and `:today`. Queries, so call it from a LiveView."
  @spec assign(Phoenix.LiveView.Socket.t(), atom() | nil) :: Phoenix.LiveView.Socket.t()
  def assign(socket, active \\ nil) do
    scope = socket.assigns.current_scope
    facts = scope |> Paths.stage_facts() |> Map.put(:goal?, Learners.get_goal(scope) != nil)
    Phoenix.Component.assign(socket, marks: Stages.marks(facts, active), today: Clock.today())
  end
end
