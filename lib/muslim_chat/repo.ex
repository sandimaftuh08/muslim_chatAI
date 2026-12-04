defmodule MuslimChat.Repo do
  use Ecto.Repo,
    otp_app: :muslim_chat,
    adapter: Ecto.Adapters.Postgres
end
