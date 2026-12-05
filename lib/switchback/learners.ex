defmodule Switchback.Learners do
  @moduledoc "Public API for learners and their resume token."

  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Repo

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
end
