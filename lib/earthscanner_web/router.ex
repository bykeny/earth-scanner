defmodule EarthscannerWeb.Router do
  use EarthscannerWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {EarthscannerWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug EarthscannerWeb.Plugs.UserAuth
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # ✅ Admin routes should be outside of the pipeline blocks
  scope "/admin", EarthscannerWeb.Admin, as: :admin do
    pipe_through :browser

    get "/trips", TripController, :index
    get "/trips/new", TripController, :new
    get "/trips/future", TripController, :future
    get "/trips/past", TripController, :past
  end

  # ✅ Public routes
  scope "/", EarthscannerWeb do
    pipe_through :browser

    get "/", PageController, :home

    get "/register", RegistrationController, :new
    post "/register", RegistrationController, :create

    get "/login", SessionController, :new
    post "/login", SessionController, :create

    delete "/logout", SessionController, :delete
  end

  # ✅ Dev-only routes
  if Application.compile_env(:earthscanner, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: EarthscannerWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
