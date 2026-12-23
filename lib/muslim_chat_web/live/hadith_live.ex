defmodule MuslimChatWeb.HadithLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Hadith

  @impl true
  def mount(_params, _session, socket) do
    books = Hadith.list_books()
    hadiths = Hadith.list_hadiths()

    socket =
      socket
      |> assign(:page_title, "Hadis Terverifikasi")
      |> assign(:books, books)
      |> assign(:hadiths, hadiths)
      |> assign(:selected_hadith, nil)
      |> assign(:related_hadiths, [])
      |> assign(:query, "")
      |> assign(:selected_book, "")
      |> assign(:selected_theme, "")

    {:ok, socket}
  end

  @impl true
  def handle_params(%{"id" => raw_id}, _uri, socket) do
    case Integer.parse(to_string(raw_id)) do
      {id, ""} ->
        case Hadith.get_verified_hadith(id) do
          nil ->
            {:noreply,
             socket
             |> put_flash(:error, "Hadis tidak ditemukan atau belum terverifikasi.")
             |> push_patch(to: ~p"/hadis")}

          hadith ->
            related = Hadith.related_hadiths(hadith)

            {:noreply,
             socket
             |> assign(:selected_hadith, hadith)
             |> assign(:related_hadiths, related)
             |> assign(:page_title, hadith.title)}
        end

      _ ->
        {:noreply, push_patch(socket, to: ~p"/hadis")}
    end
  end

  def handle_params(_params, _uri, socket) do
    {:noreply,
     assign(socket, selected_hadith: nil, related_hadiths: [], page_title: "Kumpulan Hadis")}
  end

  @impl true
  def handle_event("filter_hadiths", params, socket) do
    query = Map.get(params, "q", socket.assigns.query)
    book = Map.get(params, "book", socket.assigns.selected_book)
    theme = Map.get(params, "theme", socket.assigns.selected_theme)

    hadiths = Hadith.list_hadiths(query: query, book: book, theme: theme)

    {:noreply,
     socket
     |> assign(:query, query)
     |> assign(:selected_book, book)
     |> assign(:selected_theme, theme)
     |> assign(:hadiths, hadiths)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:hadis}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-6xl px-4 sm:px-6 py-6 space-y-6">
        <%!-- Detail Hadis bila dipilih --%>
        <section
          :if={@selected_hadith}
          id="hadith-detail-panel"
          class="rounded-2xl border mc-border mc-surface p-6 space-y-5"
        >
          <div class="flex flex-wrap items-center justify-between gap-3 border-b mc-border pb-4">
            <.link
              patch={~p"/hadis"}
              class="inline-flex items-center gap-1.5 text-xs font-medium mc-mint hover:underline"
            >
              <.icon name="hero-arrow-left" class="size-4" />
              <span>Kembali ke Daftar Hadis</span>
            </.link>

            <span class="px-3 py-1 rounded-full text-xs font-semibold bg-[#087A50]/25 mc-mint border border-[#A7F3D0]/25">
              {@selected_hadith.source.source_name}
              <span :if={@selected_hadith.reference_number}> · No. {@selected_hadith.reference_number}</span>
            </span>
          </div>

          <div class="space-y-4">
            <h2 class="text-xl font-bold mc-text">{@selected_hadith.title}</h2>

            <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-3 text-xs">
              <div class="rounded-xl border mc-border mc-surface-2 p-3">
                <p class="mc-text-muted">Kitab & Edisi</p>
                <p class="font-semibold mc-text mt-0.5">
                  {@selected_hadith.source.source_name}
                  <span :if={@selected_hadith.source.edition}> ({@selected_hadith.source.edition})</span>
                </p>
              </div>
              <div class="rounded-xl border mc-border mc-surface-2 p-3">
                <p class="mc-text-muted">Bab Pembahasan</p>
                <p class="font-semibold mc-text mt-0.5">
                  {@selected_hadith.chapter || "Tidak tercatat"}
                </p>
              </div>
              <div class="rounded-xl border mc-border mc-surface-2 p-3">
                <p class="mc-text-muted">Perawi</p>
                <p class="font-semibold mc-text mt-0.5">
                  {@selected_hadith.narrator || "Tidak tercatat"}
                </p>
              </div>
              <div class="rounded-xl border mc-border mc-surface-2 p-3">
                <p class="mc-text-muted">Derajat & Penilai</p>
                <p class="font-semibold mc-gold mt-0.5">
                  {@selected_hadith.hadith_grade || "Belum dinilai"}
                  <span :if={@selected_hadith.grading_scholar} class="mc-text-muted font-normal">
                    ({@selected_hadith.grading_scholar})
                  </span>
                </p>
              </div>
            </div>

            <div
              :if={@selected_hadith.content_arabic}
              class="rounded-xl border mc-border mc-surface-2 p-5"
            >
              <p class="mc-arabic text-2xl text-right mc-text" lang="ar" dir="rtl">
                {@selected_hadith.content_arabic}
              </p>
            </div>

            <div class="rounded-xl border mc-border mc-surface-2 p-4 space-y-2">
              <p class="text-xs font-semibold uppercase tracking-wider mc-mint">
                Terjemahan & Penjelasan
              </p>
              <p class="text-sm mc-text leading-relaxed whitespace-pre-line">
                {@selected_hadith.translation_id}
              </p>
            </div>

            <div class="flex flex-wrap items-center gap-3 pt-1">
              <button
                type="button"
                id="copy-hadith-detail-btn"
                phx-hook="CopyToClipboard"
                data-copy-text={"#{@selected_hadith.content_arabic}\n\n#{@selected_hadith.translation_id}\n(#{@selected_hadith.source.source_name} No. #{@selected_hadith.reference_number})"}
                data-copied-label="Tersalin!"
                class="mc-surface-2 border mc-border px-3.5 py-2 rounded-xl text-xs font-medium mc-text inline-flex items-center gap-1.5 cursor-pointer"
              >
                <.icon name="hero-clipboard-document" class="size-4" />
                <span>Salin Hadis</span>
              </button>

              <.link
                navigate={
                  ~p"/chat?#{%{q: "Jelaskan kandungan hadis: #{@selected_hadith.title} (#{@selected_hadith.source.source_name} #{@selected_hadith.reference_number})"}}"
                }
                class="mc-btn-primary px-4 py-2 rounded-xl text-xs font-semibold inline-flex items-center gap-1.5"
              >
                <.icon name="hero-sparkles" class="size-4" />
                <span>Tanya Syarah Hadis ke AI</span>
              </.link>
            </div>
          </div>

          <div :if={@related_hadiths != []} class="pt-4 border-t mc-border space-y-3">
            <h3 class="text-sm font-bold mc-gold uppercase tracking-wider">Hadis Terkait</h3>
            <div class="grid sm:grid-cols-2 gap-3">
              <.link
                :for={rel <- @related_hadiths}
                patch={~p"/hadis/#{rel.id}"}
                class="rounded-xl border mc-border mc-surface-2 p-3.5 hover:border-[var(--mc-border-strong)] transition space-y-1"
              >
                <p class="text-sm font-semibold mc-text">{rel.title}</p>
                <p class="text-xs mc-text-muted">
                  {rel.source.source_name} · No. {rel.reference_number}
                </p>
              </.link>
            </div>
          </div>
        </section>

        <%!-- Filter & Daftar Hadis --%>
        <section class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
          <div class="flex flex-col md:flex-row md:items-center justify-between gap-3">
            <div>
              <h2 class="text-lg font-bold mc-text">Kumpulan Hadis Terverifikasi</h2>
              <p class="text-xs mc-text-muted">
                Menampilkan hadis dengan nomor, kitab, perawi, derajat, serta ulama penilai dari sumber yang telah diverifikasi.
              </p>
            </div>
          </div>

          <form phx-change="filter_hadiths" id="hadith-filter-form" class="grid sm:grid-cols-3 gap-3">
            <input
              type="search"
              name="q"
              id="hadith-search-input"
              value={@query}
              phx-debounce="250"
              placeholder="Cari kata kunci, perawi, atau nomor..."
              class="rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
            />

            <select
              name="book"
              id="hadith-book-select"
              class="rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text focus:outline-none focus:border-[#087A50]"
            >
              <option value="">Semua Kitab Hadis</option>
              <option
                :for={b <- @books}
                value={b.source_name}
                selected={@selected_book == b.source_name}
              >
                {b.source_name}
              </option>
            </select>

            <input
              type="text"
              name="theme"
              id="hadith-theme-input"
              value={@selected_theme}
              phx-debounce="250"
              placeholder="Filter tema / bab (misal: Shalat, Niat)..."
              class="rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
            />
          </form>

          <%= if @hadiths == [] do %>
            <div class="rounded-xl border mc-border mc-surface-2 p-6 text-center text-sm mc-text-muted">
              Tidak ditemukan hadis terverifikasi yang cocok dengan filter saat ini.
            </div>
          <% else %>
            <div id="hadith-list" class="grid md:grid-cols-2 gap-4">
              <article
                :for={h <- @hadiths}
                id={"hadith-card-#{h.id}"}
                class="rounded-xl border mc-border mc-surface-2 p-4 flex flex-col justify-between gap-3 hover:border-[var(--mc-border-strong)] transition"
              >
                <div class="space-y-2.5">
                  <div class="flex items-center justify-between gap-2 text-xs">
                    <span class="px-2.5 py-0.5 rounded-full bg-[#087A50]/25 mc-mint font-semibold">
                      {h.source.source_name}
                    </span>
                    <span class="mc-gold font-medium">
                      No. {h.reference_number || "-"} · {h.hadith_grade || "Perlu Penilaian"}
                    </span>
                  </div>

                  <h3 class="text-base font-bold mc-text">{h.title}</h3>

                  <p
                    :if={h.content_arabic}
                    class="mc-arabic text-lg text-right mc-text line-clamp-2"
                    lang="ar"
                    dir="rtl"
                  >
                    {h.content_arabic}
                  </p>

                  <p class="text-xs mc-text-muted line-clamp-3 leading-relaxed">
                    {h.translation_id}
                  </p>
                </div>

                <div class="flex items-center justify-between gap-2 pt-2 border-t mc-border text-xs">
                  <span class="mc-text-muted truncate">
                    Perawi: <strong class="mc-text">{h.narrator || "-"}</strong>
                  </span>
                  <.link
                    patch={~p"/hadis/#{h.id}"}
                    class="mc-mint font-semibold hover:underline shrink-0"
                  >
                    Lihat Detail &rarr;
                  </.link>
                </div>
              </article>
            </div>
          <% end %>
        </section>
      </div>
    </Layouts.workspace>
    """
  end
end
