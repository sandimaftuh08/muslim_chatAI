defmodule MuslimChatWeb.DuasLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Duas

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Doa dan Dzikir")
     |> assign(:categories, Duas.categories())
     |> assign(:selected_category, "semua")
     |> assign(:query, "")
     |> assign(:duas, Duas.list_duas())}
  end

  @impl true
  def handle_event("select_category", %{"category" => category}, socket) do
    duas = Duas.list_duas(category: category, query: socket.assigns.query)
    {:noreply, assign(socket, selected_category: category, duas: duas)}
  end

  def handle_event("search_duas", %{"q" => q}, socket) do
    duas = Duas.list_duas(category: socket.assigns.selected_category, query: q)
    {:noreply, assign(socket, query: q, duas: duas)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:doa}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-6xl px-4 sm:px-6 py-6 space-y-6">
        <section class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
          <div class="flex flex-col md:flex-row md:items-center justify-between gap-3">
            <div>
              <h2 class="text-lg font-bold mc-text">Kumpulan Doa dan Dzikir</h2>
              <p class="text-xs mc-text-muted">
                Lengkap dengan teks Arab RTL, transliterasi, terjemahan Indonesia, dan sumber riwayat terverifikasi.
              </p>
            </div>

            <form phx-change="search_duas" id="dua-search-form" class="w-full md:w-80">
              <input
                type="search"
                name="q"
                id="dua-search-input"
                value={@query}
                phx-debounce="250"
                placeholder="Cari doa atau dzikir..."
                class="w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
              />
            </form>
          </div>

          <div class="flex flex-wrap gap-2">
            <button
              :for={{slug, label} <- @categories}
              type="button"
              id={"dua-cat-#{slug}"}
              phx-click="select_category"
              phx-value-category={slug}
              class={[
                "px-3 py-1.5 rounded-xl text-xs font-medium border transition cursor-pointer",
                @selected_category == slug && "bg-[#087A50] text-white border-[#A7F3D0]/30",
                @selected_category != slug && "mc-surface-2 mc-border mc-text-muted hover:mc-text"
              ]}
            >
              {label}
            </button>
          </div>
        </section>

        <%= if @duas == [] do %>
          <div class="rounded-2xl border mc-border mc-surface p-6 text-center text-sm mc-text-muted">
            Belum ada doa/dzikir pada kategori ini.
          </div>
        <% else %>
          <div id="duas-list" class="grid md:grid-cols-2 gap-4">
            <article
              :for={dua <- @duas}
              id={"dua-card-#{dua.id}"}
              class="rounded-2xl border mc-border mc-surface p-5 space-y-3 flex flex-col justify-between"
            >
              <div class="space-y-3">
                <div class="flex items-center justify-between gap-2">
                  <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold bg-[#087A50]/25 mc-mint">
                    {dua.chapter || "Doa & Dzikir"}
                  </span>
                  <button
                    type="button"
                    id={"copy-dua-#{dua.id}"}
                    phx-hook="CopyToClipboard"
                    data-copy-text={"#{dua.title}\n\n#{dua.content_arabic}\n\n#{dua.transliteration}\n\nArtinya: #{dua.translation_id}\nSumber: #{dua.reference_number || dua.source.source_name}"}
                    data-copied-label="Tersalin!"
                    class="px-2.5 py-1 rounded-lg text-xs mc-surface-2 border mc-border mc-text-muted hover:mc-text cursor-pointer"
                  >
                    Salin
                  </button>
                </div>

                <h3 class="text-base font-bold mc-text">{dua.title}</h3>

                <p
                  :if={dua.content_arabic}
                  class="mc-arabic text-2xl text-right mc-text py-1"
                  lang="ar"
                  dir="rtl"
                >
                  {dua.content_arabic}
                </p>

                <p :if={dua.transliteration} class="text-xs italic mc-gold leading-relaxed">
                  {dua.transliteration}
                </p>

                <p :if={dua.translation_id} class="text-sm mc-text leading-relaxed">
                  "{dua.translation_id}"
                </p>
              </div>

              <div class="pt-3 border-t mc-border flex items-center justify-between gap-2 text-xs mc-text-muted">
                <span>Sumber: {dua.reference_number || dua.source.source_name}</span>
                <.link
                  navigate={~p"/chat?#{%{q: "Jelaskan keutamaan dan waktu membaca #{dua.title}"}}"}
                  class="mc-mint font-semibold hover:underline"
                >
                  Tanya AI &rarr;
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
