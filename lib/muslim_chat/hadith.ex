defmodule MuslimChat.Hadith do
  @moduledoc """
  Context Hadis: daftar kitab hadis terverifikasi, filter berdasarkan kitab/tema,
  pencarian hadis, detail sanad/perawi/derajat, serta hadis terkait.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.{IslamicDocument, IslamicSource}

  def list_books do
    from(s in IslamicSource,
      where: s.verification_status == "verified" and s.source_type == "hadith",
      order_by: [asc: s.source_name]
    )
    |> Repo.all()
  end

  def list_hadiths(opts \\ []) do
    query = Keyword.get(opts, :query, "") |> String.trim()
    book = Keyword.get(opts, :book, "") |> String.trim()
    theme = Keyword.get(opts, :theme, "") |> String.trim()

    base =
      from(d in IslamicDocument,
        join: s in assoc(d, :source),
        where: s.verification_status == "verified" and d.category == "hadith",
        order_by: [asc: d.id],
        preload: [source: s]
      )

    base =
      if book != "" do
        from([d, s] in base, where: s.source_name == ^book)
      else
        base
      end

    base =
      if theme != "" do
        pattern = "%#{escape_like(theme)}%"
        from([d, s] in base, where: ilike(d.chapter, ^pattern) or ilike(d.title, ^pattern))
      else
        base
      end

    base =
      if query != "" do
        pattern = "%#{escape_like(query)}%"

        from([d, s] in base,
          where:
            ilike(d.title, ^pattern) or ilike(d.translation_id, ^pattern) or
              ilike(d.narrator, ^pattern) or ilike(d.reference_number, ^pattern) or
              ilike(d.chapter, ^pattern)
        )
      else
        base
      end

    Repo.all(base)
  end

  def get_verified_hadith(id) do
    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where: d.id == ^id and d.category == "hadith" and s.verification_status == "verified",
      preload: [source: s]
    )
    |> Repo.one()
  end

  def related_hadiths(%IslamicDocument{} = hadith, limit \\ 4) do
    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where:
        d.id != ^hadith.id and d.category == "hadith" and s.verification_status == "verified",
      where: d.chapter == ^hadith.chapter or d.source_id == ^hadith.source_id,
      limit: ^limit,
      preload: [source: s]
    )
    |> Repo.all()
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
