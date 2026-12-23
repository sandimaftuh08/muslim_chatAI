defmodule MuslimChatWeb.QuranLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.{Knowledge, Quran}

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns[:current_scope]

    socket =
      socket
      |> assign(:page_title, "Al-Qur'an — 114 Surah")
      |> assign(:surah_query, "")
      |> assign(:verse_query, "")
      |> assign(:surahs, Quran.list_surahs())
      |> assign(:selected_surah, nil)
      |> assign(:verses, [])
      |> assign(:tafsirs, [])
      |> assign(:verse_search_results, [])
      |> assign(:verified_verse_count, Quran.count_verified_verses())
      |> assign(:bookmarked_ids, Knowledge.list_bookmarked_document_ids(scope))

    {:ok, socket}
  end

  @impl true
  def handle_params(%{"surah_number" => raw_num}, _uri, socket) do
    case Quran.get_surah(raw_num) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:error, "Surah tidak ditemukan.")
         |> push_patch(to: ~p"/quran")}

      surah ->
        verses = Quran.list_verses_for_surah(surah.number)
        tafsirs = Quran.list_tafsir_for_surah(surah.number)

        {:noreply,
         socket
         |> assign(:selected_surah, surah)
         |> assign(:page_title, "QS. #{surah.latin} (#{surah.number})")
         |> assign(:verses, verses)
         |> assign(:tafsirs, tafsirs)}
    end
  end

  def handle_params(_params, _uri, socket) do
    surah = Quran.get_surah(1)
    verses = if surah, do: Quran.list_verses_for_surah(surah.number), else: []
    tafsirs = if surah, do: Quran.list_tafsir_for_surah(surah.number), else: []

    {:noreply,
     socket
     |> assign(:selected_surah, surah)
     |> assign(:page_title, "Al-Qur'an — 114 Surah")
     |> assign(:verses, verses)
     |> assign(:tafsirs, tafsirs)}
  end

  @impl true
  def handle_event("search_surah", %{"q" => q}, socket) do
    {:noreply, assign(socket, surah_query: q, surahs: Quran.list_surahs(q))}
  end

  def handle_event("search_verses", %{"vq" => q}, socket) do
    trimmed = String.trim(q || "")
    results = if trimmed == "", do: [], else: Quran.search_verses(trimmed)
    {:noreply, assign(socket, verse_query: q, verse_search_results: results)}
  end

  def handle_event("toggle_bookmark", %{"document_id" => raw_id}, socket) do
    scope = socket.assigns[:current_scope]

    with {doc_id, ""} <- Integer.parse(to_string(raw_id)),
         {:ok, status} <- Knowledge.toggle_bookmark(scope, doc_id) do
      bookmarked_ids = Knowledge.list_bookmarked_document_ids(scope)

      msg =
        if status == :bookmarked,
          do: "Ayat ditambahkan ke bookmark.",
          else: "Bookmark ayat dihapus."

      {:noreply,
       socket
       |> assign(:bookmarked_ids, bookmarked_ids)
       |> put_flash(:info, msg)}
    else
      {:error, :unauthenticated} ->
        {:noreply, put_flash(socket, :error, "Silakan masuk untuk menyimpan bookmark ayat.")}

      _ ->
        {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:quran}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-7xl px-4 sm:px-6 py-6 space-y-6">
        <%!-- Pencarian Ayat Lintas Surah --%>
        <section class="rounded-2xl border mc-border mc-surface p-4 sm:p-5 space-y-4">
          <div class="flex flex-col md:flex-row md:items-center justify-between gap-3">
            <div>
              <h2 class="text-lg font-bold mc-text">Al-Qur'an Al-Karim (114 Surah)</h2>
              <p class="text-xs mc-text-muted">
                Menampilkan katalog lengkap 114 surah serta ayat & tafsir dari sumber terverifikasi ({@verified_verse_count} ayat terverifikasi di database).
              </p>
            </div>

            <form
              phx-submit="search_verses"
              phx-change="search_verses"
              id="quran-verse-search-form"
              class="w-full md:w-96"
            >
              <div class="relative">
                <.icon
                  name="hero-magnifying-glass"
                  class="size-4 mc-text-muted absolute left-3 top-3"
                />
                <input
                  type="search"
                  name="vq"
                  id="quran-verse-search-input"
                  value={@verse_query}
                  phx-debounce="300"
                  placeholder="Cari kata kunci ayat / terjemahan..."
                  class="w-full rounded-xl border mc-border mc-surface-2 pl-9 pr-3 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
                />
              </div>
            </form>
          </div>

          <div
            :if={@verse_search_results != []}
            id="quran-verse-search-results"
            class="space-y-3 pt-2 border-t mc-border"
          >
            <p class="text-xs font-semibold uppercase tracking-wider mc-gold">
              Hasil Pencarian Ayat Terverifikasi ({length(@verse_search_results)})
            </p>
            <div class="grid md:grid-cols-2 gap-3">
              <div
                :for={res <- @verse_search_results}
                class="rounded-xl border mc-border mc-surface-2 p-3.5 space-y-2"
              >
                <div class="flex items-center justify-between gap-2 text-xs">
                  <span class="font-bold mc-mint">{res.title}</span>
                  <span class="mc-gold">{res.reference_number}</span>
                </div>
                <p
                  :if={res.content_arabic}
                  class="mc-arabic text-xl text-right mc-text"
                  lang="ar"
                  dir="rtl"
                >
                  {res.content_arabic}
                </p>
                <p :if={res.translation_id} class="text-xs mc-text-muted leading-relaxed">
                  {res.translation_id}
                </p>
              </div>
            </div>
          </div>
        </section>

        <div class="grid lg:grid-cols-12 gap-6">
          <%!-- Daftar 114 Surah --%>
          <section class="lg:col-span-4 rounded-2xl border mc-border mc-surface p-4 space-y-3 h-fit lg:max-h-[75vh] flex flex-col">
            <form phx-change="search_surah" id="quran-surah-search-form">
              <input
                type="search"
                name="q"
                id="quran-surah-search-input"
                value={@surah_query}
                phx-debounce="200"
                placeholder="Cari surah (contoh: Al-Ikhlas, 112)..."
                class="w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
              />
            </form>

            <div id="quran-surah-list" class="overflow-y-auto space-y-1.5 pr-1 max-h-[58vh]">
              <.link
                :for={surah <- @surahs}
                patch={~p"/quran/#{surah.number}"}
                id={"surah-item-#{surah.number}"}
                class={[
                  "flex items-center justify-between gap-3 px-3 py-2.5 rounded-xl border transition",
                  @selected_surah && @selected_surah.number == surah.number &&
                    "bg-[#087A50]/25 border-[#A7F3D0]/35 mc-text",
                  (!@selected_surah || @selected_surah.number != surah.number) &&
                    "mc-border mc-surface-2/50 hover:border-[var(--mc-border-strong)]"
                ]}
              >
                <div class="flex items-center gap-3 min-w-0">
                  <span class="size-8 rounded-lg bg-[#087A50]/30 border border-[#A7F3D0]/20 mc-mint text-xs font-bold flex items-center justify-center shrink-0">
                    {surah.number}
                  </span>
                  <div class="min-w-0">
                    <p class="text-sm font-semibold mc-text truncate">{surah.latin}</p>
                    <p class="text-[11px] mc-text-muted truncate">
                      {surah.translation_id} · {surah.ayah_count} Ayat
                    </p>
                  </div>
                </div>
                <span class="mc-arabic text-lg mc-gold shrink-0" lang="ar" dir="rtl">
                  {surah.arabic}
                </span>
              </.link>
            </div>
          </section>

          <%!-- Detail Surah & Ayat --%>
          <section class="lg:col-span-8 space-y-4">
            <div
              :if={@selected_surah}
              id="quran-surah-detail"
              class="rounded-2xl border mc-border mc-surface p-5 sm:p-6 space-y-5"
            >
              <div class="flex flex-wrap items-center justify-between gap-4 border-b mc-border pb-4">
                <div>
                  <div class="flex items-center gap-2">
                    <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold bg-[#087A50]/30 mc-mint">
                      Surah ke-{@selected_surah.number}
                    </span>
                    <span class="px-2.5 py-0.5 rounded-full text-xs mc-surface-2 border mc-border mc-text-muted">
                      {@selected_surah.revelation} · {@selected_surah.ayah_count} Ayat
                    </span>
                  </div>
                  <h3 class="text-2xl font-bold mc-text mt-2">
                    {@selected_surah.latin} —
                    <span class="mc-text-muted font-normal">{@selected_surah.translation_id}</span>
                  </h3>
                </div>

                <div class="text-right space-y-2">
                  <p class="mc-arabic text-3xl mc-gold" lang="ar" dir="rtl">
                    {@selected_surah.arabic}
                  </p>
                  <.link
                    navigate={
                      ~p"/chat?#{%{q: "Jelaskan kandungan dan tafsir Surah #{@selected_surah.latin}"}}"
                    }
                    class="inline-flex items-center gap-1.5 text-xs font-semibold mc-mint hover:underline"
                  >
                    <.icon name="hero-sparkles" class="size-3.5" />
                    <span>Tanya AI tentang Surah ini</span>
                  </.link>
                </div>
              </div>

              <%!-- Navigasi Surah Sebelumnya / Berikutnya --%>
              <div class="flex items-center justify-between gap-2">
                <.link
                  :if={@selected_surah.number > 1}
                  patch={~p"/quran/#{@selected_surah.number - 1}"}
                  id="prev-surah-btn"
                  class="px-3 py-1.5 rounded-xl text-xs font-medium mc-surface-2 border mc-border hover:border-[var(--mc-border-strong)] inline-flex items-center gap-1.5"
                >
                  <.icon name="hero-arrow-left" class="size-3.5" />
                  <span>Surah Sebelumnya</span>
                </.link>
                <div :if={@selected_surah.number == 1} />

                <.link
                  :if={@selected_surah.number < 114}
                  patch={~p"/quran/#{@selected_surah.number + 1}"}
                  id="next-surah-btn"
                  class="px-3 py-1.5 rounded-xl text-xs font-medium mc-surface-2 border mc-border hover:border-[var(--mc-border-strong)] inline-flex items-center gap-1.5"
                >
                  <span>Surah Berikutnya</span>
                  <.icon name="hero-arrow-right" class="size-3.5" />
                </.link>
              </div>

              <%= if @verses == [] do %>
                <div class="rounded-xl border mc-border mc-surface-2 p-5 text-sm mc-text-muted space-y-2">
                  <p class="font-semibold mc-text">
                    Ayat untuk surah ini belum diimpor ke database lokal.
                  </p>
                  <p>
                    Sistem tidak menampilkan atau mengarang teks ayat tanpa sumber terverifikasi. Admin dapat mengimpor dataset Al-Qur'an dan Terjemahan Kemenag RI berformat JSON/CSV melalui menu Admin Dashboard.
                  </p>
                </div>
              <% else %>
                <div id="quran-verses-list" class="space-y-4">
                  <article
                    :for={verse <- @verses}
                    id={"quran-verse-#{verse.id}"}
                    class="rounded-xl border mc-border mc-surface-2 p-4 sm:p-5 space-y-3"
                  >
                    <div class="flex items-center justify-between gap-2">
                      <span class="px-2.5 py-1 rounded-lg bg-[#087A50]/25 mc-mint text-xs font-bold">
                        {verse.reference_number || verse.title}
                      </span>
                      <div class="flex items-center gap-1.5">
                        <button
                          type="button"
                          id={"copy-verse-#{verse.id}"}
                          phx-hook="CopyToClipboard"
                          data-copy-text={"#{verse.content_arabic}\n\n#{verse.translation_id}\n(#{verse.reference_number})"}
                          data-copied-label="Tersalin!"
                          class="px-2.5 py-1 rounded-lg text-xs mc-surface border mc-border mc-text-muted hover:mc-text inline-flex items-center gap-1 cursor-pointer"
                        >
                          <.icon name="hero-clipboard-document" class="size-3.5" />
                          <span>Salin</span>
                        </button>

                        <button
                          type="button"
                          id={"bookmark-verse-#{verse.id}"}
                          phx-click="toggle_bookmark"
                          phx-value-document_id={verse.id}
                          class={[
                            "px-2.5 py-1 rounded-lg text-xs border inline-flex items-center gap-1 cursor-pointer transition",
                            MapSet.member?(@bookmarked_ids, verse.id) &&
                              "bg-[#C5A35B]/20 border-[#C5A35B]/50 mc-gold font-semibold",
                            !MapSet.member?(@bookmarked_ids, verse.id) &&
                              "mc-surface mc-border mc-text-muted hover:mc-text"
                          ]}
                        >
                          <.icon name="hero-bookmark" class="size-3.5" />
                          <span>{if MapSet.member?(@bookmarked_ids, verse.id),
                            do: "Tersimpan",
                            else: "Bookmark"}</span>
                        </button>
                      </div>
                    </div>

                    <p
                      :if={verse.content_arabic}
                      class="mc-arabic text-2xl sm:text-3xl text-right mc-text py-1"
                      lang="ar"
                      dir="rtl"
                    >
                      {verse.content_arabic}
                    </p>

                    <p :if={verse.transliteration} class="text-xs italic mc-gold">
                      {verse.transliteration}
                    </p>

                    <p :if={verse.translation_id} class="text-sm mc-text leading-relaxed">
                      {verse.translation_id}
                    </p>

                    <p class="text-[11px] mc-text-muted">
                      Sumber: {verse.source.source_name}
                      <span :if={verse.source.edition}>({verse.source.edition})</span>
                    </p>
                  </article>
                </div>
              <% end %>

              <%!-- Tafsir Terkait Surah Ini --%>
              <div :if={@tafsirs != []} class="pt-4 border-t mc-border space-y-3">
                <h4 class="text-sm font-bold mc-gold uppercase tracking-wider">
                  Tafsir Terverifikasi Terkait
                </h4>
                <div
                  :for={tafsir <- @tafsirs}
                  class="rounded-xl border mc-border mc-surface-2 p-4 space-y-2 text-sm"
                >
                  <div class="flex items-center justify-between gap-2 text-xs">
                    <span class="font-semibold mc-mint">{tafsir.title}</span>
                    <span class="mc-text-muted">{tafsir.source.source_name}</span>
                  </div>
                  <p class="mc-text leading-relaxed whitespace-pre-line">{tafsir.translation_id}</p>
                </div>
              </div>
            </div>
          </section>
        </div>
      </div>
    </Layouts.workspace>
    """
  end
end
