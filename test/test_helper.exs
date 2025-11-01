ExUnit.start()
Ecto.Adapters.SQL.Sandbox.mode(Earthscanner.Repo, :manual)

if Code.ensure_loaded?(Hound) do
  Application.ensure_all_started(:hound)
end
