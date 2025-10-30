defmodule Earthscanner.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      EarthscannerWeb.Telemetry,
      Earthscanner.Repo,
      {DNSCluster, query: Application.get_env(:earthscanner, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Earthscanner.PubSub},
      # Start a worker by calling: Earthscanner.Worker.start_link(arg)
      # {Earthscanner.Worker, arg},
      # Start to serve requests, typically the last entry
      EarthscannerWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Earthscanner.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    EarthscannerWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
