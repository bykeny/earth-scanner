defmodule EarthscannerWeb.Components.SearchHistoryComponent do
  @moduledoc """
  Search history component for displaying user's recent searches
  """
  use EarthscannerWeb, :html

  alias Phoenix.LiveView.JS

  @doc """
  Renders a user's search history with clickable items to repeat searches
  """
  attr :searches, :list, required: true, doc: "List of search history entries"
  attr :class, :string, default: ""

  def search_history(assigns) do
    ~H"""
    <div class={["search-history", @class]}>
      <h3 class="text-lg font-semibold text-gray-900 mb-4 flex items-center">
        <.icon name="hero-clock" class="w-5 h-5 mr-2 text-blue-500" /> Recent Searches
      </h3>

      <%= if Enum.empty?(@searches) do %>
        <div class="text-center py-6 text-gray-500">
          <.icon name="hero-magnifying-glass" class="w-8 h-8 mx-auto mb-2 text-gray-300" />
          <p>No recent searches found.</p>

          <p class="text-sm mt-1">Your search history will appear here after you search for trips.</p>
        </div>
      <% else %>
        <div class="space-y-3">
          <div
            :for={search <- @searches}
            class="search-item group p-4 bg-white border border-gray-200 rounded-lg hover:border-blue-300 hover:shadow-md transition-all duration-200 cursor-pointer"
            phx-click={navigate_to_search(search)}
          >
            <!-- Route -->
            <div class="flex items-center justify-between mb-2">
              <div class="flex items-center text-sm font-medium text-gray-900">
                <span class="truncate">{search.source_city}</span>
                <.icon name="hero-arrow-right" class="w-4 h-4 mx-2 text-gray-400 flex-shrink-0" />
                <span class="truncate">{search.destination_city}</span>
              </div>

              <form method="post" action={~p"/profile/searches/#{search.id}"} style="display: inline;">
                <input type="hidden" name="_method" value="delete" />
                <input type="hidden" name="_csrf_token" value={Phoenix.Controller.get_csrf_token()} />
                <button
                  type="submit"
                  onclick="return confirm('Remove this search from history?')"
                  class="opacity-0 group-hover:opacity-100 text-gray-400 hover:text-red-500 transition-all duration-200"
                  title="Remove search"
                >
                  <.icon name="hero-x-mark" class="w-4 h-4" />
                </button>
              </form>
            </div>
            <!-- Search Details -->
            <div class="flex items-center text-xs text-gray-500 space-x-4">
              <div class="flex items-center">
                <.icon name="hero-calendar-days" class="w-3 h-3 mr-1" />
                <time datetime={search.inserted_at}>{format_search_date(search.inserted_at)}</time>
              </div>

              <%= if search.search_date do %>
                <div class="flex items-center">
                  <.icon name="hero-calendar" class="w-3 h-3 mr-1" />
                  <span>Travel: {Date.to_string(search.search_date)}</span>
                </div>
              <% end %>

              <%= if search.transportation_mean do %>
                <div class="flex items-center">
                  <.transportation_icon type={search.transportation_mean} class="w-3 h-3 mr-1" />
                  <span>{String.capitalize(search.transportation_mean)}</span>
                </div>
              <% end %>
            </div>
            <!-- Applied Filters -->
            <%= if has_filters?(search.filters) do %>
              <div class="mt-2 flex flex-wrap gap-1">
                <div
                  :for={{key, value} <- relevant_filters(search.filters)}
                  class="inline-flex items-center px-2 py-1 bg-blue-100 text-blue-800 text-xs rounded-full"
                >
                  <span>{format_filter_label(key)}: {format_filter_value(value)}</span>
                </div>
              </div>
            <% end %>
          </div>
        </div>
        <!-- Clear All Button -->
        <div class="mt-6 text-center">
          <form method="post" action={~p"/profile/searches"} style="display: inline;">
            <input type="hidden" name="_method" value="delete" />
            <input type="hidden" name="_csrf_token" value={Phoenix.Controller.get_csrf_token()} />
            <button
              type="submit"
              onclick="return confirm('Clear all search history? This action cannot be undone.')"
              class="text-sm text-gray-500 hover:text-red-600 transition-colors duration-200"
            >
              <.icon name="hero-trash" class="w-4 h-4 mr-1 inline" /> Clear All History
            </button>
          </form>
        </div>
      <% end %>
    </div>
    """
  end

  # Helper Functions

  defp navigate_to_search(search) do
    base_url =
      "/search?source=#{URI.encode(search.source_city)}&destination=#{URI.encode(search.destination_city)}"

    query_params =
      search.filters
      |> Enum.reject(fn {_k, v} -> v == nil or v == "" end)
      |> Enum.map(fn {k, v} -> "#{k}=#{URI.encode(to_string(v))}" end)
      |> Enum.join("&")

    url = if query_params != "", do: "#{base_url}&#{query_params}", else: base_url

    JS.navigate(url)
  end

  defp format_search_date(datetime) do
    datetime
    |> DateTime.to_date()
    |> Date.to_string()
  end

  defp has_filters?(filters) when is_map(filters) do
    filters
    |> Map.drop(["sort_by", "sort_dir"])
    |> Enum.any?(fn {_k, v} -> v != nil and v != "" end)
  end

  defp has_filters?(_), do: false

  defp relevant_filters(filters) when is_map(filters) do
    filters
    |> Map.drop(["sort_by", "sort_dir"])
    |> Enum.reject(fn {_k, v} -> v == nil or v == "" end)
  end

  defp relevant_filters(_), do: []

  defp format_filter_label(key) do
    case key do
      "transportation_mean" -> "Transport"
      "date" -> "Date"
      "min_price" -> "Min Price"
      "max_price" -> "Max Price"
      _ -> String.capitalize(String.replace(key, "_", " "))
    end
  end

  defp format_filter_value(value) when is_binary(value), do: value
  defp format_filter_value(value), do: to_string(value)

  # Transportation icon component
  defp transportation_icon(assigns) do
    ~H"""
    <span class={@class}>
      <%= case @type do %>
        <% "plane" -> %>
          <.icon name="hero-paper-airplane" class={@class} />
        <% "train" -> %>
          <.icon name="hero-truck" class={@class} />
        <% "bus" -> %>
          <.icon name="hero-truck" class={@class} />
        <% "car" -> %>
          <.icon name="hero-truck" class={@class} />
        <% _ -> %>
          <.icon name="hero-map-pin" class={@class} />
      <% end %>
    </span>
    """
  end
end
