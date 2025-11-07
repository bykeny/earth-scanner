defmodule EarthscannerWeb.Plugs.UserAuth do
  @behaviour Plug

  import Plug.Conn
  alias Earthscanner.Accounts

  def init(opts), do: opts

  def call(conn, _opts) do
    user_id = get_session(conn, :user_id)
    current_user = if user_id, do: Accounts.get_user(user_id), else: nil
    assign(conn, :current_user, current_user)
  end
end
