defmodule EarthscannerWeb.ProfileLiveTest do
  use EarthscannerWeb.ConnCase

  import Phoenix.LiveViewTest
  alias Earthscanner.Accounts

  describe "Profile editing (FR-04)" do
    setup %{conn: conn} do
      {:ok, user} =
        Accounts.create_user(%{
          username: "liveuser",
          password: "LivePass123",
          email: "live@example.com",
          phone: "+1234567890",
          name: "John",
          last_name: "Doe",
          birthdate: ~D[1990-05-15],
          nationality: "American",
          address: "123 Main St",
          role: "regular"
        })

      conn = conn |> init_test_session(%{user_id: user.id})

      %{user: user, conn: conn}
    end

    test "renders profile edit form with pre-populated data", %{conn: conn, user: user} do
      {:ok, view, html} = conn |> live(~p"/profile/edit")

      # Check that the form is rendered
      assert has_element?(view, "#profile-form")

      # Check that fields are pre-populated with current data
      assert has_element?(view, "input[name='user[name]'][value='John']")
      assert has_element?(view, "input[name='user[last_name]'][value='Doe']")
      assert has_element?(view, "input[name='user[email]'][value='live@example.com']")
      assert has_element?(view, "input[name='user[phone]'][value='+1234567890']")
      assert has_element?(view, "input[name='user[birthdate]'][value='1990-05-15']")
      assert has_element?(view, "input[name='user[nationality]'][value='American']")
      assert has_element?(view, "input[name='user[address]'][value='123 Main St']")

      # Check that username is displayed as read-only
      assert html =~ "liveuser"
      assert html =~ "Username cannot be changed"
    end

    test "successfully updates user profile", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Submit form with updated data
      view
      |> form("#profile-form", %{
        "user" => %{
          "name" => "Jane",
          "last_name" => "Smith",
          "email" => "jane.smith@example.com",
          "phone" => "+9876543210",
          "birthdate" => "1985-12-20",
          "nationality" => "British",
          "address" => "456 Oak Ave"
        }
      })
      |> render_submit()

      # Should redirect to profile page
      assert_redirect(view, ~p"/profile")

      # Verify user was updated in database
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.name == "Jane"
      assert updated_user.last_name == "Smith"
      assert updated_user.email == "jane.smith@example.com"
      assert updated_user.phone == "+9876543210"
      assert updated_user.birthdate == ~D[1985-12-20]
      assert updated_user.nationality == "British"
      assert updated_user.address == "456 Oak Ave"

      # Username should remain unchanged
      assert updated_user.username == user.username
    end

    test "validates form fields on change", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Change email to invalid format
      html =
        view
        |> form("#profile-form", %{
          "user" => %{
            "email" => "invalid-email"
          }
        })
        |> render_change()

      # Should show validation error
      assert html =~ "must be a valid email"
    end

    test "shows validation errors on submit with invalid data", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Submit form with invalid data
      html =
        view
        |> form("#profile-form", %{
          "user" => %{
            "email" => "",
            "phone" => "invalid"
          }
        })
        |> render_submit()

      # Should not redirect and show errors
      assert html =~ "can&#39;t be blank"
      assert html =~ "must be a valid phone number"
    end

    test "prevents access for unauthenticated users" do
      conn = build_conn()

      # Should get a redirect error when trying to access without authentication
      assert {:error, {:live_redirect, %{to: "/login", flash: flash}}} =
               live(conn, ~p"/profile/edit")

      assert flash["error"] == "You must be logged in to edit your profile"
    end

    test "future birthdate validation", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      future_date = Date.add(Date.utc_today(), 30) |> Date.to_string()

      # Submit form with future birthdate
      html =
        view
        |> form("#profile-form", %{
          "user" => %{
            "birthdate" => future_date
          }
        })
        |> render_submit()

      # Should show validation error
      assert html =~ "cannot be a future date"
    end

    test "duplicate email validation", %{conn: conn, user: user} do
      # Create another user with a different email
      {:ok, _other_user} =
        Accounts.create_user(%{
          username: "otheruser",
          password: "OtherPass123",
          email: "other@example.com",
          phone: "+1111111111"
        })

      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Try to update to existing email
      html =
        view
        |> form("#profile-form", %{
          "user" => %{
            "email" => "other@example.com"
          }
        })
        |> render_submit()

      # Should show validation error
      assert html =~ "email has already been registered"
    end

    test "cancel button navigates to home page", %{conn: conn, user: user} do
      {:ok, view, html} = live(conn, ~p"/profile/edit")

      # Check that cancel link is present
      assert has_element?(view, "a[href='/']", "Cancel")
      assert html =~ "Cancel"
    end
  end
end
