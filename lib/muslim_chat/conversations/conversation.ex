defmodule MuslimChat.Conversations.Conversation do
  use Ecto.Schema
  import Ecto.Changeset

  schema "conversations" do
    field :title, :string, default: "Percakapan Baru"

    belongs_to :user, MuslimChat.Accounts.User
    has_many :messages, MuslimChat.Messages.Message

    timestamps(type: :utc_datetime)
  end

  def changeset(conversation, attrs) do
    conversation
    |> cast(attrs, [:title])
    |> validate_required([:title])
    |> validate_length(:title, min: 1, max: 160)
  end
end
