defmodule MuslimChat.Repo.Migrations.CreateIslamicKnowledgeTables do
  use Ecto.Migration

  def change do
    create table(:islamic_sources) do
      add :source_name, :string, null: false
      add :source_type, :string, null: false
      add :author, :string
      add :publisher, :string
      add :edition, :string
      add :source_url, :string
      add :license_information, :text
      add :verification_status, :string, null: false, default: "unverified"

      timestamps(type: :utc_datetime)
    end

    create constraint(:islamic_sources, :islamic_sources_type_check,
             check:
               "source_type IN ('quran', 'hadith', 'tafsir', 'fiqh', 'aqidah', 'akhlak', 'sejarah', 'doa')"
           )

    create constraint(:islamic_sources, :islamic_sources_verification_check,
             check: "verification_status IN ('unverified', 'verified', 'rejected')"
           )

    create unique_index(:islamic_sources, [:source_name, :source_type, :edition],
             name: :islamic_sources_name_type_edition_index
           )

    create index(:islamic_sources, [:verification_status])
    create index(:islamic_sources, [:source_type])

    create table(:islamic_documents) do
      add :source_id, references(:islamic_sources, on_delete: :delete_all), null: false
      add :category, :string, null: false
      add :title, :string, null: false
      add :content_arabic, :text
      add :transliteration, :text
      add :translation_id, :text
      add :reference_number, :string
      add :chapter, :string
      add :narrator, :string
      add :hadith_grade, :string
      add :grading_scholar, :string
      add :metadata, :jsonb, null: false, default: "{}"

      timestamps(type: :utc_datetime)
    end

    create constraint(:islamic_documents, :islamic_documents_category_check,
             check:
               "category IN ('quran', 'hadith', 'tafsir', 'fiqh', 'aqidah', 'akhlak', 'sejarah', 'doa')"
           )

    create index(:islamic_documents, [:source_id])
    create index(:islamic_documents, [:category])
    create index(:islamic_documents, [:reference_number])
    create index(:islamic_documents, [:chapter])

    create table(:document_chunks) do
      add :document_id, references(:islamic_documents, on_delete: :delete_all), null: false
      add :chunk_content, :text, null: false
      add :search_content, :text, null: false
      add :embedding_metadata, :jsonb, null: false, default: "{}"

      timestamps(type: :utc_datetime, updated_at: false)
    end

    execute(
      """
      ALTER TABLE document_chunks
      ADD COLUMN search_vector tsvector
      GENERATED ALWAYS AS (to_tsvector('simple', coalesce(search_content, ''))) STORED
      """,
      "ALTER TABLE document_chunks DROP COLUMN search_vector"
    )

    create index(:document_chunks, [:document_id])
    create index(:document_chunks, [:search_vector], using: :gin)
  end
end
