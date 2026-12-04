defmodule MuslimChat.Repo.Migrations.CreateFeedbackAuditAndBookmarks do
  use Ecto.Migration

  def change do
    create table(:feedback) do
      add :user_id, references(:users, on_delete: :nilify_all)
      add :message_id, references(:messages, on_delete: :delete_all), null: false
      add :rating, :string, null: false
      add :comment, :text

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create constraint(:feedback, :feedback_rating_check, check: "rating IN ('like', 'dislike')")
    create index(:feedback, [:message_id])

    create unique_index(:feedback, [:user_id, :message_id],
             where: "user_id IS NOT NULL",
             name: :feedback_user_message_unique_index
           )

    create table(:audit_logs) do
      add :user_id, references(:users, on_delete: :nilify_all)
      add :action, :string, null: false
      add :details, :jsonb, null: false, default: "{}"

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:audit_logs, [:user_id, :inserted_at])
    create index(:audit_logs, [:action])

    create table(:quran_bookmarks) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :document_id, references(:islamic_documents, on_delete: :delete_all), null: false
      add :note, :string

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:quran_bookmarks, [:user_id, :document_id])
    create index(:quran_bookmarks, [:user_id])
  end
end
