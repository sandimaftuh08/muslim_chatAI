defmodule Mix.Tasks.MuslimChat.SyncKnowledge do
  use Mix.Task

  @shortdoc "Sinkronisasi Al-Qur'an, Tafsir Kemenag RI, Doa & Kitab Hadis dari API publik"

  @moduledoc """
  Menarik dataset resmi/terbuka ke PostgreSQL:

      mix muslim_chat.sync_knowledge --all
      mix muslim_chat.sync_knowledge --quran --tafsir --doa
      mix muslim_chat.sync_knowledge --hadith bukhari,muslim,abudawud,tirmidhi,nasai,ibnmajah,malik
  """

  alias MuslimChat.Knowledge.ApiSync

  @impl true
  def run(args) do
    Mix.Task.run("app.start")

    {opts, _rest, _invalid} =
      OptionParser.parse(args,
        strict: [
          all: :boolean,
          quran: :boolean,
          tafsir: :boolean,
          doa: :boolean,
          hadith: :string
        ]
      )

    run_all? = Keyword.get(opts, :all, false)

    if run_all? or Keyword.get(opts, :quran, false) do
      Mix.shell().info("Menyinkronkan Al-Qur'an (114 Surah) dari EQuran.id API v2...")
      {:ok, res} = ApiSync.sync_quran()
      Mix.shell().info("Al-Qur'an: +#{res.inserted} ayat baru, #{res.skipped} sudah ada, #{length(res.errors)} error.")
    end

    if run_all? or Keyword.get(opts, :tafsir, false) do
      Mix.shell().info("Menyinkronkan Tafsir Kemenag RI (114 Surah) dari EQuran.id API v2...")
      {:ok, res} = ApiSync.sync_tafsir()
      Mix.shell().info("Tafsir: +#{res.inserted} entri baru, #{res.skipped} sudah ada, #{length(res.errors)} error.")
    end

    if run_all? or Keyword.get(opts, :doa, false) do
      Mix.shell().info("Menyinkronkan Doa & Dzikir dari EQuran.id Doa API...")

      case ApiSync.sync_duas() do
        {:ok, res} ->
          Mix.shell().info("Doa & Dzikir: +#{res.inserted} entri baru, #{res.skipped} sudah ada.")

        {:error, reason} ->
          Mix.shell().error("Gagal sinkronisasi doa: #{inspect(reason)}")
      end
    end

    hadith_opt = Keyword.get(opts, :hadith)

    books =
      cond do
        is_binary(hadith_opt) and hadith_opt != "" ->
          hadith_opt |> String.split(",", trim: true) |> Enum.map(&String.trim/1)

        run_all? ->
          ApiSync.available_hadith_books()

        true ->
          []
      end

    Enum.each(books, fn book ->
      Mix.shell().info("Menyinkronkan Kitab Hadis #{book} (Indonesia + Arab)...")

      case ApiSync.sync_hadith_book(book) do
        {:ok, res} ->
          Mix.shell().info("Hadis #{book}: +#{res.inserted} hadis baru, #{res.skipped} sudah ada.")

        {:error, reason} ->
          Mix.shell().error("Gagal sinkronisasi #{book}: #{inspect(reason)}")
      end
    end)
  end
end
