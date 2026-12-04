defmodule MuslimChat.Tafsir do
  @moduledoc """
  Context Tafsir Al-Qur'an: menampilkan dan membandingkan tafsir terverifikasi
  (Ibnu Katsir, Ath-Thabari, Al-Qurthubi, Al-Misbah, Kemenag RI bila sudah diimpor & diverifikasi).
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.{IslamicDocument, IslamicSource}

  def list_sources do
    from(s in IslamicSource,
      where: s.verification_status == "verified" and s.source_type == "tafsir",
      order_by: [asc: s.source_name]
    )
    |> Repo.all()
  end

  def list_tafsirs(opts \\ []) do
    query = Keyword.get(opts, :query, "") |> String.trim()
    source_name = Keyword.get(opts, :source_name, "") |> String.trim()

    base =
      from(d in IslamicDocument,
        join: s in assoc(d, :source),
        where: s.verification_status == "verified" and d.category == "tafsir",
        order_by: [asc: d.reference_number, asc: d.id],
        preload: [source: s]
      )

    base =
      if source_name != "" do
        from([d, s] in base, where: s.source_name == ^source_name)
      else
        base
      end

    base =
      if query != "" do
        pattern = "%#{escape_like(query)}%"

        from([d, s] in base,
          where:
            ilike(d.title, ^pattern) or ilike(d.translation_id, ^pattern) or
              ilike(d.reference_number, ^pattern) or ilike(d.chapter, ^pattern)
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
