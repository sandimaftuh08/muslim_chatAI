defmodule MuslimChat.Admin do
  @moduledoc """
  Context administratif untuk statistik sistem, manajemen verifikasi, dan audit log.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Accounts
  alias MuslimChat.Accounts.{Scope, User}
  alias MuslimChat.Admin.AuditLog
  alias MuslimChat.{Conversations, Feedback, Knowledge, Messages}

  def authorize_admin(%Scope{user: %User{role: "admin"}} = scope), do: {:ok, scope}
  def authorize_admin(_), do: {:error, :forbidden}

  def dashboard_stats do
    %{
      users_count: Accounts.count_users(),
      conversations_count: Conversations.count_all(),
      questions_count: Messages.count_user_questions(),
      sources: Knowledge.source_stats(),
      documents_count: Knowledge.count_documents(),
      feedback: Feedback.stats()
    }
  end

  def log_action(actor, action, details \\ %{})

  def log_action(%Scope{user: %User{id: user_id}}, action, details) do
    log_action(user_id, action, details)
  end

  def log_action(user_id, action, details) when is_binary(action) do
    %AuditLog{user_id: user_id}
    |> AuditLog.changeset(%{action: action, details: sanitize_details(details)})
    |> Repo.insert()
  end

  def list_audit_logs(limit \\ 50) do
    Repo.all(
      from l in AuditLog,
        preload: [:user],
        order_by: [desc: l.inserted_at, desc: l.id],
        limit: ^limit
    )
  end

  # Jangan pernah mencatat field rahasia ke audit log
  defp sanitize_details(details) when is_map(details) do
    sensitive = ~w(password password_hash hashed_password api_key token secret)

    Map.reject(details, fn {k, _v} ->
      to_string(k) |> String.downcase() |> then(&(&1 in sensitive))
    end)
  end

  defp sanitize_details(_), do: %{}
end
