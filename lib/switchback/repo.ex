defmodule Switchback.Repo do
  use Ecto.Repo,
    otp_app: :switchback,
    adapter: Ecto.Adapters.SQLite3
end
