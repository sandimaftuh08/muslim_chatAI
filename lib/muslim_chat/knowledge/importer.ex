defmodule MuslimChat.Knowledge.Importer do
  @moduledoc """
  Importer dataset referensi Islam dalam format JSON dan CSV.
  Semua sumber baru otomatis berstatus `"unverified"` sampai divalidasi oleh admin.
  """

  alias MuslimChat.Knowledge
  alias MuslimChat.Knowledge.{IslamicDocument, IslamicSource}

  NimbleCSV.define(CSVParser, separator: ",", escape: "\"")

  @max_file_bytes 5 * 1024 * 1024
  @allowed_mime_types ~w(application/json text/csv text/plain application/vnd.ms-excel)

  def max_file_bytes, do: @max_file_bytes
  def allowed_mime_types, do: @allowed_mime_types

  def validate_upload_metadata(filename, mime_type, byte_size) do
    ext = filename |> Path.extname() |> String.downcase()

    cond do
      byte_size > @max_file_bytes ->
        {:error, "Ukuran file melebihi batas maksimal 5 MB."}

      ext not in [".json", ".csv"] ->
        {:error, "Ekstensi file wajib .json atau .csv."}

      mime_type not in @allowed_mime_types ->
        {:error, "Tipe MIME file tidak diizinkan (#{mime_type})."}

      true ->
        :ok
    end
  end

  @doc """
  Mengimpor dataset JSON berisi `source` dan `documents`.
  """
  def import_json(raw_json) when is_binary(raw_json) do
    with {:ok, payload} <- Jason.decode(raw_json),
         {:ok, source_attrs} <- extract_source_attrs(payload),
         {:ok, source} <- ensure_unverified_source(source_attrs),
         docs when is_list(docs) <- Map.get(payload, "documents", []) do
      insert_documents(source, docs)
    else
      {:error, %Jason.DecodeError{}} -> {:error, "Format JSON tidak valid."}
      {:error, reason} -> {:error, reason}
      _ -> {:error, "Struktur JSON harus memiliki objek `source` dan array `documents`."}
    end
  end

  @doc """
  Mengimpor dataset CSV untuk `source` tertentu.
  Header yang didukung: `category,title,content_arabic,transliteration,translation_id,reference_number,chapter,narrator,hadith_grade,grading_scholar`
  """
  def import_csv(raw_csv, source_attrs) when is_binary(raw_csv) and is_map(source_attrs) do
    rows = CSVParser.parse_string(raw_csv, skip_headers: false)

    case rows do
      [headers | data_rows] when data_rows != [] ->
        normalized_headers = Enum.map(headers, &(&1 |> String.trim() |> String.downcase()))

        with {:ok, source} <- ensure_unverified_source(source_attrs) do
          docs =
            Enum.map(data_rows, fn cols ->
              normalized_headers
              |> Enum.zip(cols)
              |> Map.new()
            end)

          insert_documents(source, docs)
        end

      _ ->
        {:error, "CSV kosong atau tidak memiliki baris data setelah header."}
    end
  rescue
    _ -> {:error, "Format CSV tidak valid."}
  end

  defp extract_source_attrs(%{"source" => source}) when is_map(source), do: {:ok, source}
  defp extract_source_attrs(_), do: {:error, "Objek `source` tidak ditemukan di JSON."}

  defp ensure_unverified_source(attrs) do
    # Sumber hasil import selalu mulai dari "unverified" sampai diverifikasi admin
    cleaned =
      attrs
      |> Map.new(fn {k, v} -> {to_string(k), v} end)
      |> Map.put("verification_status", "unverified")

    if cleaned["source_name"] in [nil, ""] or
         cleaned["source_type"] not in IslamicSource.source_types() do
      {:error, "Metadata sumber wajib memiliki `source_name` dan `source_type` yang valid."}
    else
      Knowledge.create_source(cleaned)
    end
  end

  defp insert_documents(source, docs) do
    results =
      Enum.reduce(docs, %{imported: 0, errors: []}, fn doc_attrs, acc ->
        attrs =
          doc_attrs
          |> Map.new(fn {k, v} -> {to_string(k), v} end)
          |> Map.put("source_id", source.id)
          |> Map.put_new("category", source.source_type)

        if attrs["category"] in IslamicDocument.categories() do
          case Knowledge.create_document(attrs) do
            {:ok, _doc} -> %{acc | imported: acc.imported + 1}
            {:error, cs} -> %{acc | errors: [inspect(cs.errors) | acc.errors]}
          end
        else
          %{acc | errors: ["Kategori tidak valid: #{inspect(attrs["category"])}" | acc.errors]}
        end
      end)

    {:ok, Map.put(results, :source, source)}
  end
end
