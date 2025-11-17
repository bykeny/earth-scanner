defmodule EarthscannerWeb.TripComponents do
  use EarthscannerWeb, :html

  def trip_card(assigns) do
    ~H"""
    <.link
      navigate={~p"/trips/#{@trip.id}"}
      class="block hover:bg-slate-700/50 transition-colors rounded-lg"
    >
      <div class="trip-card">
        <%= if @trip.picture do %>
          <img src={@trip.picture} class="w-full h-32 object-cover rounded-lg mb-3" />
        <% end %>

        <div class="flex items-center justify-between mb-2">
          <h4 class="text-lg font-semibold text-white">
            {@trip.source_city} → {@trip.destination_city}
          </h4>
          <span class="text-sm font-medium text-green-400">${@trip.price}</span>
        </div>

        <div class="grid grid-cols-2 gap-2 text-sm text-slate-300">
          <div>
            <span class="font-medium">Transport:</span> {@trip.transportation_mean}
          </div>
          <div>
            <span class="font-medium">CO₂:</span> {@trip.co2_pollution} kg
          </div>
          <div>
            <span class="font-medium">Departure:</span> {format_datetime(@trip.departure_time)}
          </div>
          <div>
            <span class="font-medium">Seats:</span>
            <%= if @trip.available_tickets > 0 do %>
              <span class="text-green-400">{@trip.available_tickets} available</span>
            <% else %>
              <span class="text-red-400">Sold out</span>
            <% end %>
          </div>
        </div>

        <div class="mt-3 text-xs text-slate-400">
          Click to view full details →
        </div>
      </div>
    </.link>
    """
  end

  # Helper function for formatting datetime
  defp format_datetime(%DateTime{} = datetime) do
    datetime
    |> DateTime.shift_zone!("Etc/UTC")
    |> Calendar.strftime("%b %d, %Y at %I:%M %p")
  end

  defp format_datetime(_), do: "N/A"
end
