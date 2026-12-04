defmodule MuslimChat.Feedback do
  @moduledoc """
  Context untuk penilaian (like/dislike) dan komentar pengguna terhadap jawaban AI.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Accounts.Scope
  alias MuslimChat.Feedback.Entry
  alias MuslimChat.Messages.Message

  def submit_feedback(%Scope{user: %{id: user_id}}, %Message{id: message_id}, attrs) do
    case Repo.get_by(Entry, user_id: user_id, message_id: message_id) do
      nil ->
        %Entry{user_id: user_id, message_id: message_id}
        |> Entry.changeset(attrs)
        |> Repo.insert()

      existing ->
        existing
        |> Entry.changeset(attrs)
        |> Repo.update()
    end
  end

  def submit_feedback(_scope, %Message{id: message_id}, attrs) do
    %Entry{message_id: message_id}
    |> Entry.changeset(attrs)
    |> Repo.insert()
  end

  def list_user_ratings(%Scope{user: %{id: user_id}}, message_ids) when is_list(message_ids) do
    if message_ids == [] do
      %{}
    else
      from(f in Entry,
        where: f.user_id == ^user_id and f.message_id in ^message_ids,
        select: {f.message_id, f.rating}
      )
      |> Repo.all()
      |> Map.new()
    end
  end

  def list_user_ratings(_, _), do: %{}

  def list_recent_feedback(limit \\ 50) do
    Repo.all(
      from f in Entry,
        preload: [:user, :message],
        order_by: [desc: f.inserted_at, desc: f.id],
        limit: ^limit
    )
  end

  def delete_feedback(id) do
    case Repo.get(Entry, id) do
      nil -> {:error, :not_found}
      entry -> Repo.delete(entry)
    end
  end

  def stats do
    likes = Repo.aggregate(from(f in Entry, where: f.rating == "like"), :count, :id)
    dislikes = Repo.aggregate(from(f in Entry, where: f.rating == "dislike"), :count, :id)
    %{likes: likes, dislikes: dislikes, total: likes + dislikes}
  end
end
