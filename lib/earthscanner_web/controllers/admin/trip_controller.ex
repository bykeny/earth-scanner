defmodule EarthscannerWeb.Admin.TripController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip

  def index(conn, _params) do
    trips = Trips.list_trips()
    render(conn, :index, trips: trips)
  end

  def future(conn, _params) do
    current_user = conn.assigns.current_user
    admin_id = current_user.id
    trips = Trips.list_future_trips_by_admin(admin_id)
    render(conn, :future, trips: trips)
  end

  def show(conn, %{"id" => id}) do
    trip = Trips.get_trip!(id)
    current_user = conn.assigns.current_user

    # SECURITY: Ensure admin can only view their own trips and associated reviews
    # Reviews are only loaded AFTER authorization check passes
    if trip.admin_id == current_user.id do
      # Load reviews for this trip (admin owns trip, so can view its reviews)
      reviews = Trips.list_reviews_for_trip(trip.id)

      render(conn, :show, trip: trip, reviews: reviews)
    else
      # Unauthorized: Do not expose trip details or reviews
      conn
      |> put_flash(:error, "You can only view your own trips.")
      |> redirect(to: ~p"/admin/trips/future")
    end
  end

  def past(conn, _params) do
    admin_id = conn.assigns.current_user.id
    trips = Trips.list_past_trips_by_admin(admin_id)
    render(conn, :past, trips: trips)
  end

  def new(conn, _params) do
    changeset = Trips.change_trip(%Trip{})
    render(conn, :new, changeset: changeset)
  end

  def create(conn, %{"trip" => trip_params}) do
    admin_id = conn.assigns.current_user.id

    # Handle image upload
    trip_params_with_picture = handle_picture_upload(trip_params)

    # Parse trip_dates if it's a comma-separated string
    trip_params_with_dates = parse_trip_dates(trip_params_with_picture)

    # Add admin_id
    final_params = Map.put(trip_params_with_dates, "admin_id", admin_id)

    case Trips.create_trip(final_params) do
      {:ok, _trip} ->
        conn
        |> put_flash(:info, "Trip created successfully.")
        |> redirect(to: ~p"/admin/trips")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Failed to create trip. Please check the errors below.")
        |> render(:new, changeset: changeset)
    end
  end

  def edit(conn, %{"id" => id}) do
    trip = Trips.get_trip!(id)

    # Ensure admin can only edit their own trips
    if trip.admin_id == conn.assigns.current_user.id do
      changeset = Trips.change_trip(trip)
      render(conn, :edit, trip: trip, changeset: changeset)
    else
      conn
      |> put_flash(:error, "You can only edit your own trips.")
      |> redirect(to: ~p"/admin/trips/future")
    end
  end

  def update(conn, %{"id" => id, "trip" => trip_params}) do
    trip = Trips.get_trip!(id)

    # Ensure admin can only update their own trips
    if trip.admin_id != conn.assigns.current_user.id do
      conn
      |> put_flash(:error, "You can only update your own trips.")
      |> redirect(to: ~p"/admin/trips/future")
    else
      # Handle image upload (only if a new picture is provided)
      trip_params_with_picture = handle_picture_upload(trip_params)

      # Parse trip_dates if it's a comma-separated string
      trip_params_with_dates = parse_trip_dates(trip_params_with_picture)

      case Trips.update_trip(trip, trip_params_with_dates) do
        {:ok, trip} ->
          conn
          |> put_flash(:info, "Trip updated successfully.")
          |> redirect(to: ~p"/admin/trips/#{trip.id}")

        {:error, %Ecto.Changeset{} = changeset} ->
          conn
          |> put_flash(:error, "Failed to update trip. Please check the errors below.")
          |> render(:edit, trip: trip, changeset: changeset)
      end
    end
  end

  def delete(conn, %{"id" => id}) do
    trip = Trips.get_trip!(id)
    current_user = conn.assigns.current_user

    # Ensure admin can only delete their own trips
    if trip.admin_id != current_user.id do
      conn
      |> put_flash(:error, "You can only delete your own trips.")
      |> redirect(to: ~p"/admin/trips/future")
    else
      case Trips.delete_trip(trip) do
        {:ok, _trip} ->
          conn
          |> put_flash(:info, "Trip deleted successfully.")
          |> redirect(to: ~p"/admin/trips/future")

        {:error, _changeset} ->
          conn
          |> put_flash(:error, "Failed to delete trip.")
          |> redirect(to: ~p"/admin/trips/future")
      end
    end
  end

  def recommendation(conn, %{
        "transportation_mean" => transport,
        "source_city" => source,
        "destination_city" => dest,
        "departure_time" => departure,
        "arrival_time" => arrival
      }) do
    # Calculate duration in minutes
    {:ok, departure_dt, _} = DateTime.from_iso8601(departure <> ":00Z")
    {:ok, arrival_dt, _} = DateTime.from_iso8601(arrival <> ":00Z")
    duration_minutes = DateTime.diff(arrival_dt, departure_dt, :minute)

    trip_attrs = %{
      transportation_mean: transport,
      source_city: source,
      destination_city: dest,
      duration_minutes: duration_minutes
    }

    result = Trips.calculate_recommended_price(trip_attrs)

    json(conn, result)
  end

  defp handle_picture_upload(%{"picture" => %Plug.Upload{} = upload} = params) do
    # Create uploads directory if it doesn't exist
    upload_dir = Path.join(["priv", "static", "uploads", "trips"])
    File.mkdir_p!(upload_dir)

    # Generate unique filename
    extension = Path.extname(upload.filename)
    filename = "#{System.unique_integer([:positive])}#{extension}"
    destination = Path.join([upload_dir, filename])

    # Copy file
    File.cp!(upload.path, destination)

    # Store relative path
    Map.put(params, "picture", "/uploads/trips/#{filename}")
  end

  defp handle_picture_upload(params), do: params

  defp parse_trip_dates(%{"trip_dates" => dates_string} = params) when is_binary(dates_string) do
    dates =
      dates_string
      |> String.split(",")
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.map(&parse_date/1)
      |> Enum.reject(&is_nil/1)

    Map.put(params, "trip_dates", dates)
  end

  defp parse_trip_dates(params), do: params

  defp parse_date(date_string) do
    case Date.from_iso8601(date_string) do
      {:ok, date} -> date
      {:error, _} -> nil
    end
  end
end
