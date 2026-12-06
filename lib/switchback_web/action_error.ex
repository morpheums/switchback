defmodule SwitchbackWeb.ActionError do
  @moduledoc "The `action_error` assign: one inline failure per page, cleared when the next event arrives (DESIGN 3.29)."
  import Phoenix.Component, only: [assign: 2]
  import Phoenix.LiveView, only: [attach_hook: 4]

  @spec on_mount(atom(), map(), map(), Phoenix.LiveView.Socket.t()) ::
          {:cont, Phoenix.LiveView.Socket.t()}
  def on_mount(:default, _params, _session, socket) do
    {:cont,
     socket
     |> assign(action_error: nil)
     |> attach_hook(:clear_action_error, :handle_event, fn _event, _params, socket ->
       {:cont, assign(socket, action_error: nil)}
     end)}
  end

  @doc "Sets the failure shown in the card that started the action."
  @spec fail(Phoenix.LiveView.Socket.t(), String.t()) :: Phoenix.LiveView.Socket.t()
  def fail(socket, message), do: assign(socket, action_error: message)
end
