defmodule EarthscannerWeb.RegistrationController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User
  # ✅ add this import
  import Phoenix.Component, only: [to_form: 1]

  def new(conn, _params) do
    changeset = Accounts.change_user(%User{})

    render(conn, :new,
      page_title: "Register",
      # ✅ assign @form, not @changeset
      form: to_form(changeset)
    )
  end

  def create(conn, %{"user" => user_params}) do
    case Accounts.create_user(user_params) do
      {:ok, user} ->
        conn
        |> put_flash(:info, "Registration successful! Welcome, #{user.username}")
        |> put_session(:user_id, user.id)
        |> redirect(to: ~p"/")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Registration failed. Please check errors below.")
        |> render(:new,
          page_title: "Register",
          # ✅ again convert to form here
          form: to_form(changeset)
        )
    end
  end
end
