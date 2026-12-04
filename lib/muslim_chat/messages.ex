defmodule MuslimChat.Messages do
  @moduledoc """
  Context untuk pengelolaan pesan dalam percakapan Muslim Chat.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Conversations
  alias MuslimChat.Conversations.Conversation
  alias MuslimChat.Messages.Message

  def list_messages(%Conversation{id: conversation_id}) do
    Repo.all(
      from m in Message,
        where: m.conversation_id == ^conversation_id,
        order_by: [asc: m.inserted_at, asc: m.id]
    )
  end

  def get_message!(id), do: Repo.get!(Message, id)

  def create_message(%Conversation{} = conversation, attrs) do
    Repo.transact(fn ->
      with {:ok, message} <-
             %Message{conversation_id: conversation.id}
             |> Message.changeset(attrs)
             |> Repo.insert(),
           {:ok, _conv} <- Conversations.touch_conversation(conversation) do
        {:ok, message}
      end
    end)
  end

  def count_user_questions do
    Repo.aggregate(from(m in Message, where: m.role == "user"), :count, :id)
  end
end
