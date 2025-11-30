defmodule EarthscannerWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use EarthscannerWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  attr :current_path, :string, default: ""
  attr :current_user, :any, default: nil

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="navbar px-4 sm:px-6 lg:px-8">
      <div class="flex-1">
        <a href="/" class="flex-1 flex w-fit items-center gap-2">
          <img src={~p"/images/logo.svg"} width="36" />
          <span class="text-sm font-semibold">v{Application.spec(:phoenix, :vsn)}</span>
        </a>
      </div>

      <div class="flex-none">
        <ul class="flex flex-column px-1 space-x-4 items-center">
          <li><a href="https://phoenixframework.org/" class="btn btn-ghost">Website</a></li>

          <li>
            <a href="https://github.com/phoenixframework/phoenix" class="btn btn-ghost">GitHub</a>
          </li>

          <li><.theme_toggle /></li>

          <li>
            <a href="https://hexdocs.pm/phoenix/overview.html" class="btn btn-primary">
              Get Started <span aria-hidden="true">&rarr;</span>
            </a>
          </li>
        </ul>
      </div>
    </header>

    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-2xl space-y-4">{render_slot(@inner_block)}</div>
    </main>
    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} /> <.flash kind={:error} flash={@flash} />
      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides dark vs light theme toggle based on themes defined in app.css.

  See <head> in root.html.heex which applies the theme before page load.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex flex-row items-center border-2 border-base-300 bg-base-300 rounded-full">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 transition-[left]" />
      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
      <button
        class="flex p-2 cursor-pointer w-1/3"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end

  # Navigation bar component
  def navbar(assigns) do
    ~H"""
    <nav class="navbar flex items-center justify-between px-8 py-3 bg-white shadow">
      <!-- Left Section: Logo + Admin Links -->
      <div class="flex items-center space-x-10">
        <% current_path =
          cond do
            Map.has_key?(assigns, :current_path) -> assigns.current_path
            Map.has_key?(assigns, :conn) -> assigns.conn.request_path
            true -> ""
          end %>
        <!-- Regular User Navigation -->
        <!-- Logo -->
        <div class="brand-logo flex items-center space-x-2">
          <span class="text-2xl">🌍</span>
          <span class="text-xl font-semibold text-gray-800">EarthScanner</span>
        </div>

        <%= if @current_user && @current_user.role == "regular" do %>
          <div class="flex items-center space-x-6 ml-6">
            <.link
              navigate={~p"/search"}
              class={[
                "nav-link",
                current_path == "/search" && "active"
              ]}
            >
              Search Trips
            </.link>
            <.link
              navigate={~p"/upcoming-trips"}
              class={[
                "nav-link",
                current_path == "/upcoming-trips" && "active"
              ]}
            >
              Upcoming Trips
            </.link>
            <.link
              navigate={~p"/past-trips"}
              class={[
                "nav-link",
                current_path == "/past-trips" && "active"
              ]}
            >
              Past Trips
            </.link>
          </div>
        <% end %>
        <!-- Admin Navigation (only for admins) -->
        <%= if @current_user && @current_user.role == "admin" do %>
          <div class="flex items-center space-x-6 ml-6">
            <.link
              navigate={~p"/admin/trips"}
              class={"nav-link #{if current_path == "/admin/trips", do: "active"}"}
            >
              My Trips
            </.link>
            <.link
              navigate={~p"/admin/trips/new"}
              class={"nav-link #{if current_path == "/admin/trips/new", do: "active"}"}
            >
              Create Trip
            </.link>
            <.link
              navigate={~p"/admin/trips/future"}
              class={"nav-link #{if current_path == "/admin/trips/future", do: "active"}"}
            >
              Future Trips
            </.link>
            <.link
              navigate={~p"/admin/trips/past"}
              class={"nav-link #{if current_path == "/admin/trips/past", do: "active"}"}
            >
              Past Trips
            </.link>
          </div>
        <% end %>
      </div>
    </nav>
    <!-- Hamburger Menu Button (Mobile Only) -->
    <button class="hamburger" onclick="toggleMobileMenu()" aria-label="Toggle menu">
      <span class="hamburger-line"></span> <span class="hamburger-line"></span>
      <span class="hamburger-line"></span>
    </button>
    <!-- Mobile Navigation Links -->
    <div id="nav-links" class="navbar-links">
      <%= if @current_user && @current_user.role == "regular" do %>
        <div class="mobile-quick-search"><.quick_search /></div>
      <% end %>
      <!-- Right Section: Auth Links -->
      <div class="flex items-center space-x-5">
        <%= if @current_user do %>
          <span class="text-gray-700">Hello, {@current_user.username}!</span>
          <.link navigate={~p"/profile"} class="nav-link">My Account</.link>
          <.link href={~p"/logout"} method="delete" class="logout-btn">Logout</.link>
        <% else %>
          <.link navigate={~p"/login"} class="nav-link">Login</.link>
          <.link navigate={~p"/register"} class="nav-link">Register</.link>
        <% end %>
      </div>

      <style>
        .nav-link {
          font-weight: 600;
          color: #374151;
          text-decoration: none;
          transition: all 0.2s ease;
          border-bottom: none;
          padding-bottom: 0;
        }
        .nav-link:hover {
          color: #2563eb;
        }
        .nav-link.active {
          color: #2563eb;
        }
        .logout-btn {
          background-color: #f87171;
          color: white;
          padding: 0.3rem 0.8rem;
          border-radius: 0.4rem;
          font-weight: 600;
          transition: background-color 0.2s ease;
        }
        .logout-btn:hover {
          background-color: #ef4444;
        }
      </style>
    </div>
    """
  end

  def quick_search(assigns) do
    ~H"""
    <form action="/trips/search" method="get" class="quick-search-form" role="search">
      <input
        type="text"
        name="source"
        placeholder="From"
        aria-label="Departure city"
        required
      />
      <input
        type="text"
        name="destination"
        placeholder="To"
        aria-label="Destination city"
        required
      /> <button type="submit" aria-label="Search trips">🔍</button>
    </form>
    """
  end
end
