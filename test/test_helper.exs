ExUnit.start()
Ecto.Adapters.SQL.Sandbox.mode(Earthscanner.Repo, :manual)
{:ok, _} = Application.ensure_all_started(:hound)
