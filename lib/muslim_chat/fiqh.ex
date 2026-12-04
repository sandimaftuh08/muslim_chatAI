defmodule MuslimChat.Fiqh do
  @moduledoc """
  Context Panduan Ibadah, Fikih, Akidah, Akhlak, dan Sejarah Islam dari sumber terverifikasi.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.IslamicDocument

  @categories ~w(fiqh aqidah akhlak sejarah)

  def categories, do: @categories

  def list_guides(opts \\ []) do
    category = Keyword.get(opts, :category, "") |> String.trim()
    query = Keyword.get(opts, :query, "") |> String.trim()

    base =
      from(d in IslamicDocument,
        join: s in assoc(d, :source),
        where: s.verification_status == "verified" and d.category in ^@categories,
        order_by: [asc: d.category, asc: d.id],
        preload: [source: s]
      )

    base =
      if category != "" and category in @categories do
        from([d, s] in base, where: d.category == ^category)
      else
        base
      end

    base =
      if query != "" do
        pattern = "%#{escape_like(query)}%"

        from([d, s] in base,
          where:
            ilike(d.title, ^pattern) or ilike(d.translation_id, ^pattern) or
              ilike(d.chapter, ^pattern)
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
