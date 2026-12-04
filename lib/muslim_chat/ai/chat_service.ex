defmodule MuslimChat.AI.ChatService do
  @moduledoc """
  Layanan inti percakapan AI Muslim Chat (orchestration RAG + AI Provider + validasi referensi + penyimpanan).
  """

  alias MuslimChat.AI.PromptBuilder
  alias MuslimChat.{Conversations, Messages, RateLimiter, Search}
  alias MuslimChat.Accounts.Scope

  @doc """
  Mengirim pertanyaan pengguna pada percakapan yang tersimpan di PostgreSQL (pengguna login)
  atau mode coba sementara tanpa akun (`scope` bernilai `nil`).
  """
  def ask(scope, conversation, question, opts \\ [])

  def ask(%Scope{user: user} = scope, conversation, question, opts) when not is_nil(user) do
    with :ok <- validate_question(question),
         :ok <- check_user_rate_limit("user:#{user.id}"),
         {:ok, conv} <- ensure_conversation(scope, conversation, question),
         history <- build_history_for_ai(conv),
         {:ok, user_msg} <-
           Messages.create_message(conv, %{role: "user", content: String.trim(question)}),
         {:ok, ai_output} <- run_rag_and_ai(question, history, opts),
         {:ok, assistant_msg} <-
           Messages.create_message(conv, %{
             role: "assistant",
             content: ai_output.content,
             references_metadata: ai_output.references
           }) do
      {:ok,
       %{
         conversation: conv,
         user_message: user_msg,
         assistant_message: assistant_msg,
         references: ai_output.references,
         rag_candidates: ai_output.rag_candidates
       }}
    end
  end

  def ask(_guest_scope, history_messages, question, opts) when is_list(history_messages) do
    with :ok <- validate_question(question),
         :ok <- check_user_rate_limit(Keyword.get(opts, :rate_key, "guest:default")),
         {:ok, ai_output} <- run_rag_and_ai(question, history_messages, opts) do
      {:ok,
       %{
         conversation: nil,
         user_message: %{
           id: "guest-u-#{System.unique_integer([:positive])}",
           role: "user",
           content: String.trim(question)
         },
         assistant_message: %{
           id: "guest-a-#{System.unique_integer([:positive])}",
           role: "assistant",
           content: ai_output.content,
           references_metadata: ai_output.references
         },
         references: ai_output.references,
         rag_candidates: ai_output.rag_candidates
       }}
    end
  end

  def validate_question(question) when is_binary(question) do
    trimmed = String.trim(question)
    max_len = Application.get_env(:muslim_chat, :ai, []) |> Keyword.get(:max_message_length, 4000)

    cond do
      trimmed == "" ->
        {:error, :empty_message}

      String.length(trimmed) > max_len ->
        {:error, {:message_too_long, max_len}}

      true ->
        :ok
    end
  end

  def validate_question(_), do: {:error, :empty_message}

  def format_error(:empty_message), do: "Silakan tuliskan pertanyaan terlebih dahulu."

  def format_error({:message_too_long, max_len}),
    do: "Panjang pesan maksimal adalah #{max_len} karakter."

  def format_error({:rate_limited, retry_after}),
    do:
      "Terlalu banyak permintaan dalam waktu singkat. Silakan coba lagi dalam #{retry_after} detik."

  def format_error(:rate_limited),
    do:
      "Batas kuota permintaan ke layanan AI tercapai sementara. Silakan coba beberapa saat lagi."

  def format_error(:missing_api_key),
    do:
      "GEMINI_API_KEY belum dikonfigurasi pada server. Silakan atur variabel lingkungan GEMINI_API_KEY (lihat .env.example / README.md) untuk mengaktifkan jawaban AI live."

  def format_error(:invalid_api_key),
    do:
      "Konfigurasi API key Gemini ditolak oleh layanan AI. Periksa kembali GEMINI_API_KEY di server."

  def format_error(:model_not_found),
    do:
      "Model Gemini yang dikonfigurasi pada GEMINI_MODEL tidak ditemukan atau tidak tersedia di wilayah akun ini."

  def format_error(:timeout),
    do:
      "Permintaan ke layanan AI melewati batas waktu (timeout). Silakan coba ulangi pertanyaan Anda."

  def format_error(:network_error),
    do: "Tidak dapat terhubung ke layanan AI. Periksa koneksi internet server dan coba lagi."

  def format_error(:safety_blocked),
    do: "Layanan AI membatasi respons ini. Coba susun ulang pertanyaan Anda secara lebih jelas."

  def format_error(_),
    do: "Terjadi kendala saat memproses jawaban AI. Silakan coba beberapa saat lagi."

  defp check_user_rate_limit(key) do
    case RateLimiter.check_rate(key, 20, 60_000) do
      :ok -> :ok
      {:error, :rate_limited, retry} -> {:error, {:rate_limited, retry}}
    end
  end

  defp ensure_conversation(scope, nil, question) do
    title = generate_title(question)
    Conversations.create_conversation(scope, %{title: title})
  end

  defp ensure_conversation(_scope, conv, _question), do: {:ok, conv}

  defp generate_title(question) do
    cleaned = question |> String.trim() |> String.replace(~r/\s+/, " ")

    if String.length(cleaned) > 60 do
      String.slice(cleaned, 0, 57) <> "..."
    else
      cleaned
    end
  end

  defp build_history_for_ai(conv) do
    conv
    |> Messages.list_messages()
    |> Enum.take(-10)
    |> Enum.map(&%{role: &1.role, content: &1.content})
  end

  defp run_rag_and_ai(question, history, opts) do
    categories = Search.detect_categories(question)

    rag_candidates =
      case Search.search_verified(question, categories: categories, limit: 6) do
        [] when categories != [] -> Search.search_verified(question, limit: 6)
        results -> results
      end

    system_prompt = PromptBuilder.build_system_prompt(rag_candidates)

    messages_for_ai =
      Enum.map(history, fn m -> %{role: m.role, content: m.content} end) ++
        [%{role: "user", content: String.trim(question)}]

    provider =
      Keyword.get(opts, :provider) ||
        Application.get_env(:muslim_chat, :ai, []) |> Keyword.get(:provider, MuslimChat.AI.Gemini)

    ai_opts = Keyword.put(opts, :system_prompt, system_prompt)

    case provider.generate_response(messages_for_ai, ai_opts) do
      {:ok, %{content: raw_content}} ->
        {clean_content, claimed_ids} = PromptBuilder.parse_claimed_references(raw_content)

        validated_refs =
          claimed_ids
          |> Search.validate_reference_ids(rag_candidates)
          |> Enum.map(&serialize_reference/1)

        {:ok,
         %{
           content: clean_content,
           references: validated_refs,
           rag_candidates: Enum.map(rag_candidates, &serialize_reference/1)
         }}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp serialize_reference(ref) do
    %{
      "document_id" => ref.document_id,
      "category" => ref.category,
      "title" => ref.title,
      "source_name" => ref.source_name,
      "edition" => ref.edition,
      "author" => ref.author,
      "reference_number" => ref.reference_number,
      "chapter" => ref.chapter,
      "narrator" => ref.narrator,
      "hadith_grade" => ref.hadith_grade,
      "grading_scholar" => ref.grading_scholar,
      "content_arabic" => ref.content_arabic,
      "transliteration" => ref.transliteration,
      "translation_id" => ref.translation_id,
      "verification_status" => ref.verification_status
    }
  end
end
