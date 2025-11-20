defmodule EarthscannerWeb.Components.RecommendationsComponent do
  @moduledoc """
  Component for displaying trip recommendations.
  """

  use EarthscannerWeb, :html
  import EarthscannerWeb.CoreComponents

  attr :trips, :list, required: true, doc: "List of recommended trips"
  attr :current_user, :any, default: nil

  def recommendations(assigns) do
    ~H"""
    <div class="mt-8 border-t pt-8">
      <h3 class="text-xl font-semibold text-gray-900 mb-6">
        <.icon name="hero-lightbulb" class="w-5 h-5 inline mr-2 text-yellow-500" />
        Similar Trips You Might Like
      </h3>
      
      <%= if Enum.empty?(@trips) do %>
        <div class="text-center py-8 text-gray-500">
          <.icon name="hero-magnifying-glass" class="w-12 h-12 mx-auto mb-4 text-gray-300" />
          <p>No similar trips found at the moment.</p>
          
          <p class="text-sm mt-1">Check back later for new recommendations!</p>
        </div>
      <% else %>
        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          <div
            :for={trip <- @trips}
            class="recommendation-card group cursor-pointer bg-white rounded-lg shadow-md hover:shadow-lg transition-all duration-200 overflow-hidden border border-gray-200 hover:border-green-300"
          >
            <.link navigate={~p"/trips/#{trip.id}"} class="block">
              <!-- Trip Image -->
              <div class="aspect-w-16 aspect-h-9 bg-gray-100 overflow-hidden">
                <%= if trip.picture do %>
                  <img
                    src={trip.picture}
                    alt={"#{trip.source_city} to #{trip.destination_city}"}
                    class="w-full h-32 object-cover group-hover:scale-105 transition-transform duration-200"
                  />
                <% else %>
                  <div class="w-full h-32 bg-gradient-to-br from-blue-400 to-green-400 flex items-center justify-center">
                    <.icon name="hero-map-pin" class="w-8 h-8 text-white" />
                  </div>
                <% end %>
                <!-- Transportation Icon Overlay -->
                <div class="absolute top-2 right-2 bg-white bg-opacity-90 rounded-full p-1.5">
                  <.transportation_icon type={trip.transportation_mean} class="w-4 h-4 text-gray-700" />
                </div>
              </div>
              <!-- Trip Details -->
              <div class="p-4">
                <!-- Route -->
                <div class="flex items-center text-sm font-medium text-gray-900 mb-2">
                  <span class="truncate">{trip.source_city}</span>
                  <.icon name="hero-arrow-right" class="w-4 h-4 mx-2 text-gray-400 flex-shrink-0" />
                  <span class="truncate">{trip.destination_city}</span>
                </div>
                <!-- Date and Duration -->
                <div class="flex items-center text-xs text-gray-500 mb-2">
                  <.icon name="hero-calendar-days" class="w-4 h-4 mr-1" />
                  <time datetime={trip.departure_time}>
                    {Calendar.strftime(trip.departure_time, "%b %d, %Y")}
                  </time> <span class="mx-2">•</span> <.icon name="hero-clock" class="w-4 h-4 mr-1" />
                  <span>{format_duration(trip.duration_minutes)}</span>
                </div>
                <!-- Price and CO2 -->
                <div class="flex items-center justify-between">
                  <div class="flex items-center">
                    <span class="text-lg font-bold text-green-600">
                      €{Decimal.to_string(trip.price, :normal)}
                    </span>
                  </div>
                  
                  <div class="flex items-center text-xs text-gray-500">
                    <.pollution_indicator
                      level={pollution_level(trip.co2_pollution)}
                      class="w-3 h-3 mr-1"
                    /> <span>{trip.co2_pollution}g CO₂</span>
                  </div>
                </div>
              </div>
            </.link>
          </div>
        </div>
      <% end %>
    </div>
    """
  end

  defp transportation_icon(%{type: "train"} = assigns) do
    ~H"""
    <.icon name="hero-building-office" class={@class} />
    """
  end

  defp transportation_icon(%{type: "bus"} = assigns) do
    ~H"""
    <.icon name="hero-truck" class={@class} />
    """
  end

  defp transportation_icon(%{type: "plane"} = assigns) do
    ~H"""
    <.icon name="hero-paper-airplane" class={@class} />
    """
  end

  defp transportation_icon(assigns) do
    ~H"""
    <.icon name="hero-map-pin" class={@class} />
    """
  end

  defp pollution_indicator(%{level: "low"} = assigns) do
    ~H"""
    <div class={"#{@class} rounded-full bg-green-500"}></div>
    """
  end

  defp pollution_indicator(%{level: "medium"} = assigns) do
    ~H"""
    <div class={"#{@class} rounded-full bg-yellow-500"}></div>
    """
  end

  defp pollution_indicator(%{level: "high"} = assigns) do
    ~H"""
    <div class={"#{@class} rounded-full bg-red-500"}></div>
    """
  end

  defp pollution_indicator(assigns) do
    ~H"""
    <div class={"#{@class} rounded-full bg-gray-400"}></div>
    """
  end

  defp pollution_level(co2) when co2 <= 100, do: "low"
  defp pollution_level(co2) when co2 <= 300, do: "medium"
  defp pollution_level(_co2), do: "high"

  defp format_duration(minutes) when minutes < 60 do
    "#{minutes}m"
  end

  defp format_duration(minutes) do
    hours = div(minutes, 60)
    remaining_minutes = rem(minutes, 60)

    if remaining_minutes == 0 do
      "#{hours}h"
    else
      "#{hours}h #{remaining_minutes}m"
    end
  end
end
