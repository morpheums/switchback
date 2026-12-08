defmodule SwitchbackWeb.AgentToken do
  @moduledoc """
  Answers the account menu's click-time requests for the learner's resume token, so no page renders it:
  "agent_token" replies with the `claude mcp add` command and "resume_link" with the resume link.
  """

  use SwitchbackWeb, :verified_routes

  import Phoenix.LiveView, only: [attach_hook: 4]

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias SwitchbackWeb.AgentConnect

  @doc ~s(on_mount hook: replies to "agent_token" and "resume_link" and passes every other event on.)
  def on_mount(:default, _params, _session, socket) do
    {:cont, attach_hook(socket, :agent_token, :handle_event, &handle_event/3)}
  end

  defp handle_event(event, _params, socket) when event in ["agent_token", "resume_link"] do
    reply =
      case socket.assigns[:current_scope] do
        %Scope{} = scope ->
          reply(event, Learners.sign_resume_token(scope, SwitchbackWeb.Endpoint))

        _ ->
          %{}
      end

    {:halt, reply, socket}
  end

  defp handle_event(_event, _params, socket), do: {:cont, socket}

  defp reply("agent_token", token), do: %{command: AgentConnect.command(token)}
  defp reply("resume_link", token), do: %{url: url(~p"/resume?token=#{token}")}
end
