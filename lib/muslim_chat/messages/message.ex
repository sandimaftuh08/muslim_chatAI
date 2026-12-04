defmodule MuslimChat.Messages.Message do
  use Ecto.Schema
  import Ecto.Changeset

  @roles ~w(user assistant system)

  schema "messages" do
    field :role, :string
    field :content, :string
    field :references_metadata, {:array, :map}, default: []

    belongs_to :conversation, MuslimChat.Conversations.Conversation
    has_many :feedback_entries, MuslimChat.Feedback.Entry

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def roles, do: @roles

  def changeset(message, attrs) do
    message
    |> cast(attrs, [:role, :content, :references_metadata])
    |> validate_required([:role, :content])
    |> validate_inclusion(:role, @roles)
    |> validate_length(:content, min: 1, max: 32_000)
  end
end
