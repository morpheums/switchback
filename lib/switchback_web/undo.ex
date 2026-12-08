defmodule SwitchbackWeb.Undo do
  @moduledoc "The toast with Undo shared by Goal, Gap analysis and Skill profile: a removal, or a saved row."
  import Phoenix.Component, only: [assign: 2]

  alias Switchback.Learners
  alias Switchback.Paths
  alias SwitchbackWeb.ActionError

  @type action ::
          {:restore_goal, pos_integer(), pos_integer()}
          | {:drop_goal, pos_integer()}
          | {:restore_profile, Switchback.Learners.ProfileSkill.t()}
          | {:revert_profile, Switchback.Learners.ProfileSkill.t()}
          | {:restore_skip_check, Switchback.Learners.SkipCheck.t()}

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
        {:noreply, ActionError.fail(socket, "Could not undo that. Nothing changed.")}
    end
  end

  def undo(socket, _reload), do: {:noreply, socket}

  defp run(scope, {:restore_goal, skill_id, level}),
    do: Learners.add_goal_skill(scope, %{skill_id: skill_id, target_level: level})

  defp run(scope, {:drop_goal, skill_id}), do: Learners.remove_goal_skill(scope, skill_id)
  defp run(scope, {:restore_profile, row}), do: Learners.restore_profile_skill(scope, row)
  defp run(scope, {:revert_profile, row}), do: Learners.revert_profile_skill(scope, row)

  defp run(scope, {:restore_skip_check, row}), do: Paths.restore_skip_check(scope, row)
end
