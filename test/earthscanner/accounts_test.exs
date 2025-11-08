defmodule Earthscanner.AccountsTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User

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
end
