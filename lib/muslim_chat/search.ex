defmodule MuslimChat.Search do
  @moduledoc """
  Mesin pencarian Knowledge Base berbasis PostgreSQL Full-Text Search (`tsvector` + GIN index)
  serta validasi ID referensi untuk pipeline RAG.

  ATURAN WAJIB:
  - Hanya mengembalikan dokumen dari sumber dengan `verification_status == "verified"`.
  - Validasi ID referensi menolak setiap ID yang tidak ada di hasil pencarian / database terverifikasi.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.{DocumentChunk, IslamicDocument}

  @category_keywords %{
    "quran" => ~w(quran al-quran al-qur'an surah surat ayat mushaf juz ikhlas fatihah baqarah),
    "hadith" =>
      ~w(hadis hadits sunnah shahih sahih bukhari muslim tirmidzi dawud nasai majah perawi sanad),
    "tafsir" =>
      ~w(tafsir mufasir asbabun nuzul ibnu katsir thabari qurtubi qurthubi misbah kemenag),
    "fiqh" =>
      ~w(fikih fiqih shalat sholat wudhu puasa zakat haji umrah thaharah halal haram jual beli muamalah nikah waris qurban aqiqah jenazah mazhab hanafi maliki syafii hanbali hukum batal),
    "aqidah" => ~w(akidah aqidah tauhid iman rukun islam malaikat rasul kitab qada qadar kiamat),
    "akhlak" =>
      ~w(akhlak adab orang tua guru silaturahmi sedekah sabar syukur amanah jujur bohong lisan),
    "sejarah" =>
      ~w(sejarah sirah nabi sahabat khulafaur rasyidin abu bakar umar utsman ali ulama),
    "doa" => ~w(doa dzikir zikir wirid pagi petang tidur makan rumah perlindungan ampunan)
  }

  @doc """
  Mendeteksi kategori ilmu Islam yang relevan berdasarkan kata kunci pertanyaan pengguna.
  """
  def detect_categories(query) when is_binary(query) do
    normalized =
      query
      |> String.downcase()
      |> String.replace(~r/[^\p{L}\p{N}\s'-]/u, " ")

    tokens = String.split(normalized, ~r/\s+/, trim: true)

    matched =
      @category_keywords
      |> Enum.filter(fn {_cat, words} ->
        Enum.any?(words, fn kw ->
          String.contains?(normalized, kw) or kw in tokens
        end)
      end)
      |> Enum.map(&elem(&1, 0))

    matched
  end

  def detect_categories(_), do: []

  @doc """
  Mencari potongan referensi terverifikasi di PostgreSQL menggunakan FTS (`search_vector`)
  dengan fallback token `ILIKE` untuk istilah transliterasi spesifik.
  """
  def search_verified(query, opts \\ []) when is_binary(query) do
    limit = Keyword.get(opts, :limit, 6)
    categories = Keyword.get(opts, :categories, [])
    trimmed = String.trim(query)

    if trimmed == "" do
      []
    else
      fts_results = run_fts_search(trimmed, categories, limit)

      if length(fts_results) >= 2 do
        fts_results
      else
        fallback = run_token_ilike_search(trimmed, categories, limit)

        (fts_results ++ fallback)
        |> Enum.uniq_by(& &1.document.id)
        |> Enum.take(limit)
      end
    end
  end

  defp run_fts_search(query, categories, limit) do
    ts_query_str = build_or_tsquery(query)

    if ts_query_str == "" do
      []
    else
      base =
        from c in DocumentChunk,
          join: d in assoc(c, :document),
          join: s in assoc(d, :source),
          where: s.verification_status == "verified",
          where: fragment("? @@ to_tsquery('simple', ?)", c.search_vector, ^ts_query_str),
          order_by: [
            desc: fragment("ts_rank(?, to_tsquery('simple', ?))", c.search_vector, ^ts_query_str)
          ],
          preload: [document: {d, source: s}],
          limit: ^limit

      base =
        case categories do
          [_ | _] -> from([c, d, s] in base, where: d.category in ^categories)
          _ -> base
        end

      base
      |> Repo.all()
      |> Enum.uniq_by(& &1.document.id)
      |> Enum.map(&format_result/1)
    end
  end

  defp run_token_ilike_search(query, categories, limit) do
    tokens =
      query
      |> extract_search_tokens()
      |> Enum.take(6)

    if tokens == [] do
      []
    else
      dynamic_cond =
        Enum.reduce(tokens, false, fn token, acc ->
          pattern = "%#{escape_like(token)}%"

          if acc == false do
            dynamic([c, d], ilike(c.search_content, ^pattern) or ilike(d.title, ^pattern))
          else
            dynamic(
              [c, d],
              ^acc or ilike(c.search_content, ^pattern) or ilike(d.title, ^pattern)
            )
          end
        end)

      base =
        from c in DocumentChunk,
          join: d in assoc(c, :document),
          join: s in assoc(d, :source),
          where: s.verification_status == "verified",
          where: ^dynamic_cond,
          preload: [document: {d, source: s}],
          limit: ^limit

      base =
        case categories do
          [_ | _] -> from([c, d, s] in base, where: d.category in ^categories)
          _ -> base
        end

      base
      |> Repo.all()
      |> Enum.uniq_by(& &1.document.id)
      |> Enum.map(&format_result/1)
    end
  end

  @doc """
  Memvalidasi daftar ID referensi yang diklaim oleh AI terhadap dokumen terverifikasi di PostgreSQL
  maupun kandidat hasil retrieval RAG. ID yang tidak valid / tidak terverifikasi akan ditolak.
  """
  def validate_reference_ids(claimed_ids, retrieved_results) when is_list(claimed_ids) do
    allowed_map =
      retrieved_results
      |> Enum.map(fn item -> {item.document_id, item} end)
      |> Map.new()

    claimed_ids
    |> Enum.map(&parse_int/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.filter(fn id ->
      Map.has_key?(allowed_map, id) or verified_document_exists?(id)
    end)
    |> Enum.map(fn id ->
      case Map.get(allowed_map, id) do
        nil -> load_verified_reference(id)
        found -> found
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  def validate_reference_ids(_, _), do: []

  defp verified_document_exists?(id) do
    Repo.exists?(
      from d in IslamicDocument,
        join: s in assoc(d, :source),
        where: d.id == ^id and s.verification_status == "verified"
    )
  end

  defp load_verified_reference(id) do
    case Repo.one(
           from d in IslamicDocument,
             join: s in assoc(d, :source),
             where: d.id == ^id and s.verification_status == "verified",
             preload: [source: s]
         ) do
      nil -> nil
      doc -> format_document(doc, doc.translation_id || doc.title)
    end
  end

  defp format_result(%DocumentChunk{document: doc} = chunk) do
    format_document(doc, chunk.chunk_content)
  end

  defp format_document(%IslamicDocument{source: source} = doc, snippet) do
    %{
      document_id: doc.id,
      category: doc.category,
      title: doc.title,
      reference_number: doc.reference_number,
      chapter: doc.chapter,
      narrator: doc.narrator,
      hadith_grade: doc.hadith_grade,
      grading_scholar: doc.grading_scholar,
      content_arabic: doc.content_arabic,
      transliteration: doc.transliteration,
      translation_id: doc.translation_id,
      snippet: snippet,
      source_name: source.source_name,
      source_type: source.source_type,
      author: source.author,
      edition: source.edition,
      verification_status: source.verification_status,
      document: doc
    }
  end

  defp build_or_tsquery(query) do
    query
    |> extract_search_tokens()
    |> Enum.map(&"#{&1}:*")
    |> Enum.join(" | ")
  end

  defp extract_search_tokens(query) do
    stopwords =
      MapSet.new(
        ~w(apa bagaimana kapan siapa dimana mengapa kenapa yang dan di ke dari untuk dengan pada adalah ini itu tentang cara saja)
      )

    query
    |> String.downcase()
    |> String.replace(~r/[^\p{L}\p{N}\s]/u, " ")
    |> String.split(~r/\s+/, trim: true)
    |> Enum.reject(&(String.length(&1) < 2 or MapSet.member?(stopwords, &1)))
    |> Enum.uniq()
  end

  defp parse_int(val) when is_integer(val), do: val

  defp parse_int(val) when is_binary(val) do
    case Integer.parse(String.trim(val)) do
      {num, ""} -> num
      _ -> nil
    end
  end

  defp parse_int(_), do: nil

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
