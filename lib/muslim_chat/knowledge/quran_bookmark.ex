defmodule MuslimChat.Knowledge.QuranBookmark do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quran_bookmarks" do
    field :note, :string

    belongs_to :user, MuslimChat.Accounts.User
    belongs_to :document, MuslimChat.Knowledge.IslamicDocument

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(bookmark, attrs) do
    bookmark
    |> cast(attrs, [:note])
    |> validate_length(:note, max: 255)
    |> unique_constraint([:user_id, :document_id])
  end
end
