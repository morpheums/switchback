defmodule SwitchbackWeb.Plugs.BearerAuth do
  @moduledoc "Sets the learner's scope from the resume token in the Authorization header, or answers 401."
  @behaviour Plug

  import Plug.Conn

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @impl true
  def init(opts), do: opts

  # The token is read from the header only and is never logged or echoed.
  @impl true
  def call(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, learner} <- Learners.verify_resume_token(SwitchbackWeb.Endpoint, token) do
      assign(conn, :current_scope, Scope.for_learner(learner))
    else
      _ ->
        conn
        |> put_status(:unauthorized)
        |> Phoenix.Controller.put_view(json: SwitchbackWeb.ErrorJSON)
        |> Phoenix.Controller.render(:"401")
        |> halt()
    end
  end
end
