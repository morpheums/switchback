# Exit 1 on failure: Nazgul's red-run reads mix's default exit 2 as "nothing ran".
ExUnit.start(exit_status: 1)
Ecto.Adapters.SQL.Sandbox.mode(Switchback.Repo, :manual)
