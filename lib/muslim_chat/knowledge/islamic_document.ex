defmodule MuslimChat.Knowledge.IslamicDocument do
  use Ecto.Schema
  import Ecto.Changeset

  @categories ~w(quran hadith tafsir fiqh aqidah akhlak sejarah doa)

  schema "islamic_documents" do
    field :category, :string
    field :title, :string
    field :content_arabic, :string
    field :transliteration, :string
    field :translation_id, :string
    field :reference_number, :string
    field :chapter, :string
    field :narrator, :string
    field :hadith_grade, :string
    field :grading_scholar, :string
    field :metadata, :map, default: %{}

    belongs_to :source, MuslimChat.Knowledge.IslamicSource
    has_many :chunks, MuslimChat.Knowledge.DocumentChunk, foreign_key: :document_id

    timestamps(type: :utc_datetime)
  end

  def categories, do: @categories

  def changeset(document, attrs) do
    document
    |> cast(attrs, [
      :source_id,
      :category,
      :title,
      :content_arabic,
      :transliteration,
      :translation_id,
      :reference_number,
      :chapter,
      :narrator,
      :hadith_grade,
      :grading_scholar,
      :metadata
    ])
    |> validate_required([:source_id, :category, :title])
    |> validate_inclusion(:category, @categories)
    |> validate_length(:title, min: 2, max: 255)
    |> foreign_key_constraint(:source_id)
  end
end
