# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     Earthscanner.Repo.insert!(%Earthscanner.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

Earthscanner.Accounts.create_user(%{
  username: "admin",
  email: "admin@example.com",
  password: "adminpassword123",
  phone: "+1234567890",
  role: "admin"
})
