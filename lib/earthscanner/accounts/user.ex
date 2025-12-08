defmodule Earthscanner.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset
  alias Pbkdf2

  @derive {Jason.Encoder,
           except: [:password, :password_hash, :__meta__, :bookings, :reviews, :notifications]}

  schema "users" do
    field :username, :string
    field :password, :string, virtual: true
    field :password_hash, :string
    field :name, :string
    field :last_name, :string
    field :email, :string
    field :birthdate, :date
    field :nationality, :string
    field :address, :string
    field :phone, :string
    field :role, :string, default: "regular"

    has_many :bookings, Earthscanner.Bookings.Booking
    has_many :reviews, Earthscanner.Trips.Review
    has_many :notifications, Earthscanner.Notifications.Notification

    timestamps()
  end

  @username_regex ~r/^[a-zA-Z0-9_\.]+$/
  @phone_regex ~r/^[0-9\+\-\s\(\)]{6,20}$/
  @email_regex ~r/^[^\s]+@[^\s]+$/
  @valid_roles ["regular", "admin"]

  def changeset(user, attrs) do
    user
    |> cast(attrs, [
      :username,
      :password,
      :name,
      :last_name,
      :email,
      :birthdate,
      :nationality,
      :address,
      :phone,
      :role
    ])
    |> validate_required([:username, :password, :email, :phone, :role])
    |> validate_length(:password, min: 8, max: 128)
    |> validate_length(:username, min: 3, max: 20)
    |> validate_format(:username, @username_regex,
      message: "allows letters, digits, dot, underscore"
    )
    |> validate_format(:email, @email_regex, message: "must be a valid email")
    |> validate_format(:phone, @phone_regex, message: "must be a valid phone number")
    |> validate_inclusion(:role, @valid_roles, message: "must be either regular or admin")
    |> unique_constraint(:username,
      name: :users_username_index,
      message: "has already been taken"
    )
    |> unique_constraint(:email, message: "email has already been registered")
    |> validate_birthdate()
    |> put_password_hash()
  end

  @doc """
  Changeset for updating user profile. Excludes username (immutable) and password changes.
  """
  def update_changeset(user, attrs) do
    user
    |> cast(attrs, [
      :name,
      :last_name,
      :email,
      :birthdate,
      :nationality,
      :address,
      :phone
    ])
    |> validate_required([:email, :phone])
    |> validate_format(:email, @email_regex, message: "must be a valid email")
    |> validate_format(:phone, @phone_regex, message: "must be a valid phone number")
    |> unique_constraint(:email, message: "email has already been registered")
    |> validate_birthdate()
  end

  defp put_password_hash(%Ecto.Changeset{valid?: true, changes: %{password: pw}} = cs) do
    change(cs, password_hash: Pbkdf2.hash_pwd_salt(pw))
  end

  defp put_password_hash(cs), do: cs

  defp validate_birthdate(changeset) do
    case get_field(changeset, :birthdate) do
      nil ->
        changeset

      birthdate ->
        if Date.compare(birthdate, Date.utc_today()) == :gt do
          add_error(changeset, :birthdate, "cannot be a future date")
        else
          changeset
        end
    end
  end
end
