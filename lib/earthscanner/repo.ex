defmodule Earthscanner.Repo do
  use Ecto.Repo,
    otp_app: :earthscanner,
    adapter: Ecto.Adapters.Postgres
end
