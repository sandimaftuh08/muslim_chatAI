defmodule MuslimChat.Duas do
  @moduledoc """
  Context Doa dan Dzikir: pengelompokan kategori doa sehari-hari, dzikir pagi/petang,
  dzikir dan doa setelah shalat, serta pencarian berdasarkan judul atau arti.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.IslamicDocument

  @categories [
    {"semua", "Semua Kategori"},
    {"doa_sehari_hari", "Doa Sehari-hari"},
    {"doa_setelah_shalat", "Doa Setelah Shalat"},
    {"doa_sebelum_tidur", "Doa Sebelum Tidur"},
    {"doa_bangun_tidur", "Doa Bangun Tidur"},
    {"doa_rumah", "Doa Masuk & Keluar Rumah"},
    {"doa_makan", "Doa Makan"},
    {"dzikir_pagi", "Dzikir Pagi"},
    {"dzikir_petang", "Dzikir Petang"},
    {"dzikir_setelah_shalat", "Dzikir Setelah Shalat"}
  ]

  def categories, do: @categories

  def list_duas(opts \\ []) do
    category = Keyword.get(opts, :category, "semua") |> String.trim()
    query = Keyword.get(opts, :query, "") |> String.trim()

    base =
      from(d in IslamicDocument,
        join: s in assoc(d, :source),
        where: s.verification_status == "verified" and d.category == "doa",
        order_by: [asc: d.id],
        preload: [source: s]
      )

    base =
      if category not in ["", "semua"] do
        from([d, s] in base,
          where:
            fragment("?->>'dua_category' = ?", d.metadata, ^category) or
              d.chapter == ^category
        )
      else
        base
      end

    base =
      if query != "" do
        pattern = "%#{escape_like(query)}%"

        from([d, s] in base,
          where:
            ilike(d.title, ^pattern) or ilike(d.translation_id, ^pattern) or
              ilike(d.transliteration, ^pattern)
        )
      else
        base
      end

    Repo.all(base)
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
