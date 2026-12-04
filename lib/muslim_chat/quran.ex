defmodule MuslimChat.Quran do
  @moduledoc """
  Context Al-Qur'an: daftar 114 surah, pencarian surah/ayat, tafsir terkait, dan bookmark ayat.
  Hanya menampilkan teks ayat & terjemahan dari sumber berstatus `"verified"`.
  """

  import Ecto.Query, warn: false
  alias MuslimChat.Repo
  alias MuslimChat.Knowledge.IslamicDocument
  alias MuslimChat.Quran.Surahs
  alias MuslimChat.Search

  def list_surahs(query \\ ""), do: Surahs.search(query)
  def get_surah(number), do: Surahs.get(number)

  def list_verses_for_surah(surah_number) when is_integer(surah_number) do
    prefix = "#{surah_number}:%"

    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where: s.verification_status == "verified" and d.category == "quran",
      where:
        like(d.reference_number, ^prefix) or
          fragment("(?->>'surah_number')::int = ?", d.metadata, ^surah_number),
      order_by: [asc: d.id],
      preload: [source: s]
    )
    |> Repo.all()
  end

  def search_verses(query) when is_binary(query) do
    Search.search_verified(query, categories: ["quran"], limit: 25)
  end

  def list_tafsir_for_surah(surah_number) when is_integer(surah_number) do
    prefix = "#{surah_number}:%"

    from(d in IslamicDocument,
      join: s in assoc(d, :source),
      where: s.verification_status == "verified" and d.category == "tafsir",
      where:
        like(d.reference_number, ^prefix) or
          fragment("(?->>'surah_number')::int = ?", d.metadata, ^surah_number),
      order_by: [asc: d.id],
      preload: [source: s]
    )
    |> Repo.all()
  end

  def count_verified_verses do
    Repo.aggregate(
      from(d in IslamicDocument,
        join: s in assoc(d, :source),
        where: s.verification_status == "verified" and d.category == "quran"
      ),
      :count,
      :id
    )
  end
end
