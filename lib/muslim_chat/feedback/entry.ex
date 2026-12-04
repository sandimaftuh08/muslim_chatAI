defmodule MuslimChat.Feedback.Entry do
  use Ecto.Schema
  import Ecto.Changeset

  @ratings ~w(like dislike)

  schema "feedback" do
    field :rating, :string
    field :comment, :string

    belongs_to :user, MuslimChat.Accounts.User
    belongs_to :message, MuslimChat.Messages.Message

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def ratings, do: @ratings

  def changeset(entry, attrs) do
    entry
    |> cast(attrs, [:rating, :comment])
    |> validate_required([:rating])
    |> validate_inclusion(:rating, @ratings)
    |> validate_length(:comment, max: 1000)
  end
end
