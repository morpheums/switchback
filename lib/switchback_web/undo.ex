defmodule SwitchbackWeb.Undo do
  @moduledoc "The remove-with-Undo toast shared by Goal, Gap analysis and Skill profile."
  import Phoenix.Component, only: [assign: 2]
  import Phoenix.LiveView, only: [put_flash: 3]

  alias Switchback.Learners

  @type action ::
          {:restore_goal, pos_integer(), pos_integer()}
          | {:drop_goal, pos_integer()}
          | {:restore_profile, Switchback.Learners.ProfileSkill.t()}

  @doc "Puts a toast on the socket that undoes `action` when the learner clicks Undo."
  @spec toast(Phoenix.LiveView.Socket.t(), String.t(), action()) :: Phoenix.LiveView.Socket.t()
  def toast(socket, text, action), do: assign(socket, toast: %{text: text, undo: action})

  @doc "Runs the toast's action, then `reload` on the socket; a failed undo changes nothing and says so."
  @spec undo(Phoenix.LiveView.Socket.t(), (Phoenix.LiveView.Socket.t() ->
                                             Phoenix.LiveView.Socket.t())) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  def undo(%{assigns: %{toast: %{undo: action}}} = socket, reload) do
    case run(socket.assigns.current_scope, action) do
      {:ok, _} ->
        {:noreply, socket |> assign(toast: nil) |> reload.()}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Could not undo that. Nothing changed.")}
    end
  end

  def undo(socket, _reload), do: {:noreply, socket}

  defp run(scope, {:restore_goal, skill_id, level}),
    do: Learners.add_goal_skill(scope, %{skill_id: skill_id, target_level: level})

  defp run(scope, {:drop_goal, skill_id}), do: Learners.remove_goal_skill(scope, skill_id)
  defp run(scope, {:restore_profile, row}), do: Learners.restore_profile_skill(scope, row)
end
