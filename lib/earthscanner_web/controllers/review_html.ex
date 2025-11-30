defmodule EarthscannerWeb.ReviewHTML do
  @moduledoc """
  HTML templates for trip reviews.
  User Story: EXTRA-01 - Rate and Review Completed Trip
  """
  use EarthscannerWeb, :html

  embed_templates "review_html/*"

  @doc """
  Renders star rating as visual stars.
  Used in review forms and displays.
  """
  def star_rating(rating) when is_integer(rating) do
    full_stars = rating
    empty_stars = 5 - rating

    assigns = %{full_stars: full_stars, empty_stars: empty_stars}

    ~H"""
    <div class="flex items-center gap-1">
      <%= for _ <- 1..@full_stars do %>
        <svg
          class="h-5 w-5 text-yellow-400 fill-current"
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 20 20"
        >
          <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
        </svg>
      <% end %>
      <%= for _ <- 1..@empty_stars do %>
        <svg
          class="h-5 w-5 text-gray-300 fill-current"
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 20 20"
        >
          <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
        </svg>
      <% end %>
    </div>
    """
  end

  def star_rating(_), do: nil

  @doc """
  Renders average rating with decimal precision.
  Shows stars and numeric value.
  """
  def average_rating_display(nil), do: "No ratings yet"

  def average_rating_display(rating) when is_struct(rating, Decimal) do
    rating_float = Decimal.to_float(rating)
    full_stars = floor(rating_float)
    has_half = rating_float - full_stars >= 0.5
    empty_stars = 5 - full_stars - if has_half, do: 1, else: 0

    assigns = %{
      full_stars: full_stars,
      has_half: has_half,
      empty_stars: empty_stars,
      rating: rating
    }

    ~H"""
    <div class="flex items-center gap-2">
      <div class="flex items-center gap-1">
        <%= for _ <- 1..@full_stars do %>
          <svg
            class="h-5 w-5 text-yellow-400 fill-current"
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 20 20"
          >
            <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
          </svg>
        <% end %>
        <%= if @has_half do %>
          <svg class="h-5 w-5 text-yellow-400" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20">
            <defs>
              <linearGradient id="half-star">
                <stop offset="50%" stop-color="currentColor" />
                <stop offset="50%" stop-color="#D1D5DB" />
              </linearGradient>
            </defs>
            <path
              fill="url(#half-star)"
              d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z"
            />
          </svg>
        <% end %>
        <%= for _ <- Range.new(1, @empty_stars, 1) do %>
          <svg
            class="h-5 w-5 text-gray-300 fill-current"
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 20 20"
          >
            <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
          </svg>
        <% end %>
      </div>
      <span class="text-sm font-semibold text-gray-700">
        {Decimal.round(@rating, 1)}
      </span>
    </div>
    """
  end

  @doc """
  Renders a single review card with username, rating, timestamp, and review text.
  Reusable component for both user-facing and admin views.
  """
  def review_card(assigns) do
    ~H"""
    <div class="border-t border-gray-200 pt-6 first:border-t-0 first:pt-0">
      <div class="flex items-start justify-between mb-3">
        <div>
          <div class="flex items-center gap-3 mb-2">
            <span class="font-semibold text-gray-900">
              {@review.user.username}
            </span>
            <div class="flex items-center gap-1">
              <!-- Filled stars for the rating -->
              <%= for _ <- 1..@review.rating do %>
                <svg
                  class="h-4 w-4 text-yellow-400 fill-current"
                  xmlns="http://www.w3.org/2000/svg"
                  viewBox="0 0 20 20"
                >
                  <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
                </svg>
              <% end %>
              <!-- Empty stars for remaining -->
              <%= for _ <- Range.new(1, 5 - @review.rating, 1) do %>
                <svg
                  class="h-4 w-4 text-gray-300 fill-current"
                  xmlns="http://www.w3.org/2000/svg"
                  viewBox="0 0 20 20"
                >
                  <path d="M10 15l-5.878 3.09 1.123-6.545L.489 6.91l6.572-.955L10 0l2.939 5.955 6.572.955-4.756 4.635 1.123 6.545z" />
                </svg>
              <% end %>
            </div>
          </div>
          <p class="text-xs text-gray-500">
            {Calendar.strftime(@review.inserted_at, @timestamp_format)}
          </p>
        </div>
      </div>

      <%= if @review.review_text do %>
        <p class="text-gray-700 leading-relaxed">
          {@review.review_text}
        </p>
      <% else %>
        <%= if assigns[:show_empty_text] do %>
          <p class="text-sm text-gray-400 italic">No written review</p>
        <% end %>
      <% end %>
    </div>
    """
  end
end
