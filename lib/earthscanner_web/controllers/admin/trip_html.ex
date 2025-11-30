defmodule EarthscannerWeb.Admin.TripHTML do
  use EarthscannerWeb, :html

  alias EarthscannerWeb.ReviewHTML

  embed_templates "trip_html/*"

  # Delegate review display helpers
  defdelegate star_rating(rating), to: ReviewHTML
  defdelegate average_rating_display(rating), to: ReviewHTML

  def format_duration(minutes) when is_integer(minutes) do
    hours = div(minutes, 60)
    mins = rem(minutes, 60)

    cond do
      hours > 0 and mins > 0 -> "#{hours}h #{mins}m"
      hours > 0 -> "#{hours}h"
      true -> "#{mins}m"
    end
  end

  def format_duration(_), do: "N/A"

  @doc """
  Calculates the distribution of ratings from a list of reviews.
  Returns a map with rating values (1-5) as keys and counts as values.
  """
  def rating_distribution(reviews) do
    # Initialize all ratings to 0
    base_distribution = %{1 => 0, 2 => 0, 3 => 0, 4 => 0, 5 => 0}

    # Count reviews for each rating
    distribution =
      Enum.reduce(reviews, base_distribution, fn review, acc ->
        Map.update!(acc, review.rating, &(&1 + 1))
      end)

    distribution
  end

  @doc """
  Calculates the percentage width for a rating bar in the distribution chart.
  Returns 0 if there are no reviews.
  """
  def rating_bar_width(count, total_reviews) do
    if total_reviews > 0 do
      round(count / total_reviews * 100)
    else
      0
    end
  end
end
