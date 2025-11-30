defmodule EarthscannerWeb.ReviewControllerTest do
  @moduledoc """
  Tests for ReviewController
  User Story: EXTRA-01 - Rate and Review Completed Trip
  """
  use EarthscannerWeb.ConnCase, async: true

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures
  import Earthscanner.BookingsFixtures

  alias Earthscanner.Trips

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  defp create_past_trip(admin) do
    past_departure = DateTime.utc_now() |> DateTime.add(-7, :day) |> DateTime.truncate(:second)
    past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

    trip_fixture(%{
      departure_time: past_departure,
      arrival_time: past_arrival,
      trip_dates: [Date.utc_today() |> Date.add(-7)],
      admin_id: admin.id
    })
  end

  defp create_future_trip(admin) do
    future_departure = DateTime.utc_now() |> DateTime.add(7, :day) |> DateTime.truncate(:second)
    future_arrival = DateTime.add(future_departure, 2, :hour) |> DateTime.truncate(:second)

    trip_fixture(%{
      departure_time: future_departure,
      arrival_time: future_arrival,
      trip_dates: [Date.utc_today() |> Date.add(7)],
      admin_id: admin.id
    })
  end

  describe "new/2 - EXTRA-01" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})
      past_trip = create_past_trip(admin)

      %{admin: admin, regular_user: regular_user, past_trip: past_trip}
    end

    test "shows review form for past purchased trip", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      # Create booking
      booking_fixture(%{user_id: regular_user.id, trip_id: past_trip.id})

      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{past_trip.id}/reviews/new")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Write Review"
      assert conn.resp_body =~ past_trip.source_city
      assert conn.resp_body =~ past_trip.destination_city
    end

    test "shows edit mode if review already exists", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      # Create booking
      booking_fixture(%{user_id: regular_user.id, trip_id: past_trip.id})

      # Create existing review
      {:ok, _review} =
        Trips.create_review(regular_user, past_trip, %{
          rating: 4,
          review_text: "Good trip overall, really enjoyed it!"
        })

      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{past_trip.id}/reviews/new")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Update Review"
      assert conn.resp_body =~ "Good trip overall, really enjoyed it!"
    end

    test "redirects if user hasn't purchased trip", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{past_trip.id}/reviews/new")

      assert redirected_to(conn) == ~p"/trips/#{past_trip.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "not purchased"
    end

    test "redirects if trip is not in the past", %{
      conn: conn,
      regular_user: regular_user,
      admin: admin
    } do
      future_trip = create_future_trip(admin)
      booking_fixture(%{user_id: regular_user.id, trip_id: future_trip.id})

      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{future_trip.id}/reviews/new")

      assert redirected_to(conn) == ~p"/trips/#{future_trip.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "already departed"
    end

    test "requires authentication", %{conn: conn, past_trip: past_trip} do
      conn = get(conn, ~p"/trips/#{past_trip.id}/reviews/new")

      assert redirected_to(conn) == ~p"/login"
    end

    test "redirects for non-existent trip", %{conn: conn, regular_user: regular_user} do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/99999/reviews/new")

      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Trip not found"
    end
  end

  describe "create/2 - EXTRA-01" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})
      past_trip = create_past_trip(admin)
      booking_fixture(%{user_id: regular_user.id, trip_id: past_trip.id})

      %{admin: admin, regular_user: regular_user, past_trip: past_trip}
    end

    test "creates review with valid data", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{
            rating: 5,
            review_text: "Excellent trip! Very comfortable and on time."
          }
        })

      assert redirected_to(conn) == ~p"/trips/#{past_trip.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Review submitted successfully"

      # Verify review was created
      review = Trips.get_review(regular_user.id, past_trip.id)
      assert review.rating == 5
      assert review.review_text == "Excellent trip! Very comfortable and on time."

      # Verify trip rating was updated
      updated_trip = Trips.get_trip!(past_trip.id)
      assert updated_trip.average_rating == Decimal.new("5.00")
      assert updated_trip.review_count == 1
    end

    test "creates review with only rating (no text)", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{rating: 4}
        })

      assert redirected_to(conn) == ~p"/trips/#{past_trip.id}"

      review = Trips.get_review(regular_user.id, past_trip.id)
      assert review.rating == 4
      assert review.review_text == nil
    end

    test "updates existing review", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      # Create initial review
      {:ok, _review} =
        Trips.create_review(regular_user, past_trip, %{
          rating: 3,
          review_text: "It was okay, nothing special though."
        })

      # Update review
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{
            rating: 5,
            review_text: "Actually, it was great!"
          }
        })

      assert redirected_to(conn) == ~p"/trips/#{past_trip.id}"

      # Verify only one review exists with updated values
      review = Trips.get_review(regular_user.id, past_trip.id)
      assert review.rating == 5
      assert review.review_text == "Actually, it was great!"
    end

    test "rejects invalid rating (out of range)", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{rating: 6}
        })

      assert html_response(conn, 200)
      assert conn.resp_body =~ "must be less than or equal to 5"
    end

    test "rejects review text that's too short", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{
            rating: 5,
            review_text: "Good"
          }
        })

      assert html_response(conn, 200)
      assert conn.resp_body =~ "should be at least 20 character"
    end

    test "rejects review text that's too long", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      long_text = String.duplicate("a", 501)

      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{
            rating: 5,
            review_text: long_text
          }
        })

      assert html_response(conn, 200)
      assert conn.resp_body =~ "should be at most 500 character"
    end

    test "requires rating", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> post(~p"/trips/#{past_trip.id}/reviews", %{
          review: %{review_text: "Great trip"}
        })

      assert html_response(conn, 200)
      assert conn.resp_body =~ "can&#39;t be blank"
    end
  end

  describe "edit/2 - EXTRA-01" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})
      past_trip = create_past_trip(admin)
      booking_fixture(%{user_id: regular_user.id, trip_id: past_trip.id})

      {:ok, review} =
        Trips.create_review(regular_user, past_trip, %{
          rating: 4,
          review_text: "Good trip overall, really enjoyed it!"
        })

      %{regular_user: regular_user, past_trip: past_trip, review: review}
    end

    test "shows edit form for own review", %{
      conn: conn,
      regular_user: regular_user,
      review: review
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/reviews/#{review.id}/edit")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Edit Review"
      assert conn.resp_body =~ "Good trip overall, really enjoyed it!"
    end

    test "redirects when trying to edit someone else's review", %{
      conn: conn,
      review: review
    } do
      other_user = user_fixture(%{username: "other_user", email: "other@example.com"})

      conn = conn |> log_in_user(other_user) |> get(~p"/reviews/#{review.id}/edit")

      assert redirected_to(conn) == ~p"/past-trips"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "only edit your own"
    end

    test "redirects for non-existent review", %{conn: conn, regular_user: regular_user} do
      conn = conn |> log_in_user(regular_user) |> get(~p"/reviews/99999/edit")

      assert redirected_to(conn) == ~p"/past-trips"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "not found"
    end

    test "requires authentication", %{conn: conn, review: review} do
      conn = get(conn, ~p"/reviews/#{review.id}/edit")

      assert redirected_to(conn) == ~p"/login"
    end
  end

  describe "update/2 - EXTRA-01" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})
      past_trip = create_past_trip(admin)
      booking_fixture(%{user_id: regular_user.id, trip_id: past_trip.id})

      {:ok, review} =
        Trips.create_review(regular_user, past_trip, %{
          rating: 4,
          review_text: "Good trip overall, really enjoyed it!"
        })

      %{regular_user: regular_user, past_trip: past_trip, review: review}
    end

    test "updates review with valid data", %{
      conn: conn,
      regular_user: regular_user,
      past_trip: past_trip,
      review: review
    } do
      conn =
        conn
        |> log_in_user(regular_user)
        |> put(~p"/reviews/#{review.id}", %{
          review: %{
            rating: 5,
            review_text: "Actually, it was excellent! Changed my mind."
          }
        })

      assert redirected_to(conn) == ~p"/trips/#{past_trip.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "updated successfully"

      updated_review = Trips.get_review!(review.id)
      assert updated_review.rating == 5
      assert updated_review.review_text == "Actually, it was excellent! Changed my mind."
    end

    test "redirects when trying to update someone else's review", %{
      conn: conn,
      review: review
    } do
      other_user = user_fixture(%{username: "other_user", email: "other@example.com"})

      conn =
        conn
        |> log_in_user(other_user)
        |> put(~p"/reviews/#{review.id}", %{
          review: %{rating: 1, review_text: "Terrible"}
        })

      assert redirected_to(conn) == ~p"/past-trips"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "only edit your own"

      # Verify review wasn't changed
      unchanged_review = Trips.get_review!(review.id)
      assert unchanged_review.rating == 4
    end
  end

  describe "average rating calculation - EXTRA-01" do
    test "calculates correct average rating with multiple reviews" do
      admin = user_fixture(%{role: "admin"})
      past_trip = create_past_trip(admin)

      # Create 3 users with different ratings
      for rating <- [5, 4, 3] do
        user = user_fixture()
        booking_fixture(%{user_id: user.id, trip_id: past_trip.id})

        {:ok, _review} =
          Trips.create_review(user, past_trip, %{
            rating: rating,
            review_text: "Review with rating #{rating}"
          })
      end

      # Check trip has correct average: (5 + 4 + 3) / 3 = 4.00
      updated_trip = Trips.get_trip!(past_trip.id)
      assert updated_trip.average_rating == Decimal.new("4.00")
      assert updated_trip.review_count == 3
    end
  end
end
