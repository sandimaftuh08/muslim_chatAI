defmodule MuslimChat.AI.Provider do
  @moduledoc """
  Behaviour kontrak untuk seluruh provider AI di Muslim Chat.
  Memudahkan penambahan provider AI selain Google Gemini di masa depan.
  """

  @type message :: %{role: String.t(), content: String.t()}
  @type ai_result ::
          {:ok, %{content: String.t(), model: String.t(), usage: map()}} | {:error, term()}

  @callback generate_response(messages :: [message()], opts :: keyword()) :: ai_result()

  @callback stream_response(
              messages :: [message()],
              opts :: keyword(),
              on_chunk :: (String.t() -> any())
            ) :: ai_result()

  @optional_callbacks stream_response: 3
end
