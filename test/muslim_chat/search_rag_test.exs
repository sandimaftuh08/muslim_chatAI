defmodule MuslimChat.SearchRagTest do
  use MuslimChat.DataCase, async: true

  import MuslimChat.AccountsFixtures
  alias MuslimChat.AI.{ChatService, PromptBuilder}
  alias MuslimChat.{Conversations, Knowledge, Messages, Search}

  defmodule StubProvider do
    @behaviour MuslimChat.AI.Provider

    @impl true
    def generate_response(_messages, _opts) do
      case Process.get(:stub_ai_response) do
        nil ->
          doc_id = Process.get(:stub_doc_id, "")

          {:ok,
           %{
             content: "**Jawaban:**\nPenjelasan uji.\n[REF_IDS: #{doc_id}, 999999]",
             model: "stub",
             usage: %{}
           }}

        custom ->
          custom
      end
    end
  end

  setup do
    {:ok, verified_source} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE TEST] Kitab Uji Terverifikasi",
        source_type: "hadith",
        author: "Penyusun Uji",
        edition: "Fixture 1.0",
        verification_status: "verified"
      })

    {:ok, unverified_source} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE TEST] Kitab Belum Diverifikasi",
        source_type: "hadith",
        edition: "Fixture 1.0",
        verification_status: "unverified"
      })

    {:ok, verified_doc} =
      Knowledge.create_document(%{
        source_id: verified_source.id,
        category: "hadith",
        title: "[FIXTURE] Keutamaan Sedekah Harta",
        reference_number: "TEST-101",
        chapter: "Sedekah",
        narrator: "Perawi Uji",
        hadith_grade: "Sahih",
        grading_scholar: "Penilai Uji",
        translation_id: "Sedekah membawa keberkahan harta dan menolong sesama."
      })

    {:ok, unverified_doc} =
      Knowledge.create_document(%{
        source_id: unverified_source.id,
        category: "hadith",
        title: "[FIXTURE] Dokumen Belum Terverifikasi",
        reference_number: "UNV-999",
        translation_id: "Konten sedekah yang belum disetujui admin tidak boleh muncul di RAG."
      })

    %{verified_doc: verified_doc, unverified_doc: unverified_doc}
  end

  test "search_verified only returns documents from verified sources", %{
    verified_doc: verified_doc,
    unverified_doc: unverified_doc
  } do
    results = Search.search_verified("sedekah")
    ids = Enum.map(results, & &1.document_id)

    assert verified_doc.id in ids
    refute unverified_doc.id in ids
  end

  test "validate_reference_ids accepts verified retrieved IDs and rejects unknown or unverified IDs",
       %{verified_doc: verified_doc, unverified_doc: unverified_doc} do
    retrieved = Search.search_verified("sedekah")

    validated =
      Search.validate_reference_ids(
        [verified_doc.id, unverified_doc.id, 999_999, "invalid"],
        retrieved
      )

    assert Enum.map(validated, & &1.document_id) == [verified_doc.id]
  end

  test "PromptBuilder extracts clean answer and claimed reference IDs" do
    raw = "**Jawaban:**\nPenjelasan lengkap.\n\n[REF_IDS: 12, 34]"
    {clean, ids} = PromptBuilder.parse_claimed_references(raw)

    assert clean == "**Jawaban:**\nPenjelasan lengkap."
    assert ids == ["12", "34"]
  end

  test "ChatService stores user + assistant messages, injects RAG context, and drops invalid reference IDs",
       %{verified_doc: verified_doc} do
    scope = user_scope_fixture()
    Process.put(:stub_doc_id, verified_doc.id)

    assert {:ok, result} =
             ChatService.ask(scope, nil, "Apa keutamaan sedekah?", provider: StubProvider)

    assert result.conversation.user_id == scope.user.id
    assert Enum.map(result.references, & &1["document_id"]) == [verified_doc.id]
    assert result.assistant_message.content == "**Jawaban:**\nPenjelasan uji."

    saved_messages = Messages.list_messages(result.conversation)
    assert length(saved_messages) == 2

    # Pastikan pengguna lain tidak bisa mengakses percakapan ini
    other_scope = user_scope_fixture()
    assert Conversations.get_conversation(other_scope, result.conversation.id) == nil

    assert {:error, :unauthorized} =
             Conversations.delete_conversation(other_scope, result.conversation)
  end

  test "ChatService rejects overly long messages and propagates provider errors gracefully" do
    scope = user_scope_fixture()
    too_long = String.duplicate("a", 4100)
    assert {:error, {:message_too_long, 4000}} = ChatService.ask(scope, nil, too_long)

    Process.put(:stub_ai_response, {:error, :timeout})

    assert {:error, :timeout} =
             ChatService.ask(scope, nil, "Pertanyaan uji", provider: StubProvider)

    assert ChatService.format_error(:timeout) =~ "timeout"
    assert ChatService.format_error(:missing_api_key) =~ "GEMINI_API_KEY"
  end
end
