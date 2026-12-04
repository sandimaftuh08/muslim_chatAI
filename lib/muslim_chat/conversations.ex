defmodule MuslimChat.Conversations do
  @moduledoc """
  Context untuk pengelolaan riwayat percakapan pengguna.
  Seluruh operasi dibatasi oleh `current_scope` agar pengguna hanya mengakses percakapannya sendiri.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Accounts.Scope
  alias MuslimChat.Conversations.Conversation

  def list_conversations(scope, search_query \\ "")

  def list_conversations(%Scope{user: %{id: user_id}}, search_query) do
    base =
      from c in Conversation,
        where: c.user_id == ^user_id,
        order_by: [desc: c.updated_at, desc: c.id]

    trimmed = String.trim(search_query || "")

    if trimmed == "" do
      Repo.all(base)
    else
      pattern = "%#{escape_like(trimmed)}%"

      from(c in base,
        where: ilike(c.title, ^pattern)
      )
      |> Repo.all()
    end
  end

  def list_conversations(_, _), do: []

  def get_conversation(%Scope{user: %{id: user_id}}, id) do
    Repo.get_by(Conversation, id: id, user_id: user_id)
  end

  def get_conversation(_, _), do: nil

  def get_conversation!(%Scope{user: %{id: user_id}}, id) do
    Repo.get_by!(Conversation, id: id, user_id: user_id)
  end

  def create_conversation(%Scope{user: %{id: user_id}}, attrs \\ %{}) do
    %Conversation{user_id: user_id}
    |> Conversation.changeset(attrs)
    |> Repo.insert()
  end

  def update_conversation(
        %Scope{user: %{id: user_id}},
        %Conversation{user_id: user_id} = conv,
        attrs
      ) do
    conv
    |> Conversation.changeset(attrs)
    |> Repo.update()
  end

  def update_conversation(_, _, _), do: {:error, :unauthorized}

  def touch_conversation(%Conversation{} = conv) do
    conv
    |> Ecto.Changeset.change(updated_at: DateTime.utc_now(:second))
    |> Repo.update()
  end

  def delete_conversation(%Scope{user: %{id: user_id}}, %Conversation{user_id: user_id} = conv) do
    Repo.delete(conv)
  end

  def delete_conversation(_, _), do: {:error, :unauthorized}

  def change_conversation(%Conversation{} = conv, attrs \\ %{}) do
    Conversation.changeset(conv, attrs)
  end

  def count_all do
    Repo.aggregate(Conversation, :count, :id)
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
