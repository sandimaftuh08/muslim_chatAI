defmodule MuslimChat.Admin.AuditLog do
  use Ecto.Schema
  import Ecto.Changeset

  schema "audit_logs" do
    field :action, :string
    field :details, :map, default: %{}

    belongs_to :user, MuslimChat.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [:action, :details])
    |> validate_required([:action])
    |> validate_length(:action, min: 2, max: 120)
  end
end
