defmodule Earthscanner.AccountsTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User
  alias Earthscanner.{Repo, SearchHistory}
  alias Earthscanner.Bookings.Booking
  alias Earthscanner.Trips.{Review, Trip}

  describe "create_user/1" do
    @valid %{
      username: "testuser",
      password: "password123",
      email: "test@example.com",
      phone: "123456789",
      role: "regular"
    }

    test "creates user with valid data" do
      assert {:ok, %User{} = u} = Accounts.create_user(@valid)
      assert u.username == "testuser"
      assert u.password_hash
      assert String.starts_with?(u.password_hash, "$pbkdf2")
    end

    test "returns error with invalid data" do
      assert {:error, cs} = Accounts.create_user(%{})
      assert %{username: ["can't be blank"]} = errors_on(cs)
    end

    test "rejects duplicate username" do
      {:ok, _} = Accounts.create_user(@valid)
      assert {:error, cs} = Accounts.create_user(@valid)
      assert %{username: ["has already been taken"]} = errors_on(cs)
    end

    test "validates email format" do
      bad = Map.put(@valid, :email, "invalid")
      assert {:error, cs} = Accounts.create_user(bad)
      assert %{email: ["must be a valid email"]} = errors_on(cs)
    end
  end

  describe "password hashing" do
    @password_attrs %{
      username: "hashtest",
      password: "password123",
      email: "hash@example.com",
      phone: "123456789",
      role: "regular"
    }

    test "password field is virtual and not persisted" do
      assert {:ok, %User{} = user} = Accounts.create_user(@password_attrs)

      # Reload user from database
      reloaded_user = Accounts.get_user!(user.id)

      # Password should be nil after reload (virtual field)
      assert is_nil(reloaded_user.password)

      # Password hash should still exist
      assert is_binary(reloaded_user.password_hash)
    end

    test "each password gets a unique salt" do
      assert {:ok, user1} = Accounts.create_user(@password_attrs)

      attrs2 = %{
        username: "jane_doe",
        password: "password123",
        email: "jane@example.com",
        phone: "987654321",
        role: "regular"
      }

      assert {:ok, user2} = Accounts.create_user(attrs2)

      # Same password should produce different hashes due to unique salts
      refute user1.password_hash == user2.password_hash
    end

    test "validates minimum password length" do
      attrs = Map.put(@password_attrs, :password, "short")
      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "should be at least 8 character(s)" in errors_on(changeset).password
    end

    test "validates maximum password length" do
      long_password = String.duplicate("a", 129)
      attrs = Map.put(@password_attrs, :password, long_password)
      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "should be at most 128 character(s)" in errors_on(changeset).password
    end

    test "does not hash password if changeset is invalid" do
      invalid_attrs = Map.put(@password_attrs, :username, "")
      assert {:error, changeset} = Accounts.create_user(invalid_attrs)

      # Changeset should not have password_hash in changes
      refute Map.has_key?(changeset.changes, :password_hash)
    end

    test "requires password field" do
      attrs = Map.delete(@password_attrs, :password)
      assert {:error, changeset} = Accounts.create_user(attrs)
      assert "can't be blank" in errors_on(changeset).password
    end
  end

  describe "authenticate_user/2" do
    setup do
      {:ok, user} =
        Accounts.create_user(%{
          username: "auth_user",
          password: "secret123",
          email: "auth@example.com",
          phone: "123456789",
          role: "regular"
        })

      %{user: user}
    end

    test "returns {:ok, user} for valid credentials", %{user: user} do
      assert {:ok, authenticated_user} = Accounts.authenticate_user("auth_user", "secret123")
      assert authenticated_user.id == user.id
      assert authenticated_user.username == user.username
    end

    test "returns {:error, :invalid_credentials} for wrong password", %{user: _user} do
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("auth_user", "wrong_password")
    end

    test "returns {:error, :invalid_credentials} for non-existent user" do
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("nonexistent", "any_password")
    end

    test "returns {:error, :invalid_credentials} for empty username" do
      assert {:error, :invalid_credentials} = Accounts.authenticate_user("", "any_password")
    end

    test "returns {:error, :invalid_credentials} for empty password", %{user: _user} do
      assert {:error, :invalid_credentials} = Accounts.authenticate_user("auth_user", "")
    end

    test "timing attack protection - similar response for both cases" do
      # Both cases should return the same error for timing attack protection
      result1 = Accounts.authenticate_user("auth_user", "wrong")
      result2 = Accounts.authenticate_user("nonexistent", "wrong")

      assert result1 == {:error, :invalid_credentials}
      assert result2 == {:error, :invalid_credentials}
    end
  end

  describe "password security" do
    test "password_hash is excluded from JSON encoding" do
      {:ok, user} =
        Accounts.create_user(%{
          username: "json_test",
          password: "password123",
          email: "json@example.com",
          phone: "123456789",
          role: "regular"
        })

      json = Jason.encode!(user)
      decoded = Jason.decode!(json)

      # password_hash should not be in JSON
      refute Map.has_key?(decoded, "password_hash")
      refute String.contains?(json, "password_hash")

      # password should not be in JSON
      refute Map.has_key?(decoded, "password")

      # Other fields should be present
      assert Map.has_key?(decoded, "username")
      assert Map.has_key?(decoded, "email")
    end

    test "pbkdf2 algorithm is used (hash starts with $pbkdf2-)" do
      {:ok, user} =
        Accounts.create_user(%{
          username: "pbkdf2_test",
          password: "test_password",
          email: "pbkdf2@example.com",
          phone: "123456789",
          role: "regular"
        })

      # PBKDF2 hashes start with $pbkdf2-
      assert String.starts_with?(user.password_hash, "$pbkdf2-")
    end
  end

  describe "get_user_by_username/1" do
    test "returns user when username exists" do
      {:ok, user} =
        Accounts.create_user(%{
          username: "findme",
          password: "password123",
          email: "findme@example.com",
          phone: "123456789",
          role: "regular"
        })

      found_user = Accounts.get_user_by_username("findme")
      assert found_user.id == user.id
      assert found_user.username == "findme"
    end

    test "returns nil when username does not exist" do
      assert is_nil(Accounts.get_user_by_username("nonexistent"))
    end
  end

  # TDD Tests for Registration Feature (FR-01)
  describe "user registration feature (FR-01)" do
    test "successful registration with all fields" do
      attrs = %{
        username: "johndoe",
        password: "SecurePass123",
        name: "John",
        last_name: "Doe",
        email: "john.doe@example.com",
        birthdate: ~D[1990-05-15],
        nationality: "American",
        phone: "+1234567890",
        address: "123 Main St, City, State",
        role: "regular"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.username == "johndoe"
      assert user.name == "John"
      assert user.last_name == "Doe"
      assert user.email == "john.doe@example.com"
      assert user.birthdate == ~D[1990-05-15]
      assert user.nationality == "American"
      assert user.phone == "+1234567890"
      assert user.address == "123 Main St, City, State"
      assert user.role == "regular"
      assert user.password_hash
      refute user.password_hash == "SecurePass123"
    end

    test "successful registration with only required fields" do
      attrs = %{
        username: "janedoe",
        password: "AnotherPass456",
        email: "jane.doe@example.com",
        phone: "+9876543210"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.username == "janedoe"
      assert user.email == "jane.doe@example.com"
      assert user.phone == "+9876543210"
      # Default role should be set
      assert user.role == "regular"
      assert user.password_hash
    end

    test "registration fails with missing username" do
      attrs = %{
        password: "SecurePass123",
        email: "test@example.com",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert %{username: ["can't be blank"]} = errors_on(changeset)
    end

    test "registration fails with missing password" do
      attrs = %{
        username: "testuser",
        email: "test@example.com",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert %{password: ["can't be blank"]} = errors_on(changeset)
    end

    test "registration fails with missing email" do
      attrs = %{
        username: "testuser",
        password: "SecurePass123",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert %{email: ["can't be blank"]} = errors_on(changeset)
    end

    test "registration fails with missing phone" do
      attrs = %{
        username: "testuser",
        password: "SecurePass123",
        email: "test@example.com"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert %{phone: ["can't be blank"]} = errors_on(changeset)
    end

    test "registration fails with invalid email format" do
      attrs = %{
        username: "testuser",
        password: "SecurePass123",
        email: "invalid-email",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert %{email: ["must be a valid email"]} = errors_on(changeset)
    end

    test "registration fails with short username" do
      attrs = %{
        username: "ab",
        password: "SecurePass123",
        email: "test@example.com",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "should be at least 3 character(s)" in errors_on(changeset).username
    end

    test "registration fails with short password" do
      attrs = %{
        username: "testuser",
        password: "short",
        email: "test@example.com",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "should be at least 8 character(s)" in errors_on(changeset).password
    end

    test "registration fails with duplicate username" do
      attrs = %{
        username: "existinguser",
        password: "SecurePass123",
        email: "existing@example.com",
        phone: "+1234567890"
      }

      {:ok, _user} = Accounts.create_user(attrs)

      new_attrs = %{
        username: "existinguser",
        password: "SecurePass123",
        email: "new@example.com",
        phone: "+1234567890"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(new_attrs)
      assert %{username: ["has already been taken"]} = errors_on(changeset)
    end

    test "registration fails with future birthdate" do
      future_date = Date.add(Date.utc_today(), 365)

      attrs = %{
        username: "testuser",
        password: "SecurePass123",
        email: "test@example.com",
        phone: "+1234567890",
        birthdate: future_date
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "cannot be a future date" in errors_on(changeset).birthdate
    end

    test "default role is set to regular" do
      attrs = %{
        username: "regularuser",
        password: "SecurePass123",
        email: "regular@example.com",
        phone: "+1234567890"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.role == "regular"
    end

    test "user can register with admin role" do
      attrs = %{
        username: "adminuser",
        password: "AdminPass123",
        email: "admin@example.com",
        phone: "+1234567890",
        role: "admin"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.role == "admin"
    end

    test "user can explicitly register with regular role" do
      attrs = %{
        username: "explicitregular",
        password: "RegularPass123",
        email: "explicitregular@example.com",
        phone: "+1234567890",
        role: "regular"
      }

      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.role == "regular"
    end

    test "registration fails with invalid role" do
      attrs = %{
        username: "invalidrole",
        password: "InvalidPass123",
        email: "invalidrole@example.com",
        phone: "+1234567890",
        role: "superuser"
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.create_user(attrs)
      assert "must be either regular or admin" in errors_on(changeset).role
    end

    test "registration uses default role when role is empty string" do
      attrs = %{
        username: "emptyrole",
        password: "EmptyPass123",
        email: "emptyrole@example.com",
        phone: "+1234567890",
        role: ""
      }

      # Empty string gets replaced with default "regular" by the database
      assert {:ok, %User{} = user} = Accounts.create_user(attrs)
      assert user.role == "regular"
    end
  end

  # TDD Tests for Login Feature (FR-02)
  describe "user login feature (FR-02)" do
    setup do
      {:ok, user} =
        Accounts.create_user(%{
          username: "testuser",
          password: "SecurePass123",
          email: "testuser@example.com",
          phone: "+1234567890",
          role: "regular"
        })

      %{user: user}
    end

    test "successful login with valid credentials", %{user: user} do
      assert {:ok, authenticated_user} = Accounts.authenticate_user("testuser", "SecurePass123")
      assert authenticated_user.id == user.id
      assert authenticated_user.username == user.username
      assert authenticated_user.email == user.email
    end

    test "login fails with invalid username" do
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("nonexistent", "SecurePass123")
    end

    test "login fails with invalid password", %{user: _user} do
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("testuser", "WrongPassword")
    end

    test "login fails with missing username" do
      assert {:error, :invalid_credentials} = Accounts.authenticate_user("", "SecurePass123")
    end

    test "login fails with missing password", %{user: _user} do
      assert {:error, :invalid_credentials} = Accounts.authenticate_user("testuser", "")
    end

    test "login fails with nil username" do
      assert_raise FunctionClauseError, fn ->
        Accounts.authenticate_user(nil, "SecurePass123")
      end
    end

    test "login fails with nil password", %{user: _user} do
      assert_raise FunctionClauseError, fn ->
        Accounts.authenticate_user("testuser", nil)
      end
    end

    test "case sensitivity for username", %{user: _user} do
      # Username should be case sensitive
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("TESTUSER", "SecurePass123")

      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("TestUser", "SecurePass123")
    end

    test "password is case sensitive", %{user: _user} do
      # Password should be case sensitive
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("testuser", "securepass123")

      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("testuser", "SECUREPASS123")
    end
  end

  # TDD Tests for Logout Feature (FR-03) - Session Management Tests
  describe "user logout feature (FR-03) - session management" do
    setup do
      {:ok, user} =
        Accounts.create_user(%{
          username: "testuser",
          password: "password123",
          email: "testuser@example.com",
          phone: "+1234567890",
          role: "regular"
        })

      %{user: user}
    end

    test "user can authenticate successfully before logout", %{user: user} do
      assert {:ok, authenticated_user} = Accounts.authenticate_user("testuser", "password123")
      assert authenticated_user.id == user.id
      assert authenticated_user.username == "testuser"
    end

    test "user credentials remain valid after simulated logout", %{user: user} do
      # First authentication (simulating login)
      assert {:ok, authenticated_user} = Accounts.authenticate_user("testuser", "password123")
      assert authenticated_user.id == user.id

      # Simulating logout (no server-side action needed for stateless auth)
      # But credentials should still be valid for re-authentication

      # Second authentication (simulating login again after logout)
      assert {:ok, authenticated_user2} = Accounts.authenticate_user("testuser", "password123")
      assert authenticated_user2.id == user.id
      assert authenticated_user2.username == "testuser"
    end

    test "user data persists through authentication cycles", %{user: original_user} do
      # Authenticate multiple times (simulating login/logout cycles)
      for _i <- 1..3 do
        assert {:ok, auth_user} = Accounts.authenticate_user("testuser", "password123")
        assert auth_user.id == original_user.id
        assert auth_user.username == original_user.username
        assert auth_user.email == original_user.email
        assert auth_user.role == original_user.role
      end
    end

    test "authentication still fails with wrong credentials after logout simulation", %{
      user: _user
    } do
      # First successful authentication
      assert {:ok, _auth_user} = Accounts.authenticate_user("testuser", "password123")

      # Simulate logout (client-side session clearing)

      # Wrong credentials should still fail
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("testuser", "wrongpassword")

      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("wronguser", "password123")
    end

    test "user account remains accessible after logout simulation", %{user: original_user} do
      # Authenticate once (login)
      assert {:ok, _auth_user} = Accounts.authenticate_user("testuser", "password123")

      # Simulate logout (no server-side changes)

      # User should still exist and be retrievable
      found_user = Accounts.get_user_by_username("testuser")
      assert found_user.id == original_user.id
      assert found_user.username == original_user.username

      # And authentication should work again (re-login)
      assert {:ok, auth_user} = Accounts.authenticate_user("testuser", "password123")
      assert auth_user.id == original_user.id
    end
  end

  # Additional integration tests for authentication flow
  describe "authentication flow integration" do
    test "complete registration and login flow" do
      # Step 1: Registration
      registration_attrs = %{
        username: "flowtest",
        password: "FlowPass123",
        email: "flow@example.com",
        phone: "+1234567890"
      }

      assert {:ok, %User{} = registered_user} = Accounts.create_user(registration_attrs)
      assert registered_user.username == "flowtest"
      assert registered_user.role == "regular"

      # Step 2: Login with registered credentials
      assert {:ok, authenticated_user} =
               Accounts.authenticate_user("flowtest", "FlowPass123")

      assert authenticated_user.id == registered_user.id
      assert authenticated_user.username == registered_user.username

      # Step 3: Verify user data consistency
      assert authenticated_user.email == registered_user.email
      assert authenticated_user.phone == registered_user.phone
      assert authenticated_user.role == registered_user.role
    end
  end

  describe "owns_trip?/2" do
    setup do
      {:ok, admin} =
        Accounts.create_user(%{
          username: "admin_user",
          password: "password123",
          email: "admin@example.com",
          phone: "+1234567890",
          role: "admin"
        })

      %{admin: admin}
    end

    test "returns true when user owns the trip", %{admin: admin} do
      # Create a trip for the admin
      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time:
          DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second),
        arrival_time: DateTime.utc_now() |> DateTime.add(26, :hour) |> DateTime.truncate(:second),
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      {:ok, trip} = Earthscanner.Trips.create_trip(trip_attrs)

      assert Accounts.owns_trip?(admin, trip.id)
    end

    test "returns false when user does not own the trip", %{admin: admin} do
      # Create another admin
      {:ok, other_admin} =
        Accounts.create_user(%{
          username: "other_admin",
          password: "password123",
          email: "other@example.com",
          phone: "+1234567890",
          role: "admin"
        })

      # Create a trip for the other admin
      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time:
          DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second),
        arrival_time: DateTime.utc_now() |> DateTime.add(26, :hour) |> DateTime.truncate(:second),
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: other_admin.id
      }

      {:ok, trip} = Earthscanner.Trips.create_trip(trip_attrs)

      refute Accounts.owns_trip?(admin, trip.id)
    end

    test "returns false when trip does not exist", %{admin: admin} do
      refute Accounts.owns_trip?(admin, 999_999)
    end
  end

  describe "delete_user/2" do
    test "removes user data and disassociates admin trips on successful password match" do
      admin = Earthscanner.AccountsFixtures.admin_fixture(%{password: "AdminDelete123"})
      user = Earthscanner.AccountsFixtures.user_fixture(%{password: "DeletePass123"})

      booking_trip = Earthscanner.TripsFixtures.trip_fixture()

      booking =
        Earthscanner.BookingsFixtures.booking_fixture(%{
          user_id: user.id,
          trip_id: booking_trip.id
        })

      {:ok, _search} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "Tallinn",
          destination_city: "Berlin",
          search_date: Date.utc_today(),
          transportation_mean: "plane"
        })

      review_trip = Earthscanner.TripsFixtures.trip_fixture()

      {:ok, _review} =
        %Review{}
        |> Review.changeset(%{
          rating: 5,
          review_text: "Great experience with timely departures and arrivals.",
          user_id: user.id,
          trip_id: review_trip.id
        })
        |> Repo.insert()

      admin_trip = Earthscanner.TripsFixtures.trip_fixture(%{admin_id: admin.id})

      assert {:ok, :ok} = Accounts.delete_user(user, "DeletePass123")
      refute Repo.get(User, user.id)
      refute Repo.get(Booking, booking.id)
      assert [] == Repo.all(from s in SearchHistory.Search, where: s.user_id == ^user.id)
      assert [] == Repo.all(from r in Review, where: r.user_id == ^user.id)

      assert {:ok, :ok} = Accounts.delete_user(admin, "AdminDelete123")
      refute Repo.get(User, admin.id)

      persisted_trip = Repo.get!(Trip, admin_trip.id)
      assert persisted_trip.admin_id == nil
    end

    test "rejects deletion with wrong password" do
      user = Earthscanner.AccountsFixtures.user_fixture(%{password: "DeletePass123"})

      assert {:error, :invalid_credentials} = Accounts.delete_user(user, "WrongPass")
      assert Repo.get(User, user.id)
    end
  end

  # TDD Tests for Profile Editing Feature (FR-04)
  describe "user profile editing feature (FR-04)" do
    setup do
      {:ok, user} =
        Accounts.create_user(%{
          username: "edituser",
          password: "EditPass123",
          email: "edit@example.com",
          phone: "+1234567890",
          name: "John",
          last_name: "Doe",
          birthdate: ~D[1990-05-15],
          nationality: "American",
          address: "123 Main St, City",
          role: "regular"
        })

      %{user: user}
    end

    test "update_user/2 updates user profile successfully", %{user: user} do
      updated_attrs = %{
        name: "Jane",
        last_name: "Smith",
        email: "jane.smith@example.com",
        phone: "+9876543210",
        birthdate: ~D[1985-12-20],
        nationality: "British",
        address: "456 Oak Ave, Town"
      }

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, updated_attrs)
      assert updated_user.id == user.id
      assert updated_user.name == "Jane"
      assert updated_user.last_name == "Smith"
      assert updated_user.email == "jane.smith@example.com"
      assert updated_user.phone == "+9876543210"
      assert updated_user.birthdate == ~D[1985-12-20]
      assert updated_user.nationality == "British"
      assert updated_user.address == "456 Oak Ave, Town"

      # Username should remain unchanged (immutable)
      assert updated_user.username == user.username
      # Password hash should remain unchanged
      assert updated_user.password_hash == user.password_hash
    end

    test "update_user/2 fails with invalid email format", %{user: user} do
      invalid_attrs = %{email: "invalid-email"}

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user, invalid_attrs)
      assert %{email: ["must be a valid email"]} = errors_on(changeset)
    end

    test "update_user/2 fails with invalid phone format", %{user: user} do
      invalid_attrs = %{phone: "invalid"}

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user, invalid_attrs)
      assert %{phone: ["must be a valid phone number"]} = errors_on(changeset)
    end

    test "update_user/2 fails with duplicate email", %{user: user} do
      # Create another user with different email
      {:ok, _other_user} =
        Accounts.create_user(%{
          username: "otheruser",
          password: "OtherPass123",
          email: "other@example.com",
          phone: "+1111111111"
        })

      # Try to update first user's email to second user's email
      invalid_attrs = %{email: "other@example.com"}

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user, invalid_attrs)
      assert %{email: ["email has already been registered"]} = errors_on(changeset)
    end

    test "update_user/2 fails with future birthdate", %{user: user} do
      future_date = Date.add(Date.utc_today(), 30)
      invalid_attrs = %{birthdate: future_date}

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user, invalid_attrs)
      assert %{birthdate: ["cannot be a future date"]} = errors_on(changeset)
    end

    test "update_user/2 allows missing optional fields", %{user: user} do
      minimal_attrs = %{
        email: "minimal@example.com",
        phone: "+5555555555"
      }

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, minimal_attrs)
      assert updated_user.email == "minimal@example.com"
      assert updated_user.phone == "+5555555555"
      # Other fields should remain unchanged
      assert updated_user.name == user.name
      assert updated_user.last_name == user.last_name
    end

    test "update_user/2 cannot change username (immutable)", %{user: user} do
      # Username should not be in the update changeset cast fields
      attrs_with_username = %{
        username: "newusername",
        email: "test@example.com"
      }

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, attrs_with_username)
      # Username should remain unchanged
      assert updated_user.username == user.username
      assert updated_user.username == "edituser"
    end

    test "update_user/2 cannot change password through profile update", %{user: user} do
      # Password should not be in the update changeset cast fields
      attrs_with_password = %{
        password: "newpassword123",
        email: "test@example.com"
      }

      assert {:ok, %User{} = updated_user} = Accounts.update_user(user, attrs_with_password)
      # Password hash should remain unchanged
      assert updated_user.password_hash == user.password_hash
    end

    test "User.update_changeset/2 validates required fields", %{user: user} do
      # Email and phone are required for updates
      invalid_attrs = %{email: "", phone: ""}

      changeset = User.update_changeset(user, invalid_attrs)
      assert %{email: ["can't be blank"], phone: ["can't be blank"]} = errors_on(changeset)
    end

    test "User.update_changeset/2 does not include username or password in cast fields", %{
      user: user
    } do
      attrs = %{
        username: "shouldnotchange",
        password: "shouldnotchange",
        name: "John Updated"
      }

      changeset = User.update_changeset(user, attrs)

      # Username and password should not be in changes
      refute Map.has_key?(changeset.changes, :username)
      refute Map.has_key?(changeset.changes, :password)
      refute Map.has_key?(changeset.changes, :password_hash)

      # Name should be in changes
      assert Map.has_key?(changeset.changes, :name)
      assert changeset.changes.name == "John Updated"
    end
  end
end
