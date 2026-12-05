defmodule Switchback.Learners do
  @moduledoc "Public API for learners and their resume token."

  import Ecto.Query, only: [from: 2]

  alias Switchback.Learners.{Learner, ProfileSkill, Scope}
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @salt "switchback resume token"
  @max_age 180 * 24 * 60 * 60

  @doc "Creates a learner with the defaults: 20 minutes a day, Monday to Friday."
  def create_learner, do: Repo.insert(Learner.changeset(%Learner{}, %{}))

  @doc "Fetches a learner by id, or nil. Used to build a scope, so it takes no scope."
  def get_learner(id) when is_integer(id), do: Repo.get(Learner, id)
  def get_learner(_), do: nil

  @doc "Records a visit at `at`, which defaults to now."
  def touch_last_seen(%Scope{learner: %Learner{} = learner}, at \\ DateTime.utc_now()) do
    learner
    |> Learner.changeset(%{last_seen_at: DateTime.truncate(at, :second)})
    |> Repo.update()
  end

  @doc "Signs a token for the scope's learner. `secret` is an endpoint or secret key base."
  def sign_resume_token(%Scope{learner: %Learner{id: id}}, secret),
    do: Phoenix.Token.sign(secret, @salt, id, max_age: @max_age)

  @doc "Verifies a token and returns the learner it names."
  def verify_resume_token(secret, token) when is_binary(token) do
    with {:ok, id} <- Phoenix.Token.verify(secret, @salt, token, max_age: @max_age),
         %Learner{} = learner <- get_learner(id) do
      {:ok, learner}
    else
      nil -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  def verify_resume_token(_secret, _token), do: {:error, :missing}

  @doc "The scope's profile rows, in skill order."
  def list_profile(%Scope{learner: %Learner{id: id}}) do
    Repo.all(from p in ProfileSkill, where: p.learner_id == ^id, order_by: p.skill_id)
  end

  @doc """
  Inserts or updates the learner's row for `attrs.skill_id`.

  The skill must be in the graph or be this learner's own custom skill.
  """
  def put_profile_skill(%Scope{learner: %Learner{id: id}}, attrs) when is_map(attrs) do
    skill_id = attrs[:skill_id] || attrs["skill_id"]

    if skill_visible?(id, skill_id) do
      row =
        Repo.get_by(ProfileSkill, learner_id: id, skill_id: skill_id) ||
          %ProfileSkill{learner_id: id}

      row
      |> ProfileSkill.changeset(attrs)
      |> Repo.insert_or_update()
    else
      {:error, :unknown_skill}
    end
  end

  @doc "Deletes the learner's row for `skill_id`."
  def remove_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id), do: Repo.delete(row)
  end

  @doc "Marks one row as confirmed by the learner."
  def confirm_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id) do
      row |> Ecto.Changeset.change(confirmed: true) |> Repo.update()
    end
  end

  @doc "Confirms every unconfirmed row and returns how many changed."
  def confirm_all(%Scope{learner: %Learner{id: id}}) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    query = from p in ProfileSkill, where: p.learner_id == ^id and not p.confirmed

    {count, _} = Repo.update_all(query, set: [confirmed: true, updated_at: now])
    count
  end

  defp fetch_profile_skill(%Scope{learner: %Learner{id: id}}, skill_id) do
    case Repo.get_by(ProfileSkill, learner_id: id, skill_id: skill_id) do
      nil -> {:error, :not_found}
      row -> {:ok, row}
    end
  end

  defp skill_visible?(learner_id, skill_id) when is_integer(skill_id) do
    Repo.exists?(
      from s in Skill,
        where: s.id == ^skill_id and (is_nil(s.learner_id) or s.learner_id == ^learner_id)
    )
  end

  defp skill_visible?(_learner_id, _skill_id), do: false
end
