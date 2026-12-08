defmodule SwitchbackWeb.AgentToken do
  @moduledoc """
  Answers the account menu's "agent_token" event with the `claude mcp add` command carrying the
  learner's resume token, so the token is sent on click and never rendered in the dialog.
  """

  import Phoenix.LiveView, only: [attach_hook: 4]

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias SwitchbackWeb.AgentConnect

  @doc "on_mount hook: replies to \"agent_token\" and passes every other event on."
  def on_mount(:default, _params, _session, socket) do
    {:cont, attach_hook(socket, :agent_token, :handle_event, &handle_event/3)}
  end

  defp handle_event("agent_token", _params, socket) do
    reply =
      case socket.assigns[:current_scope] do
        %Scope{} = scope ->
          token = Learners.sign_resume_token(scope, SwitchbackWeb.Endpoint)
          %{command: AgentConnect.command(token)}

        _ ->
          %{}
      end

    {:halt, reply, socket}
  end

  defp handle_event(_event, _params, socket), do: {:cont, socket}
end
