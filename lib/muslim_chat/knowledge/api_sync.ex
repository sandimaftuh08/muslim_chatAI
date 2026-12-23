defmodule MuslimChat.Knowledge.ApiSync do
  @moduledoc """
  Layanan sinkronisasi Knowledge Base Islam menggunakan library `Req` dari API publik
  yang jelas sumber, edisi, dan lisensinya:
  - Al-Qur'an 114 Surah (6.236 ayat + Arab + Latin + Terjemahan Kemenag RI + Audio): EQuran.id API v2
  - Tafsir Kemenag RI 114 Surah: EQuran.id API v2
  - Doa & Dzikir Harian (227 entri): EQuran.id Doa API
  - Kitab-kitab Hadis Utama (Bukhari, Muslim, Abu Dawud, Tirmidzi, Nasa'i, Ibnu Majah, Muwatta Malik):
    fawazahmed0/hadith-api via jsDelivr CDN (edisi `ind-*` & `ara-*` beserta `grades` ulama).
  """

  import Ecto.Query, warn: false
  require Logger

  alias MuslimChat.Knowledge
  alias MuslimChat.Knowledge.{DocumentChunk, IslamicDocument, IslamicSource}
  alias MuslimChat.Repo

  @equran_base "https://equran.id/api/v2"
  @equran_doa_url "https://equran.id/api/doa"
  @hadith_cdn_base "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions"

  @hadith_books %{
    "bukhari" => %{
      source_name: "Sahih Bukhari",
      author: "Imam Muhammad bin Ismail Al-Bukhari",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-bukhari & ara-bukhari (v1)",
      default_grade: "Sahih",
      default_scholar: "Imam Al-Bukhari"
    },
    "muslim" => %{
      source_name: "Sahih Muslim",
      author: "Imam Muslim bin Al-Hajjaj An-Naisaburi",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-muslim & ara-muslim (v1)",
      default_grade: "Sahih",
      default_scholar: "Imam Muslim"
    },
    "abudawud" => %{
      source_name: "Sunan Abu Dawud",
      author: "Imam Abu Dawud Sulaiman bin Al-Asy'ats",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-abudawud & ara-abudawud (v1)",
      default_grade: nil,
      default_scholar: nil
    },
    "tirmidhi" => %{
      source_name: "Jami' at-Tirmidzi",
      author: "Imam Muhammad bin Isa At-Tirmidzi",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-tirmidhi & ara-tirmidhi (v1)",
      default_grade: nil,
      default_scholar: nil
    },
    "nasai" => %{
      source_name: "Sunan An-Nasa'i",
      author: "Imam Ahmad bin Syu'aib An-Nasa'i",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-nasai & ara-nasai (v1)",
      default_grade: nil,
      default_scholar: nil
    },
    "ibnmajah" => %{
      source_name: "Sunan Ibnu Majah",
      author: "Imam Muhammad bin Yazid Ibnu Majah",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-ibnmajah & ara-ibnmajah (v1)",
      default_grade: nil,
      default_scholar: nil
    },
    "malik" => %{
      source_name: "Muwatta Imam Malik",
      author: "Imam Malik bin Anas",
      publisher: "fawazahmed0/hadith-api (Terjemahan Indonesia)",
      edition: "ind-malik & ara-malik (v1)",
      default_grade: nil,
      default_scholar: nil
    }
  }

  def available_hadith_books, do: Map.keys(@hadith_books) |> Enum.sort()
  def hadith_book_info(slug), do: Map.get(@hadith_books, slug)

  @doc """
  Sinkronisasi Al-Qur'an lengkap (surah 1..114) dari EQuran.id API v2.
  Opsi:
  - `:surahs` - daftar nomor surah (default `1..114`)
  - `:verification_status` - status sumber (default `"verified"` untuk dataset resmi Kemenag RI)
  - `:req_options` - opsi Req (berguna untuk `Req.Test` stub)
  """
  def sync_quran(opts \\ []) do
    surah_numbers = Keyword.get(opts, :surahs, Enum.to_list(1..114))
    status = Keyword.get(opts, :verification_status, "verified")
    req_opts = Keyword.get(opts, :req_options, [])

    source =
      ensure_source(%{
        source_name: "Al-Qur'an dan Terjemahannya (Kementerian Agama RI)",
        source_type: "quran",
        author: "Lajnah Pentashihan Mushaf Al-Qur'an",
        publisher: "Kementerian Agama Republik Indonesia (via EQuran.id API v2)",
        edition: "EQuran.id v2 / Kemenag RI",
        source_url: "https://equran.id/apidev/v2",
        license_information:
          "API publik EQuran.id v2 dengan sumber terjemahan resmi Kementerian Agama RI. Disertai atribusi sumber.",
        verification_status: status
      })

    existing_refs = load_existing_refs(source.id, "quran")

    results =
      surah_numbers
      |> Task.async_stream(
        fn num -> fetch_quran_surah(num, req_opts) end,
        max_concurrency: 6,
        timeout: 60_000,
        ordered: true
      )
      |> Enum.reduce(%{inserted: 0, skipped: 0, errors: []}, fn
        {:ok, {:ok, surah_data}}, acc ->
          docs = build_quran_docs(source.id, surah_data)
          {ins, skip} = insert_new_documents_batch(docs, existing_refs)
          %{acc | inserted: acc.inserted + ins, skipped: acc.skipped + skip}

        {:ok, {:error, reason}}, acc ->
          %{acc | errors: [reason | acc.errors]}

        {:exit, reason}, acc ->
          %{acc | errors: [inspect(reason) | acc.errors]}
      end)

    {:ok, Map.put(results, :source, source)}
  end

  @doc """
  Sinkronisasi Tafsir Kementerian Agama RI (surah 1..114) dari EQuran.id API v2.
  """
  def sync_tafsir(opts \\ []) do
    surah_numbers = Keyword.get(opts, :surahs, Enum.to_list(1..114))
    status = Keyword.get(opts, :verification_status, "verified")
    req_opts = Keyword.get(opts, :req_options, [])

    source =
      ensure_source(%{
        source_name: "Tafsir Tahlili Kementerian Agama RI",
        source_type: "tafsir",
        author: "Tim Lajnah Pentashihan Mushaf Al-Qur'an Kemenag RI",
        publisher: "Kementerian Agama Republik Indonesia (via EQuran.id API v2)",
        edition: "EQuran.id v2 Tafsir Kemenag RI",
        source_url: "https://equran.id/apidev/v2",
        license_information:
          "API publik EQuran.id v2 bersumber dari Tafsir Kementerian Agama Republik Indonesia.",
        verification_status: status
      })

    existing_refs = load_existing_refs(source.id, "tafsir")

    results =
      surah_numbers
      |> Task.async_stream(
        fn num -> fetch_tafsir_surah(num, req_opts) end,
        max_concurrency: 6,
        timeout: 60_000,
        ordered: true
      )
      |> Enum.reduce(%{inserted: 0, skipped: 0, errors: []}, fn
        {:ok, {:ok, tafsir_data}}, acc ->
          docs = build_tafsir_docs(source.id, tafsir_data)
          {ins, skip} = insert_new_documents_batch(docs, existing_refs)
          %{acc | inserted: acc.inserted + ins, skipped: acc.skipped + skip}

        {:ok, {:error, reason}}, acc ->
          %{acc | errors: [reason | acc.errors]}

        {:exit, reason}, acc ->
          %{acc | errors: [inspect(reason) | acc.errors]}
      end)

    {:ok, Map.put(results, :source, source)}
  end

  @doc """
  Sinkronisasi kumpulan Doa & Dzikir harian dari EQuran.id Doa API (227 entri).
  """
  def sync_duas(opts \\ []) do
    status = Keyword.get(opts, :verification_status, "verified")
    req_opts = Keyword.get(opts, :req_options, [])

    source =
      ensure_source(%{
        source_name: "Kumpulan Doa & Dzikir Harian (EQuran.id / Hisnul Muslim)",
        source_type: "doa",
        author: "Kompilasi Doa Al-Qur'an, Hadis & Hisnul Muslim",
        publisher: "EQuran.id Open API",
        edition: "EQuran.id Doa API v1",
        source_url: "https://equran.id/api/doa",
        license_information: "API publik terbuka EQuran.id dengan atribusi sumber masing-masing doa.",
        verification_status: status
      })

    existing_refs = load_existing_refs(source.id, "doa")

    case http_get(@equran_doa_url, req_opts) do
      {:ok, %{"data" => items}} when is_list(items) ->
        docs = build_dua_docs(source.id, items)
        {ins, skip} = insert_new_documents_batch(docs, existing_refs)
        {:ok, %{source: source, inserted: ins, skipped: skip, errors: []}}

      {:ok, _} ->
        {:error, "Respons EQuran Doa API tidak sesuai format."}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Sinkronisasi kitab hadis tertentu (misalnya `"bukhari"`, `"muslim"`, `"abudawud"`, `"tirmidhi"`,
  `"nasai"`, `"ibnmajah"`, `"malik"`) menggunakan edisi Bahasa Indonesia + teks Arab.
  """
  def sync_hadith_book(book_slug, opts \\ []) when is_binary(book_slug) do
    case Map.get(@hadith_books, book_slug) do
      nil ->
        {:error, "Kitab hadis tidak dikenal: #{book_slug}"}

      meta ->
        status = Keyword.get(opts, :verification_status, "verified")
        req_opts = Keyword.get(opts, :req_options, [])

        source =
          ensure_source(%{
            source_name: meta.source_name,
            source_type: "hadith",
            author: meta.author,
            publisher: meta.publisher,
            edition: meta.edition,
            source_url: "https://github.com/fawazahmed0/hadith-api",
            license_information:
              "Dataset terbuka fawazahmed0/hadith-api (Unlicense / Public Domain) via jsDelivr CDN.",
            verification_status: status
          })

        ind_url = "#{@hadith_cdn_base}/ind-#{book_slug}.min.json"
        ara_url = "#{@hadith_cdn_base}/ara-#{book_slug}.min.json"

        with {:ok, ind_body} <- http_get(ind_url, req_opts),
             {:ok, ara_map} <- fetch_arabic_hadith_map(ara_url, req_opts) do
          existing_refs = load_existing_refs(source.id, "hadith")
          docs = build_hadith_docs(source.id, meta, ind_body, ara_map)
          {ins, skip} = insert_new_documents_batch(docs, existing_refs)
          {:ok, %{source: source, book: book_slug, inserted: ins, skipped: skip, errors: []}}
        end
    end
  end

  @doc """
  Sinkronisasi seluruh koleksi kitab hadis Bahasa Indonesia + Arab yang tersedia.
  """
  def sync_all_hadith_books(opts \\ []) do
    books = Keyword.get(opts, :books, available_hadith_books())

    results =
      Enum.map(books, fn book ->
        Logger.info("Menyinkronkan kitab hadis: #{book}...")
        {book, sync_hadith_book(book, opts)}
      end)

    {:ok, results}
  end

  ## Private Fetchers

  defp fetch_quran_surah(num, req_opts) do
    case http_get("#{@equran_base}/surat/#{num}", req_opts) do
      {:ok, %{"data" => data}} when is_map(data) -> {:ok, data}
      {:ok, _} -> {:error, "Format surat #{num} tidak valid"}
      {:error, reason} -> {:error, "Surat #{num}: #{inspect(reason)}"}
    end
  end

  defp fetch_tafsir_surah(num, req_opts) do
    case http_get("#{@equran_base}/tafsir/#{num}", req_opts) do
      {:ok, %{"data" => data}} when is_map(data) -> {:ok, data}
      {:ok, _} -> {:error, "Format tafsir #{num} tidak valid"}
      {:error, reason} -> {:error, "Tafsir #{num}: #{inspect(reason)}"}
    end
  end

  defp fetch_arabic_hadith_map(ara_url, req_opts) do
    case http_get(ara_url, req_opts) do
      {:ok, %{"hadiths" => list}} when is_list(list) ->
        map =
          list
          |> Enum.reduce(%{}, fn h, acc ->
            num = h["hadithnumber"] || h["arabicnumber"]
            text = h["text"]
            if num && is_binary(text) && text != "", do: Map.put(acc, to_string(num), text), else: acc
          end)

        {:ok, map}

      {:ok, _} ->
        {:ok, %{}}

      {:error, reason} ->
        Logger.warning("Gagal mengambil edisi Arab hadis (#{ara_url}): #{inspect(reason)}")
        {:ok, %{}}
    end
  end

  defp http_get(url, req_opts) do
    opts =
      [
        url: url,
        receive_timeout: 60_000,
        retry: :transient,
        max_retries: 2
      ]
      |> Keyword.merge(req_opts)

    case Req.get(opts) do
      {:ok, %Req.Response{status: 200, body: body}} when is_map(body) ->
        {:ok, body}

      {:ok, %Req.Response{status: 200, body: body}} when is_binary(body) ->
        case Jason.decode(body) do
          {:ok, decoded} -> {:ok, decoded}
          _ -> {:error, "Invalid JSON from #{url}"}
        end

      {:ok, %Req.Response{status: status}} ->
        {:error, "HTTP #{status} dari #{url}"}

      {:error, reason} ->
        {:error, "Network error dari #{url}: #{inspect(reason)}"}
    end
  end

  ## Private Builders

  defp build_quran_docs(source_id, surah_data) do
    surah_num = surah_data["nomor"]
    surah_name = surah_data["namaLatin"]
    ayat_list = Map.get(surah_data, "ayat", [])

    Enum.map(ayat_list, fn ayah ->
      ayah_num = ayah["nomorAyat"]
      ref = "#{surah_num}:#{ayah_num}"
      audio_url = get_in(ayah, ["audio", "05"]) || get_in(ayah, ["audio", "01"])

      %{
        source_id: source_id,
        category: "quran",
        title: "QS. #{surah_name} Ayat #{ayah_num}",
        content_arabic: ayah["teksArab"],
        transliteration: ayah["teksLatin"],
        translation_id: ayah["teksIndonesia"],
        reference_number: ref,
        chapter: "Surah #{surah_name}",
        narrator: nil,
        hadith_grade: nil,
        grading_scholar: nil,
        metadata: %{
          "surah_number" => surah_num,
          "ayah_number" => ayah_num,
          "audio_url" => audio_url
        }
      }
    end)
  end

  defp build_tafsir_docs(source_id, tafsir_data) do
    surah_num = tafsir_data["nomor"]
    surah_name = tafsir_data["namaLatin"]
    tafsir_list = Map.get(tafsir_data, "tafsir", [])

    Enum.map(tafsir_list, fn item ->
      ayah_num = item["ayat"]
      ref = "#{surah_num}:#{ayah_num}"

      %{
        source_id: source_id,
        category: "tafsir",
        title: "Tafsir Kemenag RI — QS. #{surah_name} Ayat #{ayah_num}",
        content_arabic: nil,
        transliteration: nil,
        translation_id: item["teks"],
        reference_number: ref,
        chapter: "Surah #{surah_name}",
        narrator: nil,
        hadith_grade: nil,
        grading_scholar: nil,
        metadata: %{"surah_number" => surah_num, "ayah_number" => ayah_num}
      }
    end)
  end

  defp build_dua_docs(source_id, items) do
    Enum.map(items, fn item ->
      grup = item["grup"] || "Doa Sehari-hari"
      dua_slug = classify_dua_group(grup, item["nama"] || "")
      ref = "EQuran-Doa-#{item["id"]}"

      %{
        source_id: source_id,
        category: "doa",
        title: item["nama"] || "Doa Harian",
        content_arabic: item["ar"],
        transliteration: item["tr"],
        translation_id: format_dua_translation(item["idn"], item["tentang"]),
        reference_number: extract_dua_reference(item["tentang"], ref),
        chapter: grup,
        narrator: nil,
        hadith_grade: nil,
        grading_scholar: nil,
        metadata: %{
          "dua_category" => dua_slug,
          "equran_doa_id" => item["id"],
          "tags" => item["tag"] || []
        }
      }
    end)
  end

  defp build_hadith_docs(source_id, meta, ind_body, ara_map) do
    sections = get_in(ind_body, ["metadata", "section"]) || %{}
    hadiths = Map.get(ind_body, "hadiths", [])

    Enum.map(hadiths, fn h ->
      num_str = to_string(h["hadithnumber"] || h["arabicnumber"] || "")
      book_sec = h |> get_in(["reference", "book"]) |> to_string()
      sec_name = Map.get(sections, book_sec)
      chapter = if sec_name && sec_name != "", do: "Kitab #{book_sec}: #{sec_name}", else: "Kitab #{book_sec}"

      {grade_str, scholar_str} = extract_grades(h["grades"], meta)
      arabic_text = Map.get(ara_map, num_str)

      %{
        source_id: source_id,
        category: "hadith",
        title: "#{meta.source_name} No. #{num_str}",
        content_arabic: arabic_text,
        transliteration: nil,
        translation_id: h["text"],
        reference_number: num_str,
        chapter: chapter,
        narrator: extract_narrator(h["text"]),
        hadith_grade: grade_str,
        grading_scholar: scholar_str,
        metadata: %{
          "book_number" => get_in(h, ["reference", "book"]),
          "hadith_in_book" => get_in(h, ["reference", "hadith"]),
          "grades_raw" => h["grades"] || []
        }
      }
    end)
    |> Enum.reject(fn d -> is_nil(d.translation_id) or String.trim(d.translation_id) == "" end)
  end

  defp extract_grades(grades, meta) when is_list(grades) and grades != [] do
    grade_summary =
      grades
      |> Enum.map(& &1["grade"])
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()
      |> Enum.join(" / ")

    scholars =
      grades
      |> Enum.map(& &1["name"])
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()
      |> Enum.join(", ")

    {
      if(grade_summary == "", do: meta.default_grade, else: grade_summary),
      if(scholars == "", do: meta.default_scholar, else: scholars)
    }
  end

  defp extract_grades(_grades, meta), do: {meta.default_grade, meta.default_scholar}

  defp extract_narrator(text) when is_binary(text) do
    # Banyak terjemahan hadis Indonesia menandai perawi dalam tanda kurung siku `[...]` terakhir sebelum sabda Nabi
    case Regex.scan(~r/\[([^\]]{3,60})\]/, text) do
      matches when matches != [] ->
        matches |> List.last() |> List.last() |> String.trim()

      _ ->
        nil
    end
  end

  defp extract_narrator(_), do: nil

  defp format_dua_translation(idn, nil), do: idn || ""
  defp format_dua_translation(idn, ""), do: idn || ""
  defp format_dua_translation(idn, tentang), do: "#{idn}\n\nKeterangan: #{String.trim(tentang)}"

  defp extract_dua_reference(tentang, fallback) when is_binary(tentang) do
    first_line = tentang |> String.split("\n") |> List.first("") |> String.trim()
    if first_line != "" and String.length(first_line) <= 120, do: first_line, else: fallback
  end

  defp extract_dua_reference(_, fallback), do: fallback

  defp classify_dua_group(grup, nama) do
    text = String.downcase("#{grup} #{nama}")

    cond do
      String.contains?(text, "bangun tidur") -> "doa_bangun_tidur"
      String.contains?(text, "sebelum tidur") or String.contains?(text, "tidur") -> "doa_sebelum_tidur"
      String.contains?(text, "dzikir pagi") -> "dzikir_pagi"
      String.contains?(text, "dzikir petang") -> "dzikir_petang"
      String.contains?(text, "setelah shalat") or String.contains?(text, "sesudah shalat") -> "doa_setelah_shalat"
      String.contains?(text, "makan") -> "doa_makan"
      String.contains?(text, "rumah") -> "doa_rumah"
      true -> "doa_sehari_hari"
    end
  end

  ## Batch DB Upsert & Indexing

  defp ensure_source(attrs) do
    case Repo.get_by(IslamicSource,
           source_name: attrs.source_name,
           source_type: attrs.source_type,
           edition: attrs.edition
         ) do
      nil ->
        {:ok, source} = Knowledge.create_source(attrs)
        source

      existing ->
        if existing.verification_status != attrs.verification_status and
             attrs.verification_status == "verified" do
          {:ok, updated} = Knowledge.set_source_verification(existing, "verified")
          updated
        else
          existing
        end
    end
  end

  defp load_existing_refs(source_id, category) do
    from(d in IslamicDocument,
      where: d.source_id == ^source_id and d.category == ^category and not is_nil(d.reference_number),
      select: d.reference_number
    )
    |> Repo.all()
    |> MapSet.new()
  end

  defp insert_new_documents_batch(docs, existing_refs) do
    new_docs =
      docs
      |> Enum.uniq_by(& &1.reference_number)
      |> Enum.reject(fn d ->
        d.reference_number && MapSet.member?(existing_refs, d.reference_number)
      end)

    skipped = length(docs) - length(new_docs)

    if new_docs == [] do
      {0, skipped}
    else
      now = DateTime.utc_now(:second)

      inserted_count =
        new_docs
        |> Enum.chunk_every(400)
        |> Enum.reduce(0, fn chunk, total ->
          doc_rows =
            Enum.map(chunk, fn d ->
              d
              |> Map.put(:inserted_at, now)
              |> Map.put(:updated_at, now)
            end)

          {_count, inserted_docs} =
            Repo.insert_all(IslamicDocument, doc_rows, returning: [:id, :category, :title, :reference_number, :chapter, :narrator, :hadith_grade, :grading_scholar, :content_arabic, :transliteration, :translation_id])

          chunk_rows =
            Enum.map(inserted_docs, fn doc ->
              %{
                document_id: doc.id,
                chunk_content: build_chunk_display(doc),
                search_content: build_search_content(doc),
                embedding_metadata: %{},
                inserted_at: now
              }
            end)

          Repo.insert_all(DocumentChunk, chunk_rows)
          total + length(inserted_docs)
        end)

      {inserted_count, skipped}
    end
  end

  defp build_chunk_display(doc) do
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

  defp build_search_content(doc) do
    [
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
    ]
    |> Enum.reject(&(&1 in [nil, ""]))
    |> Enum.join(" ")
    |> String.slice(0, 8000)
  end
end
