defmodule EarthscannerWeb.ProfileLive do
  use EarthscannerWeb, :live_view

  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User

  @impl true
  def mount(_params, session, socket) do
    user_id = session["user_id"]
    user = if user_id, do: Accounts.get_user(user_id), else: nil

    if user do
      changeset = User.update_changeset(user, %{})

      {:ok,
       socket
       |> assign(:page_title, "Edit Profile")
       |> assign(:user, user)
       |> assign(:current_user, user)
       |> assign(:form, to_form(changeset))}
    else
      {:ok,
       socket
       |> put_flash(:error, "You must be logged in to edit your profile")
       |> push_navigate(to: ~p"/login")}
    end
  end

  @impl true
  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset =
      socket.assigns.user
      |> User.update_changeset(user_params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset))}
  end

  @impl true
  def handle_event("save", %{"user" => user_params}, socket) do
    case Accounts.update_user(socket.assigns.user, user_params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> assign(:user, user)
         |> put_flash(:info, "Profile updated successfully!")
         |> push_navigate(to: ~p"/profile")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-2xl mx-auto p-6 bg-white rounded-lg shadow-lg">
        <h1 class="text-3xl font-bold text-gray-900 mb-6">Edit Profile</h1>
        
        <.form for={@form} id="profile-form" phx-change="validate" phx-submit="save" class="space-y-6">
          <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <.input
                field={@form[:name]}
                type="text"
                label="First Name"
                placeholder="Enter your first name"
              />
            </div>
            
            <div>
              <.input
                field={@form[:last_name]}
                type="text"
                label="Last Name"
                placeholder="Enter your last name"
              />
            </div>
          </div>
          
          <div>
            <.input
              field={@form[:email]}
              type="email"
              label="Email"
              placeholder="your.email@example.com"
            />
          </div>
          
          <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div><.input field={@form[:birthdate]} type="date" label="Birth Date" /></div>
            
            <div>
              <.input
                field={@form[:nationality]}
                type="text"
                label="Nationality"
                placeholder="e.g., American, British"
              />
            </div>
          </div>
          
          <div>
            <.input
              field={@form[:address]}
              type="text"
              label="Address"
              placeholder="Your home address"
            />
          </div>
          
          <div>
            <.input field={@form[:phone]} type="tel" label="Phone Number" placeholder="+1234567890" />
          </div>
          
          <div class="bg-gray-50 p-4 rounded-lg">
            <label class="block text-sm font-medium text-gray-700 mb-2">Username (Read Only)</label>
            <div class="w-full px-3 py-2 bg-gray-100 border border-gray-300 rounded-md text-gray-600 cursor-not-allowed">
              {@user.username}
            </div>
            
            <p class="text-sm text-gray-500 mt-1">Username cannot be changed</p>
          </div>
          
          <div class="flex justify-between items-center pt-6 border-t border-gray-200">
            <.link navigate={~p"/"} class="text-gray-600 hover:text-gray-800 font-medium">
              Cancel
            </.link>
            <button
              type="submit"
              class="bg-blue-600 hover:bg-blue-700 text-white font-medium py-2 px-6 rounded-lg transition duration-200 ease-in-out transform hover:scale-105"
            >
              Update Profile
            </button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
