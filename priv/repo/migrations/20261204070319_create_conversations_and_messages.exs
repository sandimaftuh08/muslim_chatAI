defmodule MuslimChat.Repo.Migrations.CreateConversationsAndMessages do
  use Ecto.Migration

  def change do
    create table(:conversations) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false, default: "Percakapan Baru"

      timestamps(type: :utc_datetime)
    end

    create index(:conversations, [:user_id, :updated_at])

    create table(:messages) do
      add :conversation_id, references(:conversations, on_delete: :delete_all), null: false
      add :role, :string, null: false
      add :content, :text, null: false
      add :references_metadata, :jsonb, null: false, default: "[]"

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create constraint(:messages, :messages_role_check,
             check: "role IN ('user', 'assistant', 'system')"
           )

    create index(:messages, [:conversation_id, :inserted_at])
  end
end
