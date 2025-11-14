ExUnit.start()
Ecto.Adapters.SQL.Sandbox.mode(Earthscanner.Repo, :manual)

# Start Hound
{:ok, _} = Application.ensure_all_started(:hound)
