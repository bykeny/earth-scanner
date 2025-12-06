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
    plug EarthscannerWeb.Plugs.LoadNotifications
  end

  pipeline :require_admin do
    plug EarthscannerWeb.Plugs.UserAuth, :require_admin
  end

  pipeline :require_authentication do
    plug EarthscannerWeb.Plugs.UserAuth, :require_authentication
  end

  pipeline :require_regular_user do
    plug EarthscannerWeb.Plugs.UserAuth, :require_regular_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/admin", EarthscannerWeb.Admin, as: :admin do
    pipe_through [:browser, :require_authentication, :require_admin]

    get "/trips", TripController, :index
    get "/trips/new", TripController, :new
    post "/trips/create", TripController, :create
    post "/trips/recommendation", TripController, :recommendation
    get "/trips/future", TripController, :future
    get "/trips/past", TripController, :past
    get "/trips/:id", TripController, :show
    get "/trips/:id/edit", TripController, :edit
    patch "/trips/:id", TripController, :update
    delete "/trips/:id", TripController, :delete
  end

  scope "/", EarthscannerWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/profile", ProfileController, :show
    delete "/profile/searches/:id", ProfileController, :clear_search
    delete "/profile/searches", ProfileController, :clear_all_searches
    get "/trips/search", TripController, :search
    get "/trips/:id", TripController, :show
    post "/trips/:id/purchase", TripController, :purchase
    get "/register", RegistrationController, :new
    post "/register", RegistrationController, :create
    get "/login", SessionController, :new
    post "/login", SessionController, :create
    delete "/logout", SessionController, :delete
    get "/search", TripSearchController, :index
    post "/search", TripSearchController, :search
    get "/past-trips", PastTripsController, :index
    get "/upcoming-trips", UpcomingTripsController, :index
    delete "/bookings/:id", UpcomingTripsController, :return_ticket
  end

  scope "/", EarthscannerWeb do
    pipe_through [:browser, :require_authentication]

    # Review routes - EXTRA-01: Rate and Review Completed Trip
    get "/trips/:trip_id/reviews/new", ReviewController, :new
    post "/trips/:trip_id/reviews", ReviewController, :create
    get "/reviews/:id/edit", ReviewController, :edit
    put "/reviews/:id", ReviewController, :update

    get "/settings", SettingsController, :show
    post "/settings/delete", SettingsController, :delete

    live "/profile/edit", ProfileLive, :edit
    live "/notifications", NotificationDropdownLive, :index
  end

  # API routes for notifications
  scope "/api", EarthscannerWeb do
    pipe_through [:browser, :require_authentication]

    post "/notifications/:id/mark-read", NotificationController, :mark_read
    post "/notifications/mark-all-read", NotificationController, :mark_all_read
  end

  scope "/bookings", EarthscannerWeb do
    pipe_through [:browser, :require_authentication, :require_regular_user]

    # get "/", BookingController, :index
    # get "/new/:trip_id", BookingController, :new
    # post "/create", BookingController, :create
  end

  if Application.compile_env(:earthscanner, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: EarthscannerWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
