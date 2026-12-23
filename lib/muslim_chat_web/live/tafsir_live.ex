defmodule MuslimChatWeb.TafsirLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Tafsir

  @impl true
  def mount(_params, _session, socket) do
    sources = Tafsir.list_sources()
    tafsirs = Tafsir.list_tafsirs()

    {:ok,
     socket
     |> assign(:page_title, "Tafsir Al-Qur'an")
     |> assign(:sources, sources)
     |> assign(:tafsirs, tafsirs)
     |> assign(:query, "")
     |> assign(:selected_source, "")}
  end

  @impl true
  def handle_event("filter_tafsirs", params, socket) do
    query = Map.get(params, "q", socket.assigns.query)
    source_name = Map.get(params, "source_name", socket.assigns.selected_source)
    tafsirs = Tafsir.list_tafsirs(query: query, source_name: source_name)

    {:noreply,
     socket
     |> assign(:query, query)
     |> assign(:selected_source, source_name)
     |> assign(:tafsirs, tafsirs)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:tafsir}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-6xl px-4 sm:px-6 py-6 space-y-6">
        <section class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
          <div>
            <h2 class="text-lg font-bold mc-text">Tafsir Al-Qur'an & Perbandingan Mufasir</h2>
            <p class="text-xs mc-text-muted">
              Menampilkan penjelasan mufasir (seperti Tafsir Ibnu Katsir, Ath-Thabari, Al-Qurthubi, Al-Misbah, dan Tafsir Kemenag RI) dari sumber yang telah diverifikasi.
            </p>
          </div>

          <form phx-change="filter_tafsirs" id="tafsir-filter-form" class="grid sm:grid-cols-2 gap-3">
            <input
              type="search"
              name="q"
              id="tafsir-search-input"
              value={@query}
              phx-debounce="250"
              placeholder="Cari surah, nomor ayat (misal 112:1), atau kata kunci..."
              class="rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
            />

            <select
              name="source_name"
              id="tafsir-source-select"
              class="rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text focus:outline-none focus:border-[#087A50]"
            >
              <option value="">Semua Kitab Tafsir</option>
              <option
                :for={s <- @sources}
                value={s.source_name}
                selected={@selected_source == s.source_name}
              >
                {s.source_name}
              </option>
            </select>
          </form>
        </section>

        <%= if @tafsirs == [] do %>
          <div class="rounded-2xl border mc-border mc-surface p-6 text-center text-sm mc-text-muted">
            Belum ada entri tafsir terverifikasi yang cocok dengan filter ini.
          </div>
        <% else %>
          <div id="tafsir-list" class="space-y-4">
            <article
              :for={t <- @tafsirs}
              id={"tafsir-card-#{t.id}"}
              class="rounded-2xl border mc-border mc-surface p-5 space-y-3"
            >
              <div class="flex flex-wrap items-center justify-between gap-2 border-b mc-border pb-3">
                <div>
                  <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold bg-[#087A50]/25 mc-mint">
                    {t.source.source_name}
                  </span>
                  <span :if={t.source.author} class="text-xs mc-text-muted ml-2">
                    Mufasir: <strong class="mc-text">{t.source.author}</strong>
                  </span>
                </div>
                <span class="text-xs font-semibold mc-gold">
                  {t.reference_number || t.chapter}
                </span>
              </div>

              <h3 class="text-base font-bold mc-text">{t.title}</h3>

              <p
                :if={t.content_arabic}
                class="mc-arabic text-xl text-right mc-text"
                lang="ar"
                dir="rtl"
              >
                {t.content_arabic}
              </p>

              <p class="text-sm mc-text leading-relaxed whitespace-pre-line">
                {t.translation_id}
              </p>

              <div class="flex items-center justify-between pt-2 text-xs mc-text-muted">
                <span>Edisi: {t.source.edition || "-"}</span>
                <.link
                  navigate={
                    ~p"/chat?#{%{q: "Bandingkan tafsir mengenai #{t.title} (#{t.reference_number})"}}"
                  }
                  class="mc-mint font-semibold hover:underline"
                >
                  Diskusikan di AI Chat &rarr;
                </.link>
              </div>
            </article>
          </div>
        <% end %>
      </div>
    </Layouts.workspace>
    """
  end
end
