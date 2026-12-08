defmodule SwitchbackWeb.PageContext do
  @moduledoc "The shell context every stage page assigns: the stage marks, the home stack and today's date."

  alias Switchback.{Clock, Learners, Paths}
  alias SwitchbackWeb.Stages

  @doc "Assigns `:marks` for the `active` stage, `:home_stack` and `:today`. Queries, so call it from a LiveView."
  @spec assign(Phoenix.LiveView.Socket.t(), atom() | nil) :: Phoenix.LiveView.Socket.t()
  def assign(socket, active \\ nil) do
    scope = socket.assigns.current_scope
    facts = scope |> Paths.stage_facts() |> Map.put(:goal?, Learners.get_goal(scope) != nil)

    Phoenix.Component.assign(socket,
      marks: Stages.marks(facts, active),
      home_stack: Learners.home_stack(scope),
      today: Clock.today()
    )
  end
end
