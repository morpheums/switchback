ExUnit.start(exclude: [:e2e, :live], assert_receive_timeout: 1_000)
Ecto.Adapters.SQL.Sandbox.mode(Switchback.Repo, :manual)

if SwitchbackWeb.E2ECase.included?() do
  Mix.Task.run("tailwind", ["switchback"])
  Mix.Task.run("esbuild", ["switchback"])
  SwitchbackWeb.E2ECase.start!()
end

if Switchback.LiveCase.included?(), do: Switchback.LiveCase.start!()
