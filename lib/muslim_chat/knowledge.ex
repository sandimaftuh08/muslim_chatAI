defmodule MuslimChat.Knowledge do
  @moduledoc """
  Context untuk manajemen Knowledge Base Islam: sumber kitab/dataset (`islamic_sources`),
  dokumen/dalil (`islamic_documents`), potongan indeks FTS (`document_chunks`),
  dan bookmark ayat Al-Qur'an (`quran_bookmarks`).
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Accounts.Scope

  alias MuslimChat.Knowledge.{
    DocumentChunk,
    IslamicDocument,
    IslamicSource,
    QuranBookmark
  }

  ## Islamic Sources

  def list_sources(opts \\ []) do
    status = Keyword.get(opts, :verification_status)
    type = Keyword.get(opts, :source_type)

    base = from(s in IslamicSource, order_by: [desc: s.inserted_at, asc: s.source_name])

    base
    |> maybe_filter(:verification_status, status)
    |> maybe_filter(:source_type, type)
    |> Repo.all()
  end

  def get_source!(id), do: Repo.get!(IslamicSource, id)
  def get_source(id), do: Repo.get(IslamicSource, id)

  def create_source(attrs) do
    %IslamicSource{}
    |> IslamicSource.changeset(attrs)
    |> Repo.insert()
  end

  def update_source(%IslamicSource{} = source, attrs) do
    source
    |> IslamicSource.changeset(attrs)
    |> Repo.update()
  end

  def set_source_verification(%IslamicSource{} = source, status)
      when status in ["unverified", "verified", "rejected"] do
    source
    |> IslamicSource.verification_changeset(status)
    |> Repo.update()
  end

  def delete_source(%IslamicSource{} = source) do
    Repo.delete(source)
  end

  def change_source(%IslamicSource{} = source, attrs \\ %{}) do
    IslamicSource.changeset(source, attrs)
  end

  def source_stats do
    rows =
      from(s in IslamicSource,
        group_by: s.verification_status,
        select: {s.verification_status, count(s.id)}
      )
      |> Repo.all()
      |> Map.new()

    %{
      verified: Map.get(rows, "verified", 0),
      unverified: Map.get(rows, "unverified", 0),
      rejected: Map.get(rows, "rejected", 0),
      total: Enum.sum(Map.values(rows))
    }
  end

  ## Islamic Documents & Chunks

  def list_documents(opts \\ []) do
    category = Keyword.get(opts, :category)
    source_id = Keyword.get(opts, :source_id)
    only_verified = Keyword.get(opts, :only_verified, false)
    limit = Keyword.get(opts, :limit, 200)

    base =
      from d in IslamicDocument,
        join: s in assoc(d, :source),
        preload: [source: s],
        order_by: [asc: d.id],
        limit: ^limit

    base =
      if only_verified do
        from([d, s] in base, where: s.verification_status == "verified")
      else
        base
      end

    base
    |> maybe_filter_doc(:category, category)
    |> maybe_filter_doc(:source_id, source_id)
    |> Repo.all()
  end

  def get_document!(id) do
    Repo.get!(IslamicDocument, id) |> Repo.preload(:source)
  end

  def get_verified_document(id) do
    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where: d.id == ^id and s.verification_status == "verified",
      preload: [source: s]
    )
    |> Repo.one()
  end

  def create_document(attrs) do
    Repo.transact(fn ->
      with {:ok, doc} <- %IslamicDocument{} |> IslamicDocument.changeset(attrs) |> Repo.insert(),
           {:ok, _chunks} <- rebuild_chunks(doc) do
        {:ok, Repo.preload(doc, :source)}
      end
    end)
  end

  def update_document(%IslamicDocument{} = doc, attrs) do
    Repo.transact(fn ->
      with {:ok, doc} <- doc |> IslamicDocument.changeset(attrs) |> Repo.update(),
           {:ok, _chunks} <- rebuild_chunks(doc) do
        {:ok, Repo.preload(doc, :source)}
      end
    end)
  end

  def delete_document(%IslamicDocument{} = doc) do
    Repo.delete(doc)
  end

  def change_document(%IslamicDocument{} = doc, attrs \\ %{}) do
    IslamicDocument.changeset(doc, attrs)
  end

  def count_documents do
    Repo.aggregate(IslamicDocument, :count, :id)
  end

  def count_verified_documents_by_category do
    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where: s.verification_status == "verified",
      group_by: d.category,
      select: {d.category, count(d.id)}
    )
    |> Repo.all()
    |> Map.new()
  end

  @doc """
  Membangun ulang potongan dokumen (`document_chunks`) untuk indeks FTS PostgreSQL.
  """
  def rebuild_chunks(%IslamicDocument{} = doc) do
    Repo.delete_all(from c in DocumentChunk, where: c.document_id == ^doc.id)

    search_text = build_search_content(doc)
    chunks = chunk_text(build_chunk_display(doc), 1200)

    inserted =
      Enum.map(chunks, fn chunk_body ->
        %DocumentChunk{document_id: doc.id}
        |> DocumentChunk.changeset(%{
          chunk_content: chunk_body,
          search_content: search_text
        })
        |> Repo.insert!()
      end)

    {:ok, inserted}
  end

  defp build_chunk_display(%IslamicDocument{} = doc) do
    [
      doc.title,
      doc.reference_number && "Referensi: #{doc.reference_number}",
      doc.chapter && "Bab: #{doc.chapter}",
      doc.narrator && "Perawi: #{doc.narrator}",
      doc.hadith_grade && "Derajat: #{doc.hadith_grade}",
      doc.grading_scholar && "Penilai: #{doc.grading_scholar}",
      doc.content_arabic,
      doc.transliteration,
      doc.translation_id
    ]
    |> Enum.reject(&(&1 in [nil, ""]))
    |> Enum.join("\n")
  end

  defp build_search_content(%IslamicDocument{} = doc) do
    meta_values =
      case doc.metadata do
        m when is_map(m) ->
          m |> Map.values() |> Enum.filter(&is_binary/1)

        _ ->
          []
      end

    ([
       doc.category,
       doc.title,
       doc.reference_number,
       doc.chapter,
       doc.narrator,
       doc.hadith_grade,
       doc.grading_scholar,
       doc.transliteration,
       doc.translation_id,
       doc.content_arabic
     ] ++ meta_values)
    |> Enum.reject(&(&1 in [nil, ""]))
    |> Enum.join(" ")
  end

  defp chunk_text("", _max_len), do: [""]

  defp chunk_text(text, max_len) when byte_size(text) <= max_len, do: [text]

  defp chunk_text(text, max_len) do
    text
    |> String.codepoints()
    |> Enum.chunk_every(max_len)
    |> Enum.map(&Enum.join/1)
  end

  ## Quran Bookmarks

  def list_bookmarked_document_ids(%Scope{user: %{id: user_id}}) do
    from(b in QuranBookmark, where: b.user_id == ^user_id, select: b.document_id)
    |> Repo.all()
    |> MapSet.new()
  end

  def list_bookmarked_document_ids(_), do: MapSet.new()

  def toggle_bookmark(%Scope{user: %{id: user_id}}, document_id) do
    case Repo.get_by(QuranBookmark, user_id: user_id, document_id: document_id) do
      nil ->
        %QuranBookmark{user_id: user_id, document_id: document_id}
        |> QuranBookmark.changeset(%{})
        |> Repo.insert()
        |> case do
          {:ok, _} -> {:ok, :bookmarked}
          err -> err
        end

      existing ->
        Repo.delete(existing)
        {:ok, :removed}
    end
  end

  def toggle_bookmark(_, _), do: {:error, :unauthenticated}

  defp maybe_filter(query, _field, nil), do: query
  defp maybe_filter(query, _field, ""), do: query
  defp maybe_filter(query, field, value), do: from(s in query, where: field(s, ^field) == ^value)

  defp maybe_filter_doc(query, _field, nil), do: query
  defp maybe_filter_doc(query, _field, ""), do: query

  defp maybe_filter_doc(query, field, value),
    do: from(d in query, where: field(d, ^field) == ^value)
end
