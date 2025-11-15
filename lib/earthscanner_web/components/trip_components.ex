defmodule EarthscannerWeb.TripComponents do
  use Phoenix.Component

  def trip_card(assigns) do
    ~H"""
    <div class="trip-card">
      <img src={@trip.picture} />

      <h4>{@trip.source_city} → {@trip.destination_city}</h4>

      <p>{@trip.transportation_mean}</p>
      <p>Departure: {@trip.departure_time}</p>
      <p>Arrival: {@trip.arrival_time}</p>
      <p>Price: {@trip.price} €</p>
      <p>CO₂: {@trip.co2_pollution} kg</p>
      <p>Available seats: {@trip.available_tickets}</p>
    </div>
    """
  end
end
