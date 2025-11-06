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
end
