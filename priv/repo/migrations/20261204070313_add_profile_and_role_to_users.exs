defmodule MuslimChat.Repo.Migrations.AddProfileAndRoleToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :name, :string
      add :role, :string, null: false, default: "user"
    end

    create constraint(:users, :users_role_check, check: "role IN ('user', 'admin')")
    create index(:users, [:role])
  end
end
