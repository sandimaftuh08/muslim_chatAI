defmodule MuslimChat.Knowledge.DocumentChunk do
  use Ecto.Schema
  import Ecto.Changeset

  schema "document_chunks" do
    field :chunk_content, :string
    field :search_content, :string
    field :embedding_metadata, :map, default: %{}

    belongs_to :document, MuslimChat.Knowledge.IslamicDocument

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(chunk, attrs) do
    chunk
    |> cast(attrs, [:document_id, :chunk_content, :search_content, :embedding_metadata])
    |> validate_required([:document_id, :chunk_content, :search_content])
    |> foreign_key_constraint(:document_id)
  end
end
