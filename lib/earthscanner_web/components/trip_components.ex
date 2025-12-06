defmodule EarthscannerWeb.TripComponents do
  use EarthscannerWeb, :html

  alias Earthscanner.Trips.Trip

  attr :trip, :map, required: true
  attr :current_user, :map, default: nil
  attr :purchased_trip_ids, :list, default: []

  def trip_card(assigns) do
    # Determine if this trip is purchased by the current user
    assigns = assign(assigns, :is_purchased, assigns.trip.id in assigns.purchased_trip_ids)
    # Determine if this trip is sold out
    assigns = assign(assigns, :is_sold_out, Trip.sold_out?(assigns.trip))

    # Determine card styling based on status
    card_classes =
      cond do
        assigns[:is_purchased] && assigns[:is_sold_out] ->
          # Both purchased and sold out - show purchased state prominently
          "block transition-colors rounded-lg bg-white hover:shadow-lg"

        assigns[:is_purchased] ->
          # Purchased - green accent
          "block transition-colors rounded-lg bg-white hover:shadow-lg"

        assigns[:is_sold_out] ->
          # Sold out - muted styling
          "block transition-colors rounded-lg bg-white opacity-80 hover:shadow-md"

        true ->
          # Default styling
          "block transition-colors rounded-lg bg-white hover:shadow-md"
      end

    assigns = assign(assigns, :card_classes, card_classes)

    ~H"""
    <.link navigate={~p"/trips/#{@trip.id}"} class={@card_classes}>
      <div class="trip-card relative">
        <%= if @trip.picture do %>
          <div class="relative">
            <img src={@trip.picture} class="w-full h-32 object-cover rounded-lg mb-3" />
            <%!-- Status badges positioned over the image --%>
            <div class="absolute top-2 right-2 flex flex-col gap-1.5 items-end">
              <%= if @is_purchased do %>
                <.trip_status_badge status={:booked} />
              <% end %>

              <%= if @is_sold_out do %>
                <.trip_status_badge status={:sold_out} />
              <% end %>
            </div>
          </div>
        <% else %>
          <%!-- If no image, position badges at top-right of card --%>
          <%= if @is_purchased or @is_sold_out do %>
            <div class="flex justify-end mb-2 gap-1.5">
              <%= if @is_purchased do %>
                <.trip_status_badge status={:booked} />
              <% end %>

              <%= if @is_sold_out do %>
                <.trip_status_badge status={:sold_out} />
              <% end %>
            </div>
          <% end %>
        <% end %>

        <div class="flex items-center justify-between mb-2">
          <h4 class="text-lg font-semibold text-slate-900">
            {@trip.source_city} → {@trip.destination_city}
          </h4>
        </div>

        <div class="mb-3 flex items-center justify-between gap-3">
          <%= if @trip.average_rating do %>
            <div class="inline-flex items-center gap-2 rounded-full bg-amber-100 px-3 py-1 text-sm text-amber-800">
              <.icon name="hero-star" class="h-4 w-4" />
              <span>{Decimal.round(@trip.average_rating, 1) |> Decimal.to_string(:normal)}</span>
              <%= if @trip.review_count && @trip.review_count > 0 do %>
                <span class="text-xs text-amber-700">({@trip.review_count} reviews)</span>
              <% end %>
            </div>
          <% else %>
            <div class="text-xs text-slate-500">No ratings yet</div>
          <% end %>

          <span class="text-base font-semibold text-emerald-600 whitespace-nowrap">
            €{Decimal.to_string(@trip.price, :normal)}
          </span>
        </div>

        <div class="grid grid-cols-2 gap-2 text-sm text-slate-600">
          <div><span class="font-medium">Transport:</span> {@trip.transportation_mean}</div>

          <div><span class="font-medium">CO₂:</span> {@trip.co2_pollution} kg</div>

          <div>
            <span class="font-medium">Departure:</span> {format_datetime(@trip.departure_time)}
          </div>

          <div>
            <span class="font-medium">Seats:</span>
            <%= if @trip.available_tickets > 0 do %>
              <span
                class="text-green-400"
                role="status"
                aria-label="{@trip.available_tickets} tickets available"
              >
                {@trip.available_tickets} available
              </span>
            <% else %>
              <span class="text-red-400" role="status" aria-label="This trip is sold out">
                Sold out
              </span>
            <% end %>
          </div>
        </div>

        <div class="mt-3 text-xs text-slate-400">Click to view full details →</div>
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
